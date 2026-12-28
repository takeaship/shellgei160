awk '{r = ($1 < 20191001 || $2 ~ /^\*/) ? 8 : 10; sum[r] += int($3 * (100 + r) / 100)} END {for (r in sum) print r, sum[r]}' kakeibo.txt | sort -n
