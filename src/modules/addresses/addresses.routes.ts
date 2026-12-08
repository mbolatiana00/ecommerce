import { Router } from "express";
import { z } from "zod";
import { asyncHandler, HttpError } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";
import { requireAuth } from "../../middleware/auth.js";

export const addressesRouter = Router();
addressesRouter.use(requireAuth);

const body = z.object({
  fullName: z.string().trim().min(2).max(120),
  phone: z.string().trim().min(6).max(32),
  address: z.string().trim().min(3).max(500),
  zone: z.string().trim().min(1).max(120),
  note: z.string().trim().max(500).nullable().optional(),
  isDefault: z.boolean().optional(),
});

addressesRouter.get(
  "/",
  asyncHandler(async (req, res) => {
    const data = await prisma.address.findMany({
      where: { userId: req.user!.id },
      orderBy: [{ isDefault: "desc" }, { createdAt: "desc" }],
    });
    res.json({ data });
  }),
);

addressesRouter.post(
  "/",
  asyncHandler(async (req, res) => {
    const input = body.parse(req.body);
    const userId = req.user!.id;
    const count = await prisma.address.count({ where: { userId } });
    const makeDefault = input.isDefault || count === 0;

    const address = await prisma.$transaction(async (tx) => {
      if (makeDefault) {
        await tx.address.updateMany({ where: { userId }, data: { isDefault: false } });
      }
      return tx.address.create({ data: { ...input, userId, isDefault: makeDefault } });
    });
    res.status(201).json(address);
  }),
);

addressesRouter.put(
  "/:id",
  asyncHandler(async (req, res) => {
    const input = body.partial().parse(req.body);
    const userId = req.user!.id;
    const id = String(req.params.id);

    const current = await prisma.address.findFirst({ where: { id, userId } });
    if (!current) throw new HttpError(404, "Adresse introuvable");

    const address = await prisma.$transaction(async (tx) => {
      if (input.isDefault) {
        await tx.address.updateMany({ where: { userId }, data: { isDefault: false } });
      }
      return tx.address.update({ where: { id }, data: input });
    });
    res.json(address);
  }),
);

addressesRouter.delete(
  "/:id",
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const id = String(req.params.id);
    const current = await prisma.address.findFirst({ where: { id, userId } });
    if (!current) throw new HttpError(404, "Adresse introuvable");

    await prisma.address.delete({ where: { id } });
    if (current.isDefault) {
      const next = await prisma.address.findFirst({ where: { userId }, orderBy: { createdAt: "desc" } });
      if (next) await prisma.address.update({ where: { id: next.id }, data: { isDefault: true } });
    }
    res.status(204).end();
  }),
);
