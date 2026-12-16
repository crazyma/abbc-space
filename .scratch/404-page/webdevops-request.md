# 請 WebDevOps 協助：主站自訂 404 頁（Caddy `handle_errors`）

> 來源：abbc-space `feat/404-page`（2026-12-16）。由 batu 帶回 WebDevOps。
> 對應部署規格 `docs/08` §1.8「目前沒有自訂 404 頁（`handle_errors`）。之後要加，由 WebDevOps 改 Caddyfile。」

## 現況

- abbc-space 的產物根目錄現在多了 **`/404.html`**（Astro 從 `src/pages/404.astro` build 出來；純 HTML＋inline CSS，沒有 JS、沒有外部資源；有 `noindex`；不在 sitemap 裡）。
- 部署後 `https://abbc-space.tw/404.html` 可以直接打開，但找不到的路徑（例如 `/no-such-page/`）還是回 Caddy 預設的空白 404，因為 Caddyfile 沒有 `handle_errors`。

## 要請 WebDevOps 做的事

1. **在 `abbc-space.tw, next.abbc-space.tw` 這個 site block 加上 `handle_errors`**，讓靜態站的 404 改成回 `/404.html`，**狀態碼維持 404**。建議寫法：

   ```caddyfile
   # 靜態站找不到檔案時，回主站產物裡的自訂 404 頁（狀態碼仍是 404）。
   handle_errors 404 {
   	root * /srv/abbc-space/current
   	rewrite * /404.html
   	file_server
   }
   ```

   - `handle_errors 404`（只接 404）的寫法要 Caddy **v2.8 以上**；版本較舊就改成 `handle_errors { @404 expression {err.status_code} == 404 … }`。
   - 在 `handle_errors` 裡用 `file_server` 時，Caddy 會沿用原本的錯誤狀態碼，所以會回 **404 而不是 200**，搜尋引擎不會把它當成正常頁面。請驗證時確認這一點。
   - 讀的是 `current` 符號連結，之後主站換版本、改 404 頁都**不用 reload Caddy**。

2. **確認不會影響 `/phobos`**：`reverse_proxy` 會把 Phobos 自己回的 404 原樣傳回，不會觸發 `handle_errors`，所以 `/phobos/*` 應該維持 Phobos 自己的 404。只接 404，Phobos 掛掉時的 502 也不會被換成「頁面不存在」。請驗證時順便確認。

3. **更新部署規格** `docs/08` §1.8：拿掉「沒有自訂 404 頁」這條限制，改成「靜態站的 404 由產物根目錄的 `/404.html` 提供（`handle_errors`）」，讓之後的靜態子路徑（例如 `/portfolio`）知道找不到的頁面會統一回這一頁。

## 順序

1. 先由 abbc-space 部署含 `/404.html` 的版本（等 batu 把 `develop` 併進 `main` 後執行 `scripts/deploy.sh deploy`）。
2. 再由 WebDevOps 套用 Caddyfile（`infra/scripts/apply-caddy.sh`）。

順序反過來也不會壞：`/404.html` 還沒部署時，`handle_errors` 找不到檔案，只是一樣回 404。

## 建議的驗證

```bash
# 找不到的路徑：狀態碼 404，內容是自訂頁
curl -sS -o /dev/null -w '%{http_code}\n' https://abbc-space.tw/no-such-page/      # 404
curl -sS https://abbc-space.tw/no-such-page/ | grep -o 'This page crossed the event horizon'
curl -sS -o /dev/null -w '%{http_code}\n' https://next.abbc-space.tw/no-such-page/ # 404

# 正常頁面不受影響
curl -sS -o /dev/null -w '%{http_code}\n' https://abbc-space.tw/                   # 200
curl -sS https://abbc-space.tw/robots.txt | head -n 3

# Phobos 的 404 還是 Phobos 自己的（不是黑洞頁）
curl -sS https://abbc-space.tw/phobos/no-such-page | grep -c 'event horizon'       # 0
```
