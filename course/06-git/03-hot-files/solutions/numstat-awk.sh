git clone -q repo.bundle repo && cd repo && git log --format= --numstat | awk -F'\t' 'NF == 3 { n[$3]++ } END { for (f in n) print n[f], f }' | sort -k1,1nr -k2 | head -5
