rg -o '"[A-Z]+ (\S+) [^"]*" 404 ' -r '$1' access.log | sort | uniq -c | sort -rn | head -5 | sd '^ +' ''
