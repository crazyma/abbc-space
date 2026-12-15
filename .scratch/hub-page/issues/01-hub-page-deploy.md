# 01 — 主站匯集頁部署到 `next.abbc-space.tw`（WebDevOps 稱 A1）

Status: done
Blocked by: WebDevOps W02（`next.abbc-space.tw` 佔位頁＋部署規格「靜態」章節）— 2026-12-14 已完成

## 範圍

匯集頁只要「證明整條路是通的」：網站標題加一個連到 `/phobos` 的連結。主頁真正的設計與內容之後另外規劃。

## 驗收條件

- [x] GitHub repo `crazyma/abbc-space`（public）與本機 `~/Workspace/abbc-space`，名稱一致
- [x] `CLAUDE.md`
- [x] git-flow（`develop`、`abbc.gitflow`、`--no-ff`、hooks symlink）
- [x] push 前機密掃描（WebDevOps `docs/07` §5，public repo 規則）
- [x] 框架：Astro
- [x] 匯集頁＋`robots.txt`（自己的 sitemap 與 `/phobos/sitemap.xml`）
- [x] 部署腳本：本機 build → 新 release 目錄 → 原子切換 `current`；可重複執行；可回滾
- [x] `https://next.abbc-space.tw/` 回 200，顯示匯集頁（取代佔位頁）— 2026-12-14

## 完成後回報給 WebDevOps

repo 網址、框架、部署與回滾指令；部署規格不清楚的地方；需要伺服器層配合的事。

## Comments

- 2026-12-15：完成。next 驗收後回報 WebDevOps；W06 正式網域上線，`https://abbc-space.tw/` 的 release 是 `20261215-151523-2fc1f0e`。
