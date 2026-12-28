cat > double.sh <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ge 1 ]]; then
  n=$1
else
  read -r n
fi
echo $((n * 2))
SCRIPT
