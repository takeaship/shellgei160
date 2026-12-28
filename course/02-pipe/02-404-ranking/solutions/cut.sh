cut -d' ' -f7,9 access.log | grep ' 404$' | cut -d' ' -f1 | sort | uniq -c | sort -rn | head -5 | sed -E 's/^ +//'
