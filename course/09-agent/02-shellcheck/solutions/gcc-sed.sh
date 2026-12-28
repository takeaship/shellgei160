shellcheck -S warning -f gcc cleanup.sh | sed -E 's/^[^:]*:([0-9]+):.*\[(SC[0-9]+)\]$/\1 \2/' | sort -u -k1,1n -k2
