git clone -q repo.bundle repo && cd repo && git log --format=%ct | awk 'NR > 1 { printf "%.1f\n", (prev - $1) / 3600 } { prev = $1 }'
