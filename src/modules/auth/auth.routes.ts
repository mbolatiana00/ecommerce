import { Router } from "express";
import bcrypt from "bcryptjs";
import { OAuth2Client } from "google-auth-library";
import { z } from "zod";
import { env } from "../../config/env.js";
import { asyncHandler, HttpError } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";
import { requireAuth } from "../../middleware/auth.js";
import { issueTokens, publicUser, revokeRefresh, rotateRefresh } from "./auth.service.js";

export const authRouter = Router();
const googleClient = new OAuth2Client();

const registerBody = z.object({
  name: z.string().trim().min(2).max(120),
  email: z.string().trim().toLowerCase().email().max(191),
  password: z.string().min(6).max(100),
  phone: z.string().trim().max(32).optional(),
});

authRouter.post(
  "/register",
  asyncHandler(async (req, res) => {
    const body = registerBody.parse(req.body);
    const exists = await prisma.user.findUnique({ where: { email: body.email } });
    if (exists) throw new HttpError(409, "Cet email est déjà utilisé");

    const user = await prisma.user.create({
      data: {
        name: body.name,
        email: body.email,
        phone: body.phone,
        passwordHash: await bcrypt.hash(body.password, 10),
      },
    });
    res.status(201).json({ user: publicUser(user), ...(await issueTokens(user)) });
  }),
);

authRouter.post(
  "/login",
  asyncHandler(async (req, res) => {
    const body = z
      .object({ email: z.string().trim().toLowerCase().email(), password: z.string().min(1) })
      .parse(req.body);

    const user = await prisma.user.findUnique({ where: { email: body.email } });
    if (!user?.passwordHash || !(await bcrypt.compare(body.password, user.passwordHash))) {
      throw new HttpError(401, "Email ou mot de passe incorrect");
    }
    res.json({ user: publicUser(user), ...(await issueTokens(user)) });
  }),
);

authRouter.post(
  "/google",
  asyncHandler(async (req, res) => {
    if (!env.GOOGLE_CLIENT_ID) throw new HttpError(501, "Connexion Google non configurée");
    const { idToken } = z.object({ idToken: z.string().min(10) }).parse(req.body);

    const ticket = await googleClient
      .verifyIdToken({ idToken, audience: env.GOOGLE_CLIENT_ID })
      .catch(() => {
        throw new HttpError(401, "Token Google invalide");
      });
    const payload = ticket.getPayload();
    if (!payload?.sub || !payload.email || !payload.email_verified) {
      throw new HttpError(401, "Compte Google non vérifié");
    }

    let user = await prisma.user.findUnique({ where: { googleId: payload.sub } });
    if (!user) {
      const byEmail = await prisma.user.findUnique({ where: { email: payload.email } });
      user = byEmail
        ? await prisma.user.update({ where: { id: byEmail.id }, data: { googleId: payload.sub } })
        : await prisma.user.create({
            data: {
              name: (payload.name ?? payload.email).slice(0, 120),
              email: payload.email,
              googleId: payload.sub,
            },
          });
    }
    res.json({ user: publicUser(user), ...(await issueTokens(user)) });
  }),
);

authRouter.post(
  "/refresh",
  asyncHandler(async (req, res) => {
    const { refreshToken } = z.object({ refreshToken: z.string().min(10) }).parse(req.body);
    const { user, ...tokens } = await rotateRefresh(refreshToken);
    res.json({ user: publicUser(user), ...tokens });
  }),
);

authRouter.post(
  "/logout",
  asyncHandler(async (req, res) => {
    const { refreshToken } = z.object({ refreshToken: z.string().min(10) }).parse(req.body);
    await revokeRefresh(refreshToken);
    res.status(204).end();
  }),
);

authRouter.get(
  "/me",
  requireAuth,
  asyncHandler(async (req, res) => {
    const user = await prisma.user.findUniqueOrThrow({ where: { id: req.user!.id } });
    res.json(publicUser(user));
  }),
);

authRouter.patch(
  "/me",
  requireAuth,
  asyncHandler(async (req, res) => {
    const body = z
      .object({
        name: z.string().trim().min(2).max(120).optional(),
        phone: z.string().trim().max(32).nullable().optional(),
      })
      .parse(req.body);
    const user = await prisma.user.update({ where: { id: req.user!.id }, data: body });
    res.json(publicUser(user));
  }),
);

authRouter.post(
  "/change-password",
  requireAuth,
  asyncHandler(async (req, res) => {
    const body = z
      .object({ currentPassword: z.string().optional(), newPassword: z.string().min(6).max(100) })
      .parse(req.body);
    const user = await prisma.user.findUniqueOrThrow({ where: { id: req.user!.id } });

    if (user.passwordHash) {
      if (!body.currentPassword || !(await bcrypt.compare(body.currentPassword, user.passwordHash))) {
        throw new HttpError(400, "Mot de passe actuel incorrect");
      }
    }
    await prisma.user.update({
      where: { id: user.id },
      data: { passwordHash: await bcrypt.hash(body.newPassword, 10) },
    });
    await prisma.refreshToken.updateMany({
      where: { userId: user.id, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    res.status(204).end();
  }),
);
