import crypto from "node:crypto";
import { Router } from "express";
import { z } from "zod";
import { env } from "../../config/env.js";
import { asyncHandler, HttpError } from "../../lib/http.js";
import { applyPaymentResult } from "./payments.service.js";

export const paymentsRouter = Router();

const safeEqual = (a: string, b: string) => {
  const ba = Buffer.from(a);
  const bb = Buffer.from(b);
  return ba.length === bb.length && crypto.timingSafeEqual(ba, bb);
};

// Callback opérateur (ou test : curl avec l'en-tête x-webhook-secret)
paymentsRouter.post(
  "/webhook",
  asyncHandler(async (req, res) => {
    const secret = String(req.headers["x-webhook-secret"] ?? "");
    if (!safeEqual(secret, env.PAYMENT_WEBHOOK_SECRET)) throw new HttpError(401, "Secret invalide");

    const body = z
      .object({
        reference: z.string().min(1),
        status: z.enum(["SUCCESS", "FAILED", "CANCELLED"]),
        providerTransactionId: z.string().optional(),
        message: z.string().max(500).optional(),
      })
      .parse(req.body);

    const t = await applyPaymentResult(body);
    res.json({ id: t.id, status: t.status });
  }),
);
