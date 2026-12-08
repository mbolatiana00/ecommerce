import { Router } from "express";
import { z } from "zod";
import { asyncHandler, HttpError, pageMeta, pageQuery } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";
import { uniqueSlug } from "../../lib/slug.js";
import { upload } from "../../lib/upload.js";
import { env } from "../../config/env.js";
import { requireAdmin, requireAuth } from "../../middleware/auth.js";
import { cancelOrderTx, orderInclude } from "../orders/orders.service.js";

export const adminRouter = Router();
adminRouter.use(requireAuth, requireAdmin);

/* ------------------------------ Uploads ------------------------------ */

adminRouter.post(
  "/uploads",
  upload.single("file"),
  asyncHandler(async (req, res) => {
    if (!req.file) throw new HttpError(400, "Fichier manquant (champ « file »)");
    res.status(201).json({ url: `${env.PUBLIC_URL}/uploads/${req.file.filename}` });
  }),
);

/* ----------------------------- Catégories ---------------------------- */

const categoryBody = z.object({ name: z.string().trim().min(2).max(120) });

adminRouter.post(
  "/categories",
  asyncHandler(async (req, res) => {
    const { name } = categoryBody.parse(req.body);
    const slug = await uniqueSlug(name, async (s) => !!(await prisma.category.findUnique({ where: { slug: s } })));
    res.status(201).json(await prisma.category.create({ data: { name, slug } }));
  }),
);

adminRouter.put(
  "/categories/:id",
  asyncHandler(async (req, res) => {
    const { name } = categoryBody.parse(req.body);
    res.json(await prisma.category.update({ where: { id: String(req.params.id) }, data: { name } }));
  }),
);

adminRouter.delete(
  "/categories/:id",
  asyncHandler(async (req, res) => {
    await prisma.category.delete({ where: { id: String(req.params.id) } }); // produits => categoryId null
    res.status(204).end();
  }),
);

/* ------------------------------ Produits ----------------------------- */

const productBody = z.object({
  name: z.string().trim().min(2).max(191),
  description: z.string().trim().nullable().optional(),
  price: z.coerce.number().positive(),
  oldPrice: z.coerce.number().positive().nullable().optional(),
  stock: z.coerce.number().int().min(0).default(0),
  imageUrl: z.string().url().max(2048).nullable().optional(),
  status: z.enum(["DRAFT", "ACTIVE", "ARCHIVED"]).default("DRAFT"),
  categoryId: z.string().nullable().optional(),
  images: z.array(z.string().url().max(2048)).optional(),
});

const adminProductInclude = {
  category: { select: { id: true, name: true, slug: true } },
  images: { orderBy: { position: "asc" } },
} as const;

adminRouter.get(
  "/products",
  asyncHandler(async (req, res) => {
    const q = pageQuery.extend({
      search: z.string().trim().optional(),
      status: z.enum(["DRAFT", "ACTIVE", "ARCHIVED"]).optional(),
      lowStock: z.coerce.number().int().optional(),
    }).parse(req.query);

    const where = {
      ...(q.status && { status: q.status }),
      ...(q.search && { name: { contains: q.search } }),
      ...(q.lowStock !== undefined && { stock: { lte: q.lowStock } }),
    };
    const [total, data] = await prisma.$transaction([
      prisma.product.count({ where }),
      prisma.product.findMany({
        where,
        orderBy: { createdAt: "desc" },
        skip: (q.page - 1) * q.limit,
        take: q.limit,
        include: adminProductInclude,
      }),
    ]);
    res.json({ data, meta: pageMeta(total, q.page, q.limit) });
  }),
);

adminRouter.post(
  "/products",
  asyncHandler(async (req, res) => {
    const { images, ...input } = productBody.parse(req.body);
    const slug = await uniqueSlug(input.name, async (s) => !!(await prisma.product.findUnique({ where: { slug: s } })));
    const product = await prisma.product.create({
      data: {
        ...input,
        slug,
        ...(images && { images: { create: images.map((url, position) => ({ url, position })) } }),
      },
      include: adminProductInclude,
    });
    res.status(201).json(product);
  }),
);

adminRouter.put(
  "/products/:id",
  asyncHandler(async (req, res) => {
    const id = String(req.params.id);
    const { images, ...input } = productBody.partial().parse(req.body);

    const product = await prisma.$transaction(async (tx) => {
      if (images) {
        await tx.productImage.deleteMany({ where: { productId: id } });
        await tx.productImage.createMany({
          data: images.map((url, position) => ({ productId: id, url, position })),
        });
      }
      return tx.product.update({ where: { id }, data: input, include: adminProductInclude });
    });
    res.json(product);
  }),
);

// Un produit déjà commandé ne peut pas être supprimé (historique) : il est archivé.
adminRouter.delete(
  "/products/:id",
  asyncHandler(async (req, res) => {
    const id = String(req.params.id);
    const ordered = await prisma.orderItem.count({ where: { productId: id } });
    if (ordered > 0) {
      await prisma.product.update({ where: { id }, data: { status: "ARCHIVED" } });
      res.json({ archived: true });
      return;
    }
    await prisma.product.delete({ where: { id } });
    res.status(204).end();
  }),
);

/* ----------------------------- Commandes ----------------------------- */

adminRouter.get(
  "/orders",
  asyncHandler(async (req, res) => {
    const q = pageQuery.extend({
      status: z.enum(["PENDING", "CONFIRMED", "PROCESSING", "SHIPPED", "DELIVERED", "CANCELLED"]).optional(),
      search: z.string().trim().optional(),
    }).parse(req.query);

    const where = {
      ...(q.status && { status: q.status }),
      ...(q.search && {
        OR: [{ reference: { contains: q.search } }, { deliveryPhone: { contains: q.search } }, { deliveryName: { contains: q.search } }],
      }),
    };
    const [total, data] = await prisma.$transaction([
      prisma.order.count({ where }),
      prisma.order.findMany({
        where,
        orderBy: { createdAt: "desc" },
        skip: (q.page - 1) * q.limit,
        take: q.limit,
        include: { ...orderInclude, user: { select: { id: true, name: true, email: true } } },
      }),
    ]);
    res.json({ data, meta: pageMeta(total, q.page, q.limit) });
  }),
);

adminRouter.get(
  "/orders/:id",
  asyncHandler(async (req, res) => {
    const order = await prisma.order.findUnique({
      where: { id: String(req.params.id) },
      include: { ...orderInclude, user: { select: { id: true, name: true, email: true, phone: true } } },
    });
    if (!order) throw new HttpError(404, "Commande introuvable");
    res.json(order);
  }),
);

adminRouter.patch(
  "/orders/:id/status",
  asyncHandler(async (req, res) => {
    const { status } = z
      .object({ status: z.enum(["PENDING", "CONFIRMED", "PROCESSING", "SHIPPED", "DELIVERED", "CANCELLED"]) })
      .parse(req.body);
    const id = String(req.params.id);

    const order = await prisma.$transaction(async (tx) => {
      const current = await tx.order.findUnique({ where: { id } });
      if (!current) throw new HttpError(404, "Commande introuvable");
      if (current.status === "CANCELLED") throw new HttpError(409, "Commande déjà annulée");
      if (current.status === "DELIVERED" && status !== "DELIVERED") {
        throw new HttpError(409, "Commande déjà livrée");
      }

      if (status === "CANCELLED") return cancelOrderTx(tx, id);

      if (status === "DELIVERED" && current.paymentMethod === "CASH_ON_DELIVERY") {
        await tx.paymentTransaction.updateMany({
          where: { orderId: id, method: "CASH_ON_DELIVERY", status: "PENDING" },
          data: { status: "SUCCESS", message: "Encaissé à la livraison" },
        });
      }
      return tx.order.update({ where: { id }, data: { status }, include: orderInclude });
    });
    res.json(order);
  }),
);

/* -------------------------------- Avis ------------------------------- */

adminRouter.get(
  "/reviews",
  asyncHandler(async (req, res) => {
    const q = pageQuery.extend({
      status: z.enum(["PENDING", "PUBLISHED", "REJECTED"]).default("PENDING"),
    }).parse(req.query);
    const where = { status: q.status };
    const [total, data] = await prisma.$transaction([
      prisma.review.count({ where }),
      prisma.review.findMany({
        where,
        orderBy: { createdAt: "desc" },
        skip: (q.page - 1) * q.limit,
        take: q.limit,
        include: {
          user: { select: { id: true, name: true } },
          product: { select: { id: true, name: true } },
        },
      }),
    ]);
    res.json({ data, meta: pageMeta(total, q.page, q.limit) });
  }),
);

adminRouter.patch(
  "/reviews/:id",
  asyncHandler(async (req, res) => {
    const { status } = z.object({ status: z.enum(["PENDING", "PUBLISHED", "REJECTED"]) }).parse(req.body);
    res.json(await prisma.review.update({ where: { id: String(req.params.id) }, data: { status } }));
  }),
);

/* ------------------------------ Tableau de bord ---------------------- */

adminRouter.get(
  "/stats",
  asyncHandler(async (_req, res) => {
    const [users, orders, pending, revenue, lowStock] = await Promise.all([
      prisma.user.count({ where: { role: "CUSTOMER" } }),
      prisma.order.count(),
      prisma.order.count({ where: { status: "PENDING" } }),
      prisma.paymentTransaction.aggregate({ where: { status: "SUCCESS" }, _sum: { amount: true } }),
      prisma.product.count({ where: { status: "ACTIVE", stock: { lte: 5 } } }),
    ]);
    res.json({
      customers: users,
      orders,
      pendingOrders: pending,
      revenue: revenue._sum.amount ?? 0,
      lowStockProducts: lowStock,
      currency: "MGA",
    });
  }),
);
