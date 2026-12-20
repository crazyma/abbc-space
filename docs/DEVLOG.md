# 開發日誌 — abbc-space（主站，靜態網頁專案）

> 待辦、已完成（附日期）、待決問題。這裡是進度的單一事實來源。
> 開新工作前先在這裡記下要做什麼；完成後標成 `[x]` 並寫上日期（`YYYY-MM-DD`）。

---

## ✅ 票 01（A1）完成：匯集頁部署到 `next.abbc-space.tw`

> 來源：WebDevOps 交辦說明 `.scratch/multi-project-migration/briefs/abbc-space.md`（A1）。Blocked by WebDevOps W02（2026-12-14 已完成）。
> 票：`.scratch/hub-page/issues/01-hub-page-deploy.md`。

- [x] GitHub repo `crazyma/abbc-space`（public）與本機 `~/Workspace/abbc-space` 建立（2026-12-14）
- [x] `CLAUDE.md`：中文溝通、subagent 遵守 CLAUDE.md、DEVLOG、git-flow、push 前機密掃描、伺服器層交給 WebDevOps（2026-12-14）
- [x] git-flow：`develop`、`abbc.gitflow`、`--no-ff` mergeoptions、`pre-commit`／`pre-push` symlink 到 WebDevOps hooks（2026-12-14）
- [x] 機密掃描：`.claude/settings.json` 掛上 WebDevOps 的 push-gate 與 git-flow-guard hook；commit 作者 email 用 GitHub noreply（2026-12-14）
- [x] 框架：Astro（batu 2026-12-14 決定）
- [x] 匯集頁（標題＋連到 `/phobos`）＋ `robots.txt`（`/sitemap-index.xml` 與 `/phobos/sitemap.xml`）（2026-12-14）
- [x] 部署腳本 `scripts/deploy.sh`：deploy／rollback／list（2026-12-14）
- [x] 實際部署：`https://next.abbc-space.tw/` 回 200 顯示匯集頁，取代 W02 佔位頁；`/robots.txt`、`/release.txt` 驗證通過（2026-12-14）
- [x] 測試：不帶參數的 rollback 連退兩份（最後退到佔位頁）、再往前時正確報錯、指定 id 切回最新；故意讓驗證失敗（404）時自動回滾到上一份；重複 deploy 時只留 3 份（2026-12-14）
- [x] 修兩個部署腳本的坑：zh_TW locale 下 `$id（` 被當成變數名稱；ssh 會在遠端重新解析參數，含 `{7,40}` 的正規表示式被 brace expansion 拆開（2026-12-14）
- [x] 本機 `~/.ssh/config` 加上 `Host abbc-web`（`User abbc-deploy`；IP 只在本機），`scripts/deploy.sh list` 不設 `DEPLOY_TARGET` 也能連上（2026-12-14）
- [x] 回報給 WebDevOps（batu 轉達），WebDevOps 驗收完成（2026-12-15）

## ✅ 其他已完成

- [x] `robots.txt`：只有正式網域 `https://abbc-space.tw` 允許收錄並列出 sitemap；其他網域（`next` 測試網址）build 成 `Disallow: /`（batu 決定，2026-12-14）
- [x] 確認 `.claude/settings.json` 的 hook（push-gate、git-flow-guard）已生效：2026-12-14 本 repo 的 session 在寫入掃描 PASS 紀錄前 push，被 push-gate 擋下（2026-12-15 記錄）
- [x] 部署腳本依部署規格 `bcc4ac6`（WebDevOps `docs/08` §0）更新：切換前寫 `releases/.previous`；不帶參數的 rollback 切到 `.previous`，沒有就報錯中止；清理保留最新 3 份＋`current`＋上一版。在 `next` 實測：沒有 `.previous` 時 rollback 報錯、連跑兩次 rollback 會切過去再切回來、上一版不在最新 3 份時仍保留（共 4 份）、驗證失敗自動回滾且 `.previous` 恢復原狀（2026-12-15）

## ✅ W06：正式網域上線（2026-12-15）

- [x] WebDevOps 通知正式網域憑證好了；確認本機 `https://abbc-space.tw/` 回 200 後，從 `main`（`2fc1f0e`）執行 `SITE_URL=https://abbc-space.tw scripts/deploy.sh deploy` → release `20261215-151523-2fc1f0e`（2026-12-15）
- [x] 驗證：正式網域與 next 的 `release.txt` 都是新 id；`https://abbc-space.tw/robots.txt` Allow 並列出 `/sitemap-index.xml`、`/phobos/sitemap.xml`；next 的 `robots.txt` 由 Caddy 固定回 Disallow；`www` 301 到正式網域；`/phobos`、`/phobos/sitemap.xml` 200；canonical 是 `https://abbc-space.tw/`。已回報 WebDevOps（2026-12-15）
- [x] `deploy.sh` 與 `astro.config.mjs` 的 `SITE_URL` 預設值改成 `https://abbc-space.tw`；CLAUDE.md 部署段落更新（2026-12-15）

## ✅ 自訂 404 頁（2026-12-16）

> 來源：batu 在 claude.ai 上做的 artifact「404 · ABBC Space」（黑洞主題）。branch `feat/404-page`。

- [x] 搬進 `src/pages/404.astro`（build 出 `dist/404.html`）；「回到首頁」改連 `/`，左上「ABBC Space」也連回首頁；加 `noindex`；不套 `Base.astro`（全版設計，Base 的 body 樣式會打架）（2026-12-16）
- [x] 本機 build／preview 確認：sitemap 只有 `/`；preview 下未知路徑回 404 並顯示黑洞頁；桌面與窄螢幕截圖正常（2026-12-16）
- [x] 整理請 WebDevOps 協助的事項：`.scratch/404-page/webdevops-request.md`（Caddy `handle_errors 404` → `/404.html`、確認不影響 `/phobos`、更新 `docs/08` §1.8）（2026-12-16）
- [x] 需求已用 cross-session 訊息直接送給 WebDevOps session（batu 指示，2026-12-16）
- [x] batu 併進 `main`（`bbc9df7`）並部署 → release `20261216-145822-bbc9df7`。驗證：`/`、`/robots.txt` 200，`release.txt` 對得上；`/404.html` 在正式網域與 next 都是 200；sitemap 只有 `/`；`/no-such-page/` 仍回 Caddy 預設的 404（等 WebDevOps 加 `handle_errors`）（2026-12-16）
- [x] WebDevOps 套用 `handle_errors 404`（WebDevOps `36e112d`，Caddy 2.11.9），`docs/08` §1.8 改成「404 頁與已知限制」。本 repo 驗證：正式網域與 next 的未知路徑（含 `/phobosx`）回 404＋黑洞頁；`/`、`/robots.txt`、`/phobos` 200；`/phobos/no-such-page` 仍是 Phobos 自己的 404（2026-12-16）
- 規格補充（`docs/08` §1.8）：Caddy 只讀產物根目錄的 `404.html`，子路徑自己的 404 頁不會被用到；404 頁會出現在任何路徑底下，引用的資源要用絕對路徑或 inline
- 備註：`handle_errors` 的回應沒有壓縮（404 頁 4680B）。要壓縮的話由 WebDevOps 在 `handle_errors` 裡加 `encode`，不急

## ✅ 新首頁（ABBC Space 設計，2026-12-16）

> 來源：batu 在 claude.ai 上做的 artifact「ABBC Space」。branch `feat/home-page`。

- [x] 搬進 `src/pages/index.astro`；第一張「已上線」卡片從 AI Playground（claude.ai 私人 artifact，訪客打不開）改成 Phobos，連到 `/phobos`（batu 決定）；不套 `Base.astro`（全版設計），inline style 整理成 class（2026-12-16）
- [x] 保留 canonical、description、sitemap link；本機 build／preview 確認：sitemap 只有 `/`，桌面版畫面與原稿一致（2026-12-16）
- [x] batu 併進 `main`（`961dcaf`）並部署 → release `20261216-152708-961dcaf`。驗證：正式網域 `/` 200、title／canonical 正確、Phobos 卡片連 `/phobos`（200）；next 的 `release.txt` 也是新 id；`/robots.txt`、`/sitemap-0.xml` 200；未知路徑仍回 404 黑洞頁（2026-12-16）

## ✅ 手稿資料夾 `drafts/`（2026-12-16）

- [x] 根目錄 `drafts/` 放 batu 的靜態網頁手稿：加進 `.gitignore`；不在 `src/pages/`、`public/` 底下，所以不會被 build 進 `dist/`、也不會部署；ignore 的檔案不影響 `deploy.sh` 的「工作目錄乾淨」檢查。CLAUDE.md 目錄表補上說明（2026-12-16）

## ✅ AI 應用 Portfolio（`/ai-portfolio/`，2026-12-16）

> 來源：batu 在 claude.ai 做的 artifact「我的 AI 實作打線 · 台灣隊」＋手稿 `drafts/ai_portfolio/ai_portfolio.md`（文案與截圖）。branch `feat/ai-portfolio`。

- [x] 新頁 `src/pages/ai-portfolio/index.astro`：沿用台灣隊版的版面與配色（batu 指定，與首頁同一組顏色），文案換成手稿的 6 個作品；左上加「ABBC Space」連回首頁（2026-12-16）
- [x] 拿掉 hero 的「看作品」按鈕、標籤 chips 和作品目錄（batu 截圖指定）（2026-12-16）
- [x] 圖片框支援多張圖左右翻頁（scroll-snap，按鈕、圓點、觸控滑動、鍵盤左右鍵）；點圖開大圖；截圖放 `src/assets/ai-portfolio/`，用 `astro:assets` 轉成 webp（2026-12-16）
- [x] 本機 build／preview 確認：sitemap 多了 `/ai-portfolio/`；桌面與 390px 寬畫面正常；輪播的按鈕、圓點、停用狀態正確（2026-12-16）
- [x] public repo 個資：`scoreboard-4` 裡的投手姓名（兩處）用色塊遮掉（batu 決定）；隊名、背號保留（2026-12-16）

## ✅ AI Portfolio 調整＋首頁連結（2026-12-16）

> batu 看過本機預覽後提出。branch `feat/portfolio-lightbox`。

- [x] 首頁：把「02 · 製作中」卡片換成連到 `/ai-portfolio/` 的「02 · 已上線」卡片（淺藍底，和 Phobos 的深藍大卡區隔）；其餘製作中卡片維持 03～05（2026-12-16）
- [x] 作品頁：縮圖加大（版寬 1120、文字：圖片＝5:7、框高最高 560px）（2026-12-16）
- [x] 作品頁：點圖開 popup 圖片瀏覽（`<dialog>`，左右翻頁、鍵盤、手機滑動、點暗處或 Esc 關閉；關掉後框停在最後看的那張；cmd／ctrl＋點擊仍是新分頁開圖）。Chrome 實測桌面版，390px 寬用 headless 截圖確認（2026-12-16）

## ✅ 圖片瀏覽改成置中對話框（2026-12-16）

> batu：popup 是滿版的，想要 dialog 的呈現。branch `feat/lightbox-dialog`。

- [x] 燈箱從滿版深色改成置中白色對話框（最大 1120×880，四周半透明暗底）：標題列放作品名稱＋張數＋關閉鈕；中間淺藍底放圖；底列是左右翻頁鈕＋圖說。點對話框外面或 Esc 關閉，點框內不會關。Chrome 實測桌面版，390px 寬用 headless 截圖確認（2026-12-16）

## ✅ AI Portfolio 上線（2026-12-16）

- [x] batu 併進 `main`（`fbf1eec`）並部署 → release `20261216-230708-fbf1eec`。驗證：正式網域 `/`、`/ai-portfolio/` 200（`/ai-portfolio` 308 到有斜線的網址）；首頁有連到 `/ai-portfolio/`；title／canonical 正確；webp 截圖 200；sitemap 有 `/` 和 `/ai-portfolio/`；`/phobos` 200；未知路徑 404；next 的 `release.txt` 也是新 id（2026-12-16）

## ✅ AI Portfolio：回首頁的指引（2026-12-16）

> batu：作品頁應該要有回首頁的指引。branch `feat/portfolio-back-home`。

- [x] 頁首右上加「← 回首頁」按鈕（左上的「ABBC Space」本來就連回首頁，但不明顯）；頁尾加「← 回到 ABBC Space 首頁」。桌面與 390px 寬截圖確認（2026-12-16）
- [x] batu 併進 `main`（`243b218`）並部署 → release `20261216-231747-243b218`。驗證：正式網域 `/ai-portfolio/` 200，頁首與頁尾都有連到 `/` 的回首頁連結；`/` 200；next 的 `release.txt` 也是新 id（2026-12-16）

## ✅ 首頁：第一張卡片標題改成「台灣球員動態」（2026-12-16）

> batu 指定。branch `feat/home-phobos-title`。

- [x] 首頁「01 · 已上線」卡片標題從「Phobos」改成「台灣球員動態」（連結仍是 `/phobos`，說明文字不變）。本機 build 截圖確認（2026-12-16）
- [x] 說明文字前面加上「追蹤台灣球員每天的賽況。」（batu 指定），原本的「棒球進階數據：用數字看球員、看比賽。」保留（2026-12-16）
- [x] batu 併進 `main`（`4a101a2`）並部署 → release `20261216-232507-4a101a2`。驗證：正式網域首頁第一張卡片是「台灣球員動態」與新說明；next 的 `release.txt` 也是新 id（2026-12-16）

## ✅ AI Portfolio：作品順序調整（2026-12-16）

> batu 指定。branch `feat/portfolio-order`。

- [x] 順序改成：Scoreboard、旅外球員追蹤＋棒球知識家、Player Profile Creator、新聞追蹤器、揮棒動態捕捉、Line Bot。編號 01～06 與左右交錯照新順序自動產生；本機 build 截圖確認（2026-12-16）
- [x] batu 併進 `main`（`d9831c5`）並部署 → release `20261216-232634-d9831c5`。驗證：正式網域 `/ai-portfolio/` 作品順序正確；next 的 `release.txt` 也是新 id（2026-12-16）

## ✅ favicon 與頁首 logo 改成左上右下（2026-12-20）

> batu：頁籤圖示換成 ABBC 的 logo，並把兩個幾何圖形改成左上右下排列。比較過並排、重疊、白底、「圓形咬掉方形一角」等版本後，batu 選 H1（圓形咬掉方形一角，中間留一小段縫）。原本的並排樣式（A）留在 `docs/brand/` 當參考。branch `feat/favicon`。

- [x] `public/favicon.svg`（H1）＋ `favicon.ico`（16/32/48，舊瀏覽器、Safari 備援）＋ `apple-touch-icon.png`（180，白底）（2026-12-20）
- [x] 所有頁面（`Base.astro`、首頁、404、AI Portfolio）的 `<head>` 加上 icon 連結（2026-12-20）
- [x] 首頁、AI Portfolio 的頁首 logo 換成 H1（`src/components/BrandMark.astro`）；404 頁首原本就沒有圖形，不動（2026-12-20）
- [x] `docs/brand/`：H1 與原本並排樣式 A 的 SVG＋幾何說明（2026-12-20）
- [x] 本機 build 截圖確認：首頁、AI Portfolio 頁首；`dist/` 三頁都有 icon 連結（2026-12-20）
- [x] batu 併進 `main`（`59f3389`）並部署 → release `20261220-152129-59f3389`。驗證：正式網域 `/favicon.svg`、`/favicon.ico`、`/apple-touch-icon.png` 都是 200 且 content-type 正確；首頁、AI Portfolio、404 都有 icon 連結，兩頁頁首是新圖形；next 的 `release.txt` 也是新 id。`/phobos` 頁面沒有自己的 icon 連結，瀏覽器會退回抓根目錄的 `/favicon.ico`，所以也會顯示新圖示（2026-12-20）

## ❓ 待決問題

（目前沒有）

