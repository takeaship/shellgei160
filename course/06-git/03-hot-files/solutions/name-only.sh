git clone -q repo.bundle repo && cd repo && git log --format= --name-only | grep -v '^$' | sort | uniq -c | sort -k1,1nr -k2 | head -5 | sed 's/^ *//'
