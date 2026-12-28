awk '$1 ~ /^[0-9]+$/ {cpu[$12] += $9} END {for (c in cpu) printf "%.1f %s\n", cpu[c], c}' top.log | sort -k1,1nr | head -n 5
