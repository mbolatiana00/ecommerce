import type { RequestHandler } from "express";
import jwt from "jsonwebtoken";
import { env } from "../config/env.js";
import { HttpError } from "../lib/http.js";

declare global {
  namespace Express {
    interface Request {
      user?: { id: string; role: "CUSTOMER" | "ADMIN" };
    }
  }
}

export const requireAuth: RequestHandler = (req, _res, next) => {
  const header = req.headers.authorization;
  if (!header?.startsWith("Bearer ")) return next(new HttpError(401, "Non authentifié"));
  try {
    const payload = jwt.verify(header.slice(7), env.JWT_ACCESS_SECRET) as jwt.JwtPayload;
    req.user = { id: payload.sub as string, role: payload.role };
    next();
  } catch {
    next(new HttpError(401, "Token expiré ou invalide"));
  }
};

export const requireAdmin: RequestHandler = (req, _res, next) =>
  req.user?.role === "ADMIN"
    ? next()
    : next(new HttpError(403, "Accès réservé aux administrateurs"));
