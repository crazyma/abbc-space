#!/usr/bin/env bash
# abbc-space 的部署腳本。依照 WebDevOps 的部署規格「靜態」章節：
#   本機 build → 上傳到新的 release 目錄 → 原子切換 current → 驗證（失敗自動回滾）→ 只留最新 3 份
#
# 用法：
#   scripts/deploy.sh deploy             build 目前的 HEAD 並部署（工作目錄要是乾淨的）
#   scripts/deploy.sh rollback [<id>]    切回上一份（或指定的 release id），不重新 build
#   scripts/deploy.sh list               列出機器上的 release，標出 current
#
# 環境變數：
#   DEPLOY_TARGET  SSH 目標，預設 abbc-web（~/.ssh/config 的 Host 別名，User 是 abbc-deploy）。
#                  IP 不寫進 repo（public repo 規則）。
#   SITE_URL       網址的 origin，build 與驗證都用它。預設 https://next.abbc-space.tw；
#                  正式網域切換後用 https://abbc-space.tw。
set -euo pipefail

DEPLOY_TARGET="${DEPLOY_TARGET:-abbc-web}"
SITE_URL="${SITE_URL:-https://next.abbc-space.tw}"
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

# 由新到舊列出 release id（release id 開頭是時間，用名稱排序就是時間順序）
list_releases() {
  remote "ls -1 '$REMOTE_DIR/releases'" | { grep -E "$ID_RE" || true; } | sort -r
}

# 原子切換 current（部署規格「靜態」§1.2 步驟 4：先建 current.tmp，再用 mv -T 取代）
switch_to() {
  local id="$1"
  valid_id "$id" || die "release id 格式不對：$id"
  remote bash -s -- "$REMOTE_DIR" "$id" <<'EOF'
set -euo pipefail
dir="$1"; id="$2"
[ -f "$dir/releases/$id/index.html" ] || { echo "找不到 $dir/releases/$id/index.html" >&2; exit 1; }
ln -sfn "$dir/releases/$id" "$dir/current.tmp"
mv -Tf "$dir/current.tmp" "$dir/current"
EOF
  log "current → releases/$id"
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

# 只留最新 KEEP 份，current 指向的那份不刪（§1.2 步驟 7）
# （ssh 會在遠端重新解析參數，含 {} 的正規表示式不能當參數傳，所以寫在遠端腳本裡）
cleanup() {
  remote bash -s -- "$REMOTE_DIR" "$KEEP" <<'EOF'
set -euo pipefail
dir="$1"; keep="$2"
cur="$(basename "$(readlink "$dir/current")")"
{ ls -1 "$dir/releases" | grep -E '^[0-9]{8}-[0-9]{6}-[0-9a-f]{7,40}$' || true; } | sort -r | tail -n +"$((keep + 1))" | while read -r id; do
  [ "$id" = "$cur" ] && continue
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

  prev="$(current_release)"
  log "上傳到 releases/$id/"
  rsync -a --delete -e "ssh ${SSH_OPTS[*]}" dist/ "$DEPLOY_TARGET:$REMOTE_DIR/releases/$id/"

  switch_to "$id"
  log "驗證"
  if ! verify "$id"; then
    if [ -n "$prev" ]; then
      log "驗證失敗，回滾到 $prev"
      switch_to "$prev"
      verify "$prev" || true
    fi
    die "部署失敗（releases/$id 留在機器上，可以 ssh 上去檢查）"
  fi

  log "清理舊版（保留 $KEEP 份）"
  cleanup || die "清理失敗（新版已上線並驗證過，只是舊版沒刪；可以手動檢查 releases/）"
  log "完成：$SITE_URL/ 是 ${id}（上一份：${prev:-無}）"
}

cmd_rollback() {
  local target="${1:-}" cur
  cur="$(current_release)"
  if [ -z "$target" ]; then
    # current 之後（比較舊）的第一份
    target="$(list_releases | awk -v cur="$cur" 'found { print; exit } $0 == cur { found = 1 }')"
    [ -n "$target" ] || die "找不到比 current（${cur}）更舊的 release"
  fi
  valid_id "$target" || die "release id 格式不對：$target"
  [ "$target" != "$cur" ] || die "current 已經是 $target"
  log "回滾：$cur → $target"
  switch_to "$target"
  log "驗證"
  if ! verify "$target"; then
    log "驗證失敗，切回 $cur"
    switch_to "$cur"
    die "回滾失敗"
  fi
  log "完成：$SITE_URL/ 是 ${target}（$cur 保留在 releases/，要回去就 rollback ${cur}）"
}

cmd_list() {
  local cur
  cur="$(current_release)"
  list_releases | while read -r id; do
    if [ "$id" = "$cur" ]; then echo "* $id  (current)"; else echo "  $id"; fi
  done
}

case "${1:-}" in
  deploy) cmd_deploy ;;
  rollback) shift; cmd_rollback "${1:-}" ;;
  list) cmd_list ;;
  *) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
