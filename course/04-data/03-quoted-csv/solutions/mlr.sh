mlr --csv \
  put '$売上 = $数量 * $単価' \
  then stats1 -a sum -f 売上 -g 顧客 \
  then rename 売上_sum,売上 \
  then sort -nr 売上 \
  orders.csv
