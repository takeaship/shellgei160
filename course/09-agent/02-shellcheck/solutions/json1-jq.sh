shellcheck -S warning -f json1 cleanup.sh | jq -r '.comments[] | "\(.line) SC\(.code)"' | uniq
