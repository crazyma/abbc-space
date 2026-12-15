// @ts-check
import { defineConfig } from "astro/config";
import sitemap from "@astrojs/sitemap";

// 網址的 origin 在 build 時決定（部署規格「靜態」§1.3）。預設正式網域（2026-12-15 W06 切換到新機器之後）。
const site = process.env.SITE_URL ?? "https://abbc-space.tw";

export default defineConfig({
  site,
  // 每個子路徑都是「資料夾＋index.html」，例如 dist/portfolio/index.html → /portfolio/
  build: { format: "directory" },
  trailingSlash: "always",
  integrations: [sitemap()],
});
