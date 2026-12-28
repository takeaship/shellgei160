#!/usr/bin/env bash
set -euo pipefail
trap 'rm -f .tmp.top10' EXIT

sort | head > .tmp.top10

echo "+++++TOP 10+++++"
cat .tmp.top10
