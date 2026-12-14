import type { APIRoute } from "astro";

// 整個網域只有一份 robots.txt，由主站提供（部署規格「靜態」§1.1）。
// 列出主站自己的 sitemap，以及動態子專案的 sitemap。
export const GET: APIRoute = ({ site }) => {
  if (!site) throw new Error("astro.config.mjs 沒有設定 site");
  const sitemaps = ["/sitemap-index.xml", "/phobos/sitemap.xml"];
  const body = [
    "User-agent: *",
    "Allow: /",
    "",
    ...sitemaps.map((p) => `Sitemap: ${new URL(p, site).href}`),
    "",
  ].join("\n");
  return new Response(body, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
};
