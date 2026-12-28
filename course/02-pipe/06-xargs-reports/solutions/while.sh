while IFS= read -r f; do grep '^課題: ' "$f"; done < 提出済み.txt | sed 's/^課題: //'
