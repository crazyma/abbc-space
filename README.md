# abbc-space

`abbc-space.tw` 的主站：所有靜態網頁都放在這個 repo，用 [Astro](https://astro.build) build 一次、整包部署。子專案掛在 `/<專案>`。

```bash
pnpm install
pnpm dev                      # 本機開發
pnpm build                    # 產物在 dist/
scripts/deploy.sh deploy      # 部署（見 CLAUDE.md「部署」）
scripts/deploy.sh rollback    # 回滾到上一份
```
