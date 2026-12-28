mlr --inidx --ifs space --repifs --onidx --ofs space \
  filter 'is_int($1)' \
  then stats1 -a sum -f 9 -g 12 \
  then sort -nr 9_sum \
  then head -n 5 \
  then put '${9_sum} = fmtnum(${9_sum}, "%.1f")' \
  then reorder -f 9_sum \
  top.log
