# ABBC Space 的 logo 圖形

| 檔案 | 說明 |
|---|---|
| `logo-mark.svg` | 現行版（2026-12-20 起）：左上深藍方形、右下紅色圓形，圓形咬掉方形一角，中間留一小段縫。`public/favicon.svg` 與 `src/components/BrandMark.astro` 用的是同一個圖形 |
| `logo-mark-a-side-by-side.svg` | 舊版（A）：方形與圓形左右並排。留作參考 |

## 現行版的幾何（32 × 32 畫布）

- 方形：`(2, 2)`～`(20, 20)`，圓角 3.5，顏色 `#0b2a6f`（`--primary`）
- 圓形：圓心 `(22.5, 22.5)`，半徑 8，顏色 `#d7192f`（`--secondary`）
- 咬口：以圓心為中心、半徑 11 的圓切掉方形（縫寬 3）

改圖形時，`public/favicon.svg`、`public/favicon.ico`、`public/apple-touch-icon.png`、`BrandMark.astro` 要一起更新。
