awk 'NR == FNR {score[$1 + 0] = $2; next} {print $1, $2, ($1 + 0) in score ? score[$1 + 0] : 0}' scores.txt students.txt
