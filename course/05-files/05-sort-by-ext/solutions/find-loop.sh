find . -maxdepth 1 -type f -name '*.*' -print0 | while IFS= read -r -d '' f; do ext=${f##*.}; mkdir -p -- "$ext" && mv -- "$f" "$ext/"; done
