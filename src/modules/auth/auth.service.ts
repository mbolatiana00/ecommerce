import crypto from "node:crypto";
import jwt from "jsonwebtoken";
import { env } from "../../config/env.js";
import { HttpError } from "../../lib/http.js";
import { prisma } from "../../lib/prisma.js";

const sha256 = (value: string) => crypto.createHash("sha256").update(value).digest("hex");

type TokenUser = { id: string; role: string };

export function signAccess(user: TokenUser) {
  return jwt.sign({ role: user.role }, env.JWT_ACCESS_SECRET, {
    subject: user.id,
    expiresIn: env.ACCESS_TTL as jwt.SignOptions["expiresIn"],
  });
}

export async function issueTokens(user: TokenUser) {
  const refreshToken = crypto.randomBytes(48).toString("hex");
  await prisma.refreshToken.create({
    data: {
      userId: user.id,
      tokenHash: sha256(refreshToken),
      expiresAt: new Date(Date.now() + env.REFRESH_DAYS * 86_400_000),
    },
  });
  return { accessToken: signAccess(user), refreshToken };
}

export async function rotateRefresh(token: string) {
  const record = await prisma.refreshToken.findUnique({
    where: { tokenHash: sha256(token) },
    include: { user: true },
  });
  if (!record || record.revokedAt || record.expiresAt < new Date()) {
    throw new HttpError(401, "Refresh token invalide");
  }
  await prisma.refreshToken.update({
    where: { id: record.id },
    data: { revokedAt: new Date() },
  });
  return { user: record.user, ...(await issueTokens(record.user)) };
}

export async function revokeRefresh(token: string) {
  await prisma.refreshToken.updateMany({
    where: { tokenHash: sha256(token), revokedAt: null },
    data: { revokedAt: new Date() },
  });
}

export function publicUser<T extends { passwordHash?: string | null }>(user: T) {
  const { passwordHash: _omit, ...rest } = user;
  return rest;
}
