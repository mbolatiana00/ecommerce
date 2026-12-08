import type { ErrorRequestHandler, RequestHandler } from "express";
import multer from "multer";
import { ZodError } from "zod";
import { HttpError } from "../lib/http.js";

export const notFound: RequestHandler = (_req, res) => {
  res.status(404).json({ error: "Route introuvable" });
};

export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof ZodError) {
    res.status(400).json({
      error: "Données invalides",
      details: err.issues.map((i) => ({ path: i.path.join("."), message: i.message })),
    });
    return;
  }
  if (err instanceof HttpError) {
    res.status(err.status).json({ error: err.message });
    return;
  }
  if (err instanceof multer.MulterError) {
    res.status(400).json({ error: err.message });
    return;
  }
  if (err?.code === "P2002") {
    res.status(409).json({ error: "Cette valeur existe déjà" });
    return;
  }
  if (err?.code === "P2025") {
    res.status(404).json({ error: "Ressource introuvable" });
    return;
  }
  if (err?.code === "P2003") {
    res.status(409).json({ error: "Opération impossible : élément lié" });
    return;
  }
  console.error(err);
  res.status(500).json({ error: "Erreur interne du serveur" });
};
