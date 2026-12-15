import type { APIRoute } from "astro";

// 整個網域只有一份 robots.txt，由主站提供（部署規格「靜態」§1.1）。
// 正式網域：允許收錄，列出主站自己的 sitemap 與動態子專案的 sitemap。
// 其他網域：全部禁止，避免非正式的 build 被搜尋引擎收錄（batu 2026-12-14 決定）。
// next.abbc-space.tw 和正式網域讀同一份產物；W06 之後 next 的 /robots.txt 由 Caddy 固定回 Disallow。
const PRODUCTION_ORIGIN = "https://abbc-space.tw";
const SITEMAPS = ["/sitemap-index.xml", "/phobos/sitemap.xml"];

export const GET: APIRoute = ({ site }) => {
  if (!site) throw new Error("astro.config.mjs 沒有設定 site");
  const lines =
    site.origin === PRODUCTION_ORIGIN
      ? ["User-agent: *", "Allow: /", "", ...SITEMAPS.map((p) => `Sitemap: ${new URL(p, site).href}`)]
      : ["User-agent: *", "Disallow: /"];
  return new Response(lines.join("\n") + "\n", {
    headers: { "Content-Type": "text/plain; charset=utf-8" },
  });
};
