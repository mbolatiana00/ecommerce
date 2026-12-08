import "dotenv/config";
import { z } from "zod";

const schema = z.object({
  NODE_ENV: z.string().default("development"),
  PORT: z.coerce.number().default(3000),
  DATABASE_URL: z.string().min(1),
  JWT_ACCESS_SECRET: z.string().min(8),
  ACCESS_TTL: z.string().default("15m"),
  REFRESH_DAYS: z.coerce.number().default(30),
  GOOGLE_CLIENT_ID: z.string().optional(),
  CORS_ORIGIN: z.string().default("*"),
  PUBLIC_URL: z.string().default("http://localhost:3000"),
  DELIVERY_FEE: z.coerce.number().default(5000),
  PAYMENT_WEBHOOK_SECRET: z.string().min(8),
});

export const env = schema.parse(process.env);
