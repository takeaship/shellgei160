awk 'NR == FNR {name[$1 " " $2] = $3; price[$1 " " $2] = $4; next}
     ($3 " " $4) in name {k = $3 " " $4; sum[k] += $5 * price[k]}
     END {for (k in sum) print k, name[k], sum[k]}' stones_master sales | sort
