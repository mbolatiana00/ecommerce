import { Prisma } from "../../lib/prisma.js";

export const orderInclude = {
  items: {
    include: { product: { select: { id: true, slug: true, imageUrl: true } } },
  },
  transactions: { orderBy: { createdAt: "desc" } },
} as const;

/** Annule la commande : remet le stock, annule les paiements en attente. */
export async function cancelOrderTx(tx: Prisma.TransactionClient, orderId: string) {
  const items = await tx.orderItem.findMany({ where: { orderId } });
  for (const item of items) {
    await tx.product.update({
      where: { id: item.productId },
      data: { stock: { increment: item.quantity } },
    });
  }
  await tx.paymentTransaction.updateMany({
    where: { orderId, status: "PENDING" },
    data: { status: "CANCELLED" },
  });
  return tx.order.update({
    where: { id: orderId },
    data: { status: "CANCELLED" },
    include: orderInclude,
  });
}
