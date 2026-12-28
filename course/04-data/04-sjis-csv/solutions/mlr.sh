iconv -f CP932 -t UTF-8 expenses.csv |
  mlr --csv \
    stats1 -a sum -f 金額 -g 部署 \
    then rename 金額_sum,金額 \
    then sort -nr 金額
