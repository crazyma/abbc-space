# abbc-space — 主站（靜態網頁專案）

> GitHub：`crazyma/abbc-space`（**public**）。本機路徑：`~/Workspace/abbc-space`。

`abbc-space.tw` 是 batu 的多專案匯集站：`/` 是主站，子專案掛在 `/<專案>`。本 repo 是「靜態網頁專案」：主頁和所有靜態頁面（之後的 `/portfolio` 等）都放在這裡，用 Astro build 一次、整包部署。動態專案（例如 Phobos）各自一個 repo。

背景決策在 WebDevOps repo（`~/Workspace/WebDevOps/docs/adr/decisions.md`），可以唯讀參考：ADR-001（匯集站）、ADR-008（git-flow）、ADR-009（靜態子專案都放這裡）、ADR-010（一個 repo 一個 agent）。

## 溝通

1. **一律用中文回覆**。專有名詞（Astro、Caddy、rsync…）可以保留英文。
2. 開 subagent 時，要在指示裡要求它也遵守本檔的所有規則。

## 目錄

| 位置 | 用途 |
|---|---|
| `src/pages/` | 頁面。`index.astro` 是匯集頁；靜態子專案一個資料夾，例如 `src/pages/portfolio/` → `/portfolio/` |
| `src/layouts/` | 共用版型 |
| `src/pages/robots.txt.ts` | 整個網域唯一的 `robots.txt`（列出主站 sitemap 與動態子專案的 sitemap） |
| `scripts/deploy.sh` | 部署與回滾（照 WebDevOps 的部署規格） |
| `docs/DEVLOG.md` | 待辦與進度的**單一事實來源** |
| `.scratch/<feature>/issues/NN-*.md` | 實作切片票（進版控；public，不能寫 IP、id、秘密） |
| `drafts/` | batu 的靜態網頁手稿（**gitignore，不進版控也不會部署**：deploy 只上傳 `dist/`，而 `dist/` 只來自 `src/pages/` 與 `public/`）。要上線的稿子搬進 `src/pages/` |
| `.claude/settings.json` | 權限規則，以及 WebDevOps 提供的 push-gate、git-flow-guard hook |

## 邊界（ADR-010）

- **只在本 repo 寫檔、commit、push**。其他 repo（WebDevOps、Phobos）可以唯讀參考，不修改。
- **伺服器層不歸我們管**：Caddy、`/srv` 的建立、sudoers、DNS、憑證都是 WebDevOps 的事。需要配合時，寫在回報或交接裡，由 batu 帶回 WebDevOps。
- 部署只照**部署規格**做：`~/Workspace/WebDevOps/docs/08-deploy-contract.md` 的「靜態」章節。規格不清楚或不夠用，也寫在回報裡，不要自己猜著改機器。

## 工作流程

1. **開工前先在 `docs/DEVLOG.md` 記下要做的事**；完成後標成 `[x]` 並寫上日期。
2. 票放在 `.scratch/<feature>/issues/NN-*.md`；開新票前先問 batu 要不要用 `/to-tickets`。里程碑與待決問題寫回 DEVLOG。
3. **git-flow（ADR-008）**：
   - `main`＝已部署並驗證過的版本；`develop`＝整合中；工作一律在 working branch（`feat/`、`fix/`、`docs/`、`chore/`），從 `develop` 開。**小改動也要開 branch**。
   - 收尾：working branch commit → 掃描 → push → `git switch develop && git merge --no-ff <branch>` → push develop → 刪掉已合併的 working branch（本機與遠端）。
   - **`develop` 併進 `main` 由 batu 執行**：先問 batu，同意後請 batu 輸入 `! git -C ~/Workspace/abbc-space checkout main && git -C ~/Workspace/abbc-space merge --no-ff develop`，agent 再 push main。
   - `main`／`develop` 不能直接 commit，git hook 會擋。
   - 同一個 repo 一次只開一個 Claude Code session；要平行處理就用 `git worktree add`。
4. **每次 push 前**，照 WebDevOps `docs/07` §5.1：
   - 開 `secret-scan` subagent 掃描要 push 的 commit（沒有這個 agent type 時，開 general-purpose subagent，請它先完整讀 `~/Workspace/WebDevOps/.claude/agents/secret-scan.md` 並照做）。
   - **把報告原文貼在回覆裡**。
   - PASS 就執行 `python3 ~/Workspace/WebDevOps/.claude/hooks/push-gate.py mark ~/Workspace/abbc-space` 再 push；FAIL 就先修正再重新掃描。
   - push-gate hook 會擋下沒有 PASS 紀錄的 push；gitleaks pre-push hook 也會再掃一次。

## 部署

```bash
scripts/deploy.sh deploy             # build 目前的 HEAD → 上傳新 release → 原子切換 current → 驗證（失敗自動回滾）→ 清理（保留最新 3 份＋current＋上一版）
scripts/deploy.sh rollback [<id>]    # 切回上一版（releases/.previous）或指定 release，不重新 build；沒有上一版就報錯
scripts/deploy.sh list               # 列出機器上的 release
```

- 工作目錄要是乾淨的（release id 是 `<台灣時間>-<短 sha>`，要對得上 commit）。
- SSH 目標預設是 `~/.ssh/config` 的 `Host abbc-web`（`User abbc-deploy`）；可以用 `DEPLOY_TARGET` 覆寫。
- 部署目標是正式網域 `https://abbc-space.tw`（`SITE_URL` 預設值；2026-12-15 W06 切換到新機器）。`next.abbc-space.tw` 讀同一份產物，`/robots.txt` 由 Caddy 固定回 `Disallow`，不用另外部署。
- 新增靜態子路徑：在 `src/pages/` 加資料夾即可，不用改 Caddy。

## 秘密（public repo）

- 規則以 `~/Workspace/WebDevOps/docs/07` 為準。本 repo 是 **public**：
  - 🔴 密碼、token、私鑰、`.env` 一律不能出現。
  - 🟡 **IP、Linode id、個人 email** 也不能寫。機器的 IP 只放在本機 `~/.ssh/config`。
- commit 的作者 email 用 GitHub 的 noreply 地址（本機 `git config user.email`，見下面）。

## 本機設定（重新 clone 後要再設一次）

```bash
git config abbc.gitflow true
git config branch.main.mergeoptions --no-ff
git config branch.develop.mergeoptions --no-ff
git config user.email "1557282+crazyma@users.noreply.github.com"
ln -s ~/Workspace/WebDevOps/tools/git-hooks/pre-commit .git/hooks/pre-commit
ln -s ~/Workspace/WebDevOps/tools/git-hooks/pre-push   .git/hooks/pre-push
pnpm install
```
