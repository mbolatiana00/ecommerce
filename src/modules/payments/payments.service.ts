import { HttpError } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";

/**
 * Lance le paiement d'une transaction.
 * - CASH_ON_DELIVERY : rien à appeler, payé à la livraison.
 * - MVOLA / ORANGE_MONEY / AIRTEL_MONEY : remplacer le bloc TODO par l'appel à l'API
 *   de l'opérateur (push USSD vers `phone`). Le résultat final arrive ensuite par
 *   POST /api/payments/webhook (ou par polling si l'opérateur n'a pas de callback).
 */
export async function initiatePayment(transactionId: string) {
  const t = await prisma.paymentTransaction.findUniqueOrThrow({
    where: { id: transactionId },
    include: { order: true },
  });

  if (t.method === "CASH_ON_DELIVERY") {
    return prisma.paymentTransaction.update({
      where: { id: t.id },
      data: { message: "Paiement à la livraison" },
    });
  }

  // TODO: appel API opérateur (MVola / Orange Money / Airtel Money) avec t.phone, t.amount
  const reference = `${t.method}-${t.order.reference}-${Date.now()}`;

  return prisma.paymentTransaction.update({
    where: { id: t.id },
    data: { reference, message: "En attente de validation sur votre téléphone" },
  });
}

export async function applyPaymentResult(input: {
  reference: string;
  status: "SUCCESS" | "FAILED" | "CANCELLED";
  providerTransactionId?: string;
  message?: string;
}) {
  return prisma.$transaction(async (tx) => {
    const t = await tx.paymentTransaction.findUnique({
      where: { reference: input.reference },
      include: { order: true },
    });
    if (!t) throw new HttpError(404, "Transaction introuvable");
    if (t.status !== "PENDING") return t; // idempotent : le callback peut arriver 2 fois

    const updated = await tx.paymentTransaction.update({
      where: { id: t.id },
      data: {
        status: input.status,
        providerTransactionId: input.providerTransactionId,
        message: input.message,
      },
    });
    if (input.status === "SUCCESS" && t.order.status === "PENDING") {
      await tx.order.update({ where: { id: t.orderId }, data: { status: "CONFIRMED" } });
    }
    return updated;
  });
}
