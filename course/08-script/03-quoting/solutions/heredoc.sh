cat > backup.sh <<'SCRIPT'
#!/usr/bin/env bash
# 引数で渡したファイルを backup/ にコピーし、行数とファイル名を表示する
set -euo pipefail

dest=backup
mkdir -p "$dest"
for f in "$@"; do
  cp -- "$f" "$dest/"
  echo "$(wc -l < "$f") $f"
done
SCRIPT
