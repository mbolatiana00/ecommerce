import "dotenv/config";
import bcrypt from "bcryptjs";
import { prisma } from "../lib/prisma.js";

const email = (process.env.ADMIN_EMAIL ?? "").toLowerCase();
const password = process.env.ADMIN_PASSWORD ?? "";
const name = process.env.ADMIN_NAME ?? "Administrateur";

if (!email || password.length < 6) {
  console.error("Définissez ADMIN_EMAIL et ADMIN_PASSWORD (6+ caractères) dans .env");
  process.exit(1);
}

const user = await prisma.user.upsert({
  where: { email },
  create: { email, name, role: "ADMIN", passwordHash: await bcrypt.hash(password, 10) },
  update: { role: "ADMIN", passwordHash: await bcrypt.hash(password, 10) },
});
console.log(`Admin prêt : ${user.email}`);
await prisma.$disconnect();
