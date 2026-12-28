cat > report.sh <<'SCRIPT'
#!/usr/bin/env bash
# 売上CSV（日付,支店,金額。1行目は見出し）から支店ごとの合計を出す
set -euo pipefail

tmp=$(mktemp ./work.XXXXXX)
trap 'rm -f "$tmp"' EXIT
tail -n +2 "$1" > "$tmp"
awk -F, '{sum[$2] += $3} END {for (k in sum) print k, sum[k]}' "$tmp" | sort
SCRIPT
