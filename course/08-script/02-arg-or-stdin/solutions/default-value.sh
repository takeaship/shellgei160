cat > double.sh <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
n=${1:-$(cat)}
echo $((n * 2))
SCRIPT
