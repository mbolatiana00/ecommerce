import { Router } from "express";
import { z } from "zod";
import { asyncHandler, HttpError, pageMeta, pageQuery } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";
import { requireAuth } from "../../middleware/auth.js";

export const reviewsRouter = Router();

reviewsRouter.get(
  "/:productId/reviews",
  asyncHandler(async (req, res) => {
    const q = pageQuery.parse(req.query);
    const where = { productId: String(req.params.productId), status: "PUBLISHED" as const };
    const [total, data] = await prisma.$transaction([
      prisma.review.count({ where }),
      prisma.review.findMany({
        where,
        orderBy: { createdAt: "desc" },
        skip: (q.page - 1) * q.limit,
        take: q.limit,
        include: { user: { select: { id: true, name: true } } },
      }),
    ]);
    res.json({ data, meta: pageMeta(total, q.page, q.limit) });
  }),
);

// Un seul avis par utilisateur et par produit (re-poster le met à jour, il repasse en PENDING)
reviewsRouter.post(
  "/:productId/reviews",
  requireAuth,
  asyncHandler(async (req, res) => {
    const input = z
      .object({
        rating: z.number().int().min(1).max(5),
        comment: z.string().trim().max(2000).nullable().optional(),
      })
      .parse(req.body);
    const userId = req.user!.id;
    const productId = String(req.params.productId);

    const product = await prisma.product.findUnique({ where: { id: productId } });
    if (!product) throw new HttpError(404, "Produit introuvable");

    const purchased = await prisma.orderItem.count({
      where: { productId, order: { userId, status: "DELIVERED" } },
    });
    if (purchased === 0) throw new HttpError(403, "Vous devez avoir reçu ce produit pour le noter");

    const review = await prisma.review.upsert({
      where: { userId_productId: { userId, productId } },
      create: { userId, productId, ...input },
      update: { ...input, status: "PENDING" },
    });
    res.status(201).json(review);
  }),
);
