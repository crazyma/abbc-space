#!/usr/bin/env bash
# abbc-space 的部署腳本。依照 WebDevOps 的部署規格「靜態」章節：
#   本機 build → 上傳到新的 release 目錄 → 記下上一版並原子切換 current → 驗證（失敗自動回滾）
#   → 清理（保留最新 3 份＋current＋上一版）
#
# 用法：
#   scripts/deploy.sh deploy             build 目前的 HEAD 並部署（工作目錄要是乾淨的）
#   scripts/deploy.sh rollback [<id>]    切回上一版（releases/.previous）或指定的 release id，不重新 build
#   scripts/deploy.sh list               列出機器上的 release，標出 current 與上一版
#
# 上一版（規格 §0）：每次切換 current 前，把原本的 current 寫進 releases/.previous。
# 沒有 .previous（第一次部署）時，不帶參數的 rollback 會報錯中止。
#
# 環境變數：
#   DEPLOY_TARGET  SSH 目標，預設 abbc-web（~/.ssh/config 的 Host 別名，User 是 abbc-deploy）。
#                  IP 不寫進 repo（public repo 規則）。
#   SITE_URL       網址的 origin，build 與驗證都用它。預設正式網域 https://abbc-space.tw（W06 之後）。
#                  next.abbc-space.tw 和正式網域讀同一份產物，不需要另外部署。
set -euo pipefail

DEPLOY_TARGET="${DEPLOY_TARGET:-abbc-web}"
SITE_URL="${SITE_URL:-https://abbc-space.tw}"
SITE_URL="${SITE_URL%/}"
REMOTE_DIR="/srv/abbc-space"
KEEP=3
ID_RE='^[0-9]{8}-[0-9]{6}-[0-9a-f]{7,40}$'

cd "$(dirname "$0")/.."

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }
die() { printf '\033[31m✗ %s\033[0m\n' "$*" >&2; exit 1; }

SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10)
remote() { ssh "${SSH_OPTS[@]}" "$DEPLOY_TARGET" "$@"; }

valid_id() { [[ "$1" =~ $ID_RE ]]; }

# current 目前指向的 release id（沒有 current 時是空字串）
current_release() {
  local p
  p="$(remote "readlink '$REMOTE_DIR/current' || true")"
  if [ -n "$p" ]; then basename "$p"; fi
}

# releases/.previous 記的上一版 id（沒有時是空字串；內容可以是 id 或完整路徑）
previous_release() {
  local p
  p="$(remote "cat '$REMOTE_DIR/releases/.previous' 2>/dev/null || true" | tr -d '[:space:]')"
  if [ -n "$p" ]; then basename "$p"; fi
}

# 由新到舊列出 release id（release id 開頭是時間，用名稱排序就是時間順序）
list_releases() {
  remote "ls -1 '$REMOTE_DIR/releases'" | { grep -E "$ID_RE" || true; } | sort -r
}

# 切換 current：先寫 releases/.previous，再原子切換（規格 §0、「靜態」§1.2 步驟 4：current.tmp ＋ mv -T）
#   switch_to <id> <上一版>   上一版通常是切換前的 current；空字串表示沒有上一版（刪掉 .previous）。
#   自動回滾時由呼叫端傳入原本的 .previous，讓它恢復原狀。
switch_to() {
  local id="$1" prev="${2:-}"
  valid_id "$id" || die "release id 格式不對：$id"
  [ -z "$prev" ] || valid_id "$prev" || die "上一版的 release id 格式不對：$prev"
  remote bash -s -- "$REMOTE_DIR" "$id" "$prev" <<'EOF'
set -euo pipefail
dir="$1"; id="$2"; prev="${3:-}"
[ -f "$dir/releases/$id/index.html" ] || { echo "找不到 $dir/releases/$id/index.html" >&2; exit 1; }
if [ -n "$prev" ]; then
  printf '%s\n' "$prev" > "$dir/releases/.previous.tmp"
  mv -f "$dir/releases/.previous.tmp" "$dir/releases/.previous"
else
  rm -f "$dir/releases/.previous"
fi
ln -sfn "$dir/releases/$id" "$dir/current.tmp"
mv -Tf "$dir/current.tmp" "$dir/current"
EOF
  log "current → releases/${id}（上一版：${prev:-無}）"
}

http_code() {
  curl -sS -o /dev/null -w '%{http_code}' --max-time 15 -H 'Cache-Control: no-cache' "$1" || true
}

# 驗證（§1.2 步驟 5）：首頁 200；release 有 release.txt 的話，線上的內容要等於這個 id
verify() {
  local id="$1" code served
  code="$(http_code "$SITE_URL/")"
  [ "$code" = "200" ] || { echo "  $SITE_URL/ 回 ${code}（要 200）"; return 1; }
  echo "  $SITE_URL/ → 200"
  if remote "test -f '$REMOTE_DIR/releases/$id/release.txt'"; then
    served="$(curl -fsS --max-time 15 -H 'Cache-Control: no-cache' "$SITE_URL/release.txt" || true)"
    [ "$served" = "$id" ] || { echo "  release.txt 是「${served}」（要 ${id}）"; return 1; }
    echo "  $SITE_URL/release.txt → $id"
  fi
  if remote "test -f '$REMOTE_DIR/releases/$id/robots.txt'"; then
    code="$(http_code "$SITE_URL/robots.txt")"
    [ "$code" = "200" ] || { echo "  $SITE_URL/robots.txt 回 ${code}（要 200）"; return 1; }
    echo "  $SITE_URL/robots.txt → 200"
  fi
}

# 清理（§0、§1.2 步驟 7）：保留最新 KEEP 份，另外永遠保留 current 與上一版（.previous），最多 KEEP＋2 份
# （ssh 會在遠端重新解析參數，含 {} 的正規表示式不能當參數傳，所以寫在遠端腳本裡）
cleanup() {
  remote bash -s -- "$REMOTE_DIR" "$KEEP" <<'EOF'
set -euo pipefail
dir="$1"; keep="$2"
cur="$(basename "$(readlink "$dir/current")")"
prev="$(tr -d '[:space:]' < "$dir/releases/.previous" 2>/dev/null || true)"
prev="${prev##*/}"
{ ls -1 "$dir/releases" | grep -E '^[0-9]{8}-[0-9]{6}-[0-9a-f]{7,40}$' || true; } | sort -r | tail -n +"$((keep + 1))" | while read -r id; do
  [ "$id" = "$cur" ] && continue
  [ -n "$prev" ] && [ "$id" = "$prev" ] && continue
  rm -rf -- "$dir/releases/$id"
  echo "  刪除舊版 releases/$id"
done
EOF
}

cmd_deploy() {
  [ -z "$(git status --porcelain)" ] || die "工作目錄有沒 commit 的改動。先 commit，release id 才對得上 commit。"
  local sha ts id prev
  sha="$(git rev-parse --short=7 HEAD)"
  ts="$(TZ=Asia/Taipei date +%Y%m%d-%H%M%S)"
  id="$ts-$sha"
  log "release ${id}（$(git rev-parse --abbrev-ref HEAD)），目標 $SITE_URL"

  log "build"
  pnpm install --frozen-lockfile --silent
  rm -rf dist
  SITE_URL="$SITE_URL" pnpm -s build
  [ -f dist/index.html ] || die "dist/index.html 不存在"
  echo "$id" > dist/release.txt
  # 產物只放要公開的檔案（§1.3）
  local bad
  bad="$(find dist \( -name '.env*' -o -name '*.key' -o -name '*.pem' -o -name '*.map' \) -print)"
  [ -z "$bad" ] || die "產物裡有不該公開的檔案：$bad"

  local cur old_prev
  cur="$(current_release)"
  old_prev="$(previous_release)"
  log "上傳到 releases/$id/"
  rsync -a --delete -e "ssh ${SSH_OPTS[*]}" dist/ "$DEPLOY_TARGET:$REMOTE_DIR/releases/$id/"

  switch_to "$id" "$cur"
  log "驗證"
  if ! verify "$id"; then
    if [ -n "$cur" ]; then
      log "驗證失敗，回滾到 $cur"
      switch_to "$cur" "$old_prev"
      verify "$cur" || true
    fi
    die "部署失敗（releases/$id 留在機器上，可以 ssh 上去檢查）"
  fi

  log "清理舊版（保留最新 $KEEP 份＋current＋上一版）"
  cleanup || die "清理失敗（新版已上線並驗證過，只是舊版沒刪；可以手動檢查 releases/）"
  log "完成：$SITE_URL/ 是 ${id}（上一版：${cur:-無}）"
}

cmd_rollback() {
  local target="${1:-}" cur old_prev
  cur="$(current_release)"
  old_prev="$(previous_release)"
  [ -n "$cur" ] || die "機器上沒有 current，不能回滾"
  if [ -z "$target" ]; then
    target="$old_prev"
    [ -n "$target" ] || die "沒有上一版（releases/.previous 不存在，例如第一次部署），不能回滾。要切到特定版本就用 rollback <id>（先用 list 看有哪些）"
  fi
  valid_id "$target" || die "release id 格式不對：$target"
  [ "$target" != "$cur" ] || die "current 已經是 $target"
  log "回滾：$cur → $target"
  # 回滾後的上一版是原本的 current，所以再跑一次 rollback 就會切回來
  switch_to "$target" "$cur"
  log "驗證"
  if ! verify "$target"; then
    log "驗證失敗，切回 $cur"
    switch_to "$cur" "$old_prev"
    die "回滾失敗"
  fi
  log "完成：$SITE_URL/ 是 ${target}（上一版：${cur}，再跑一次 rollback 就會切回去）"
}

cmd_list() {
  local cur prev
  cur="$(current_release)"
  prev="$(previous_release)"
  list_releases | while read -r id; do
    if [ "$id" = "$cur" ]; then echo "* $id  (current)"
    elif [ "$id" = "$prev" ]; then echo "  $id  (上一版)"
    else echo "  $id"; fi
  done
  [ -n "$prev" ] || echo "（沒有 releases/.previous）"
}

case "${1:-}" in
  deploy) cmd_deploy ;;
  rollback) shift; cmd_rollback "${1:-}" ;;
  list) cmd_list ;;
  *) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
