mlr --inidx --ifs space --onidx --ofs space \
  put '$rate = ($1 < 20191001 || $2 =~ "^\*") ? 8 : 10; $yen = int($3 * (100 + $rate) / 100)' \
  then stats1 -a sum -f yen -g rate \
  then sort -n rate \
  kakeibo.txt
