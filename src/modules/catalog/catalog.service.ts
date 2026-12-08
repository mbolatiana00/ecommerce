import { prisma } from "../../lib/prisma.js";

type WithId = { id: string };

/** Ajoute ratingAvg / ratingCount (avis PUBLISHED) à une liste de produits. */
export async function withRatings<T extends WithId>(products: T[]) {
  if (products.length === 0) return [];
  const rows = await prisma.review.groupBy({
    by: ["productId"],
    where: { productId: { in: products.map((p) => p.id) }, status: "PUBLISHED" },
    _avg: { rating: true },
    _count: { rating: true },
  });
  const map = new Map(rows.map((r) => [r.productId, r]));
  return products.map((p) => {
    const r = map.get(p.id);
    return {
      ...p,
      ratingAvg: r?._avg.rating ? Math.round(r._avg.rating * 10) / 10 : 0,
      ratingCount: r?._count.rating ?? 0,
    };
  });
}
