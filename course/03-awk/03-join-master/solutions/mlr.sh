mlr --inidx --ifs space --onidx --ofs space \
  label date,time,code,sub,qty \
  then join -f stones_master -l 1,2 -r code,sub -j code,sub \
  then put '$amount = $qty * $4' \
  then stats1 -a sum -f amount -g code,sub,3 \
  then sort -f code,sub \
  sales
