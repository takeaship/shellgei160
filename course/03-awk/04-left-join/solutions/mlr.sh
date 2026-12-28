mlr --inidx --ifs space --onidx --ofs space \
  label id,score \
  then put '$id = leftpad($id, 3, "0")' \
  then join --ul -j id -l 1 -r id -f students.txt \
  then unsparsify --fill-with 0 \
  then sort -f id \
  scores.txt
