mlr --csv --implicit-csv-header --headerless-csv-output \
  step -a shift_lag -f 2 \
  then put '${2_shift_lag} == "" { $3 = "-" } ${2_shift_lag} != "" { $3 = fmtnum(($2 / ${2_shift_lag} - 1) * 100, "%+.1f") . "%" }' \
  then cut -o -f 1,2,3 \
  mom.csv
