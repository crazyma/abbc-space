// @ts-check
import { defineConfig } from "astro/config";
import sitemap from "@astrojs/sitemap";

// 網址的 origin 在 build 時決定（部署規格「靜態」§1.3）：
// 測試網址用 https://next.abbc-space.tw；正式網域切換後，部署時改設 SITE_URL=https://abbc-space.tw
const site = process.env.SITE_URL ?? "https://next.abbc-space.tw";

export default defineConfig({
  site,
  // 每個子路徑都是「資料夾＋index.html」，例如 dist/portfolio/index.html → /portfolio/
  build: { format: "directory" },
  trailingSlash: "always",
  integrations: [sitemap()],
});
