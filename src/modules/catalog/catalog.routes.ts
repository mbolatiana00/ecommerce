import { Router } from "express";
import { z } from "zod";
import { asyncHandler, HttpError, pageMeta, pageQuery } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";
import { withRatings } from "./catalog.service.js";

export const catalogRouter = Router();

catalogRouter.get(
  "/categories",
  asyncHandler(async (_req, res) => {
    const categories = await prisma.category.findMany({
      orderBy: { name: "asc" },
      include: { _count: { select: { products: { where: { status: "ACTIVE" } } } } },
    });
    res.json({
      data: categories.map(({ _count, ...c }) => ({ ...c, productCount: _count.products })),
    });
  }),
);

const listQuery = pageQuery.extend({
  search: z.string().trim().optional(),
  category: z.string().trim().optional(), // slug
  categoryId: z.string().trim().optional(),
  minPrice: z.coerce.number().optional(),
  maxPrice: z.coerce.number().optional(),
  inStock: z.enum(["true", "false"]).optional(),
  sort: z.enum(["newest", "price_asc", "price_desc", "name"]).default("newest"),
});

const orderByMap = {
  newest: { createdAt: "desc" },
  price_asc: { price: "asc" },
  price_desc: { price: "desc" },
  name: { name: "asc" },
} as const;

catalogRouter.get(
  "/products",
  asyncHandler(async (req, res) => {
    const q = listQuery.parse(req.query);

    const where = {
      status: "ACTIVE" as const,
      ...(q.search && {
        OR: [{ name: { contains: q.search } }, { description: { contains: q.search } }],
      }),
      ...(q.categoryId && { categoryId: q.categoryId }),
      ...(q.category && { category: { slug: q.category } }),
      ...((q.minPrice !== undefined || q.maxPrice !== undefined) && {
        price: {
          ...(q.minPrice !== undefined && { gte: q.minPrice }),
          ...(q.maxPrice !== undefined && { lte: q.maxPrice }),
        },
      }),
      ...(q.inStock === "true" && { stock: { gt: 0 } }),
    };

    const [total, products] = await prisma.$transaction([
      prisma.product.count({ where }),
      prisma.product.findMany({
        where,
        orderBy: orderByMap[q.sort],
        skip: (q.page - 1) * q.limit,
        take: q.limit,
        include: {
          category: { select: { id: true, name: true, slug: true } },
          images: { orderBy: { position: "asc" }, take: 1 },
        },
      }),
    ]);

    res.json({ data: await withRatings(products), meta: pageMeta(total, q.page, q.limit) });
  }),
);

catalogRouter.get(
  "/products/:idOrSlug",
  asyncHandler(async (req, res) => {
    const key = String(req.params.idOrSlug);
    const product = await prisma.product.findFirst({
      where: { status: "ACTIVE", OR: [{ id: key }, { slug: key }] },
      include: {
        category: { select: { id: true, name: true, slug: true } },
        images: { orderBy: { position: "asc" } },
      },
    });
    if (!product) throw new HttpError(404, "Produit introuvable");
    const [withRating] = await withRatings([product]);
    res.json(withRating);
  }),
);
