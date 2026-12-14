# 開發日誌 — abbc-space（主站，靜態網頁專案）

> 待辦、已完成（附日期）、待決問題。這裡是進度的單一事實來源。
> 開新工作前先在這裡記下要做什麼；完成後標成 `[x]` 並寫上日期（`YYYY-MM-DD`）。

---

## ▶️ 進行中：票 01（A1）匯集頁部署到 `next.abbc-space.tw`

> 來源：WebDevOps 交辦說明 `.scratch/multi-project-migration/briefs/abbc-space.md`（A1）。Blocked by WebDevOps W02（2026-12-14 已完成）。
> 票：`.scratch/hub-page/issues/01-hub-page-deploy.md`。

- [x] GitHub repo `crazyma/abbc-space`（public）與本機 `~/Workspace/abbc-space` 建立（2026-12-14）
- [x] `CLAUDE.md`：中文溝通、subagent 遵守 CLAUDE.md、DEVLOG、git-flow、push 前機密掃描、伺服器層交給 WebDevOps（2026-12-14）
- [x] git-flow：`develop`、`abbc.gitflow`、`--no-ff` mergeoptions、`pre-commit`／`pre-push` symlink 到 WebDevOps hooks（2026-12-14）
- [x] 機密掃描：`.claude/settings.json` 掛上 WebDevOps 的 push-gate 與 git-flow-guard hook；commit 作者 email 用 GitHub noreply（2026-12-14）
- [x] 框架：Astro（batu 2026-12-14 決定）
- [x] 匯集頁（標題＋連到 `/phobos`）＋ `robots.txt`（`/sitemap-index.xml` 與 `/phobos/sitemap.xml`）（2026-12-14）
- [x] 部署腳本 `scripts/deploy.sh`：deploy／rollback／list（2026-12-14）
- [ ] 實際部署：`https://next.abbc-space.tw/` 回 200 顯示匯集頁；測試回滾
- [ ] 回報給 WebDevOps（batu 轉達）

## ❓ 待決問題

- `next.abbc-space.tw` 是測試網址，目前 `robots.txt` 是 `Allow: /`，搜尋引擎可能收錄測試站。要不要在非正式網域 build 時改成 `Disallow: /`？
