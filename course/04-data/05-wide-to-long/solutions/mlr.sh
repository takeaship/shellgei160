mlr --ipprint --onidx --ofs space \
  put '$file = sub(FILENAME, "^data_", "")' \
  then reshape -r '^[A-Z]$' -o col,value \
  then reorder -f file \
  data_U data_V
