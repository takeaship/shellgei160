git clone -q repo.bundle repo && cd repo && git log --format=%ct | sed p | sed '1d;$d' | paste - - | awk '{ printf "%.1f\n", ($1 - $2) / 3600 }'
