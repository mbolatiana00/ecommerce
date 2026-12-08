import crypto from "node:crypto";
import slugify from "slugify";

export async function uniqueSlug(
  base: string,
  exists: (slug: string) => Promise<boolean>,
): Promise<string> {
  const root = slugify(base, { lower: true, strict: true, trim: true }) || "item";
  let slug = root;
  while (await exists(slug)) {
    slug = `${root}-${crypto.randomBytes(2).toString("hex")}`;
  }
  return slug;
}
