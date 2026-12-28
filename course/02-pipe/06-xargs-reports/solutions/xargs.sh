tr '\n' '\0' < 提出済み.txt | xargs -0 grep -h '^課題: ' | sed 's/^課題: //'
