git clone -q repo.bundle repo && cd repo && git log --format=%an | sort | uniq -c | sort -rn | sed 's/^ *//'
