rg -o ':(\d\d):\d\d:\d\d' -r '$1' access.log | sd '^(0.|1[01])$' '午前' | sd '^\d+$' '午後' | sort | uniq -c | sd '^ +' ''
