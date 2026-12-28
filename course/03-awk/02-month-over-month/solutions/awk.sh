awk -F, 'NR == 1 {print $0 ",-"} NR > 1 {printf "%s,%+.1f%%\n", $0, ($2 / prev - 1) * 100} {prev = $2}' mom.csv
