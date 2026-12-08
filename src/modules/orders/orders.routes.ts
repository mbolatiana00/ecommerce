import crypto from "node:crypto";
import { Router } from "express";
import { z } from "zod";
import { env } from "../../config/env.js";
import { asyncHandler, HttpError, pageMeta, pageQuery } from "../../lib/http.js";
import { prisma, Prisma } from "../../lib/prisma.js";
import { requireAuth } from "../../middleware/auth.js";
import { initiatePayment } from "../payments/payments.service.js";
import { cancelOrderTx, orderInclude } from "./orders.service.js";

export const ordersRouter = Router();
ordersRouter.use(requireAuth);

const paymentMethod = z.enum(["MVOLA", "ORANGE_MONEY", "AIRTEL_MONEY", "CASH_ON_DELIVERY"]);

const createBody = z
  .object({
    items: z
      .array(z.object({ productId: z.string().min(1), quantity: z.number().int().min(1).max(99) }))
      .min(1),
    paymentMethod,
    paymentPhone: z.string().trim().min(6).max(32).optional(),
    addressId: z.string().optional(),
    delivery: z
      .object({
        fullName: z.string().trim().min(2).max(120),
        phone: z.string().trim().min(6).max(32),
        address: z.string().trim().min(3).max(500),
        zone: z.string().trim().min(1).max(120),
        note: z.string().trim().max(500).nullable().optional(),
      })
      .optional(),
  })
  .refine((d) => d.addressId || d.delivery, { message: "Adresse de livraison requise" })
  .refine((d) => d.paymentMethod === "CASH_ON_DELIVERY" || !!d.paymentPhone, {
    message: "Numéro de paiement mobile requis",
  });

const newReference = () => {
  const d = new Date().toISOString().slice(0, 10).replaceAll("-", "");
  return `CMD-${d}-${crypto.randomBytes(3).toString("hex").toUpperCase()}`;
};

ordersRouter.post(
  "/",
  asyncHandler(async (req, res) => {
    const input = createBody.parse(req.body);
    const userId = req.user!.id;

    let delivery = input.delivery;
    if (input.addressId) {
      const a = await prisma.address.findFirst({ where: { id: input.addressId, userId } });
      if (!a) throw new HttpError(404, "Adresse introuvable");
      delivery = { fullName: a.fullName, phone: a.phone, address: a.address, zone: a.zone, note: a.note };
    }
    if (!delivery) throw new HttpError(400, "Adresse de livraison requise");
    const d = delivery;

    // Fusionne les doublons de produits
    const qty = new Map<string, number>();
    for (const i of input.items) qty.set(i.productId, (qty.get(i.productId) ?? 0) + i.quantity);

    const order = await prisma.$transaction(async (tx) => {
      const products = await tx.product.findMany({
        where: { id: { in: [...qty.keys()] }, status: "ACTIVE" },
      });
      if (products.length !== qty.size) {
        throw new HttpError(400, "Un ou plusieurs produits sont indisponibles");
      }
      const byId = new Map(products.map((p) => [p.id, p]));

      let subtotal = new Prisma.Decimal(0);
      const lines: Prisma.OrderItemCreateWithoutOrderInput[] = [];

      for (const [productId, quantity] of qty) {
        const p = byId.get(productId)!;
        // Décrément atomique : échoue si le stock est insuffisant (pas de survente)
        const r = await tx.product.updateMany({
          where: { id: productId, stock: { gte: quantity } },
          data: { stock: { decrement: quantity } },
        });
        if (r.count === 0) throw new HttpError(409, `Stock insuffisant pour « ${p.name} »`);

        const lineTotal = p.price.mul(quantity);
        subtotal = subtotal.add(lineTotal);
        lines.push({
          product: { connect: { id: productId } },
          productName: p.name,
          unitPrice: p.price,
          quantity,
          lineTotal,
        });
      }

      const deliveryFee = new Prisma.Decimal(env.DELIVERY_FEE);
      const total = subtotal.add(deliveryFee);

      return tx.order.create({
        data: {
          reference: newReference(),
          userId,
          paymentMethod: input.paymentMethod,
          subtotal,
          deliveryFee,
          total,
          deliveryName: d.fullName,
          deliveryPhone: d.phone,
          deliveryAddress: d.address,
          deliveryZone: d.zone,
          deliveryNote: d.note ?? null,
          items: { create: lines },
          transactions: {
            create: { method: input.paymentMethod, amount: total, phone: input.paymentPhone },
          },
        },
        include: orderInclude,
      });
    });

    await initiatePayment(order.transactions[0].id);
    const full = await prisma.order.findUniqueOrThrow({ where: { id: order.id }, include: orderInclude });
    res.status(201).json(full);
  }),
);

ordersRouter.get(
  "/",
  asyncHandler(async (req, res) => {
    const q = pageQuery.parse(req.query);
    const where = { userId: req.user!.id };
    const [total, data] = await prisma.$transaction([
      prisma.order.count({ where }),
      prisma.order.findMany({
        where,
        orderBy: { createdAt: "desc" },
        skip: (q.page - 1) * q.limit,
        take: q.limit,
        include: orderInclude,
      }),
    ]);
    res.json({ data, meta: pageMeta(total, q.page, q.limit) });
  }),
);

ordersRouter.get(
  "/:id",
  asyncHandler(async (req, res) => {
    const order = await prisma.order.findFirst({
      where: { id: String(req.params.id), userId: req.user!.id },
      include: orderInclude,
    });
    if (!order) throw new HttpError(404, "Commande introuvable");
    res.json(order);
  }),
);

ordersRouter.post(
  "/:id/cancel",
  asyncHandler(async (req, res) => {
    const id = String(req.params.id);
    const order = await prisma.$transaction(async (tx) => {
      const o = await tx.order.findFirst({ where: { id, userId: req.user!.id } });
      if (!o) throw new HttpError(404, "Commande introuvable");
      if (o.status !== "PENDING") {
        throw new HttpError(409, "Seules les commandes en attente peuvent être annulées");
      }
      return cancelOrderTx(tx, id);
    });
    res.json(order);
  }),
);

// Relancer un paiement mobile (échec, annulé, ou changement d'opérateur)
ordersRouter.post(
  "/:id/pay",
  asyncHandler(async (req, res) => {
    const input = z
      .object({ paymentMethod, paymentPhone: z.string().trim().min(6).max(32).optional() })
      .refine((d) => d.paymentMethod === "CASH_ON_DELIVERY" || !!d.paymentPhone, {
        message: "Numéro de paiement mobile requis",
      })
      .parse(req.body);
    const id = String(req.params.id);

    const order = await prisma.order.findFirst({
      where: { id, userId: req.user!.id },
      include: { transactions: true },
    });
    if (!order) throw new HttpError(404, "Commande introuvable");
    if (order.status !== "PENDING") throw new HttpError(409, "Commande non modifiable");
    if (order.transactions.some((t) => t.status === "SUCCESS")) {
      throw new HttpError(409, "Cette commande est déjà payée");
    }

    const t = await prisma.$transaction(async (tx) => {
      await tx.paymentTransaction.updateMany({
        where: { orderId: id, status: "PENDING" },
        data: { status: "CANCELLED" },
      });
      await tx.order.update({ where: { id }, data: { paymentMethod: input.paymentMethod } });
      return tx.paymentTransaction.create({
        data: { orderId: id, method: input.paymentMethod, amount: order.total, phone: input.paymentPhone },
      });
    });

    await initiatePayment(t.id);
    res.json(await prisma.order.findUniqueOrThrow({ where: { id }, include: orderInclude }));
  }),
);
