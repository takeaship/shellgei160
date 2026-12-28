seq 100000 | bash top10.sh
echo "終了ステータス: $?"
if grep -qx 'set -euo pipefail' top10.sh; then echo 'set 行: あり'; else echo 'set 行: なし'; fi
