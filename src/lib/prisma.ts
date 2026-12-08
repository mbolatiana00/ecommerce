import { PrismaMariaDb } from "@prisma/adapter-mariadb";
import { PrismaClient, Prisma } from "../../generated/client/client.js";
import { env } from "../config/env.js";

const url = new URL(env.DATABASE_URL);

const adapter = new PrismaMariaDb({
  host: url.hostname,
  port: Number(url.port || 3306),
  user: decodeURIComponent(url.username),
  password: decodeURIComponent(url.password),
  database: url.pathname.slice(1),
  connectionLimit: 10,
});

export const prisma = new PrismaClient({ adapter });
export { Prisma };

// Les Decimal sont renvoyés en nombres JSON (utile pour Flutter : double/int)
(Prisma.Decimal.prototype as unknown as { toJSON: () => number }).toJSON =
  function (this: { toNumber: () => number }) {
    return this.toNumber();
  };
