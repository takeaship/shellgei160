tr '\n' '\0' < 提出済み.txt | xargs -0 rg -I -j1 '^課題: (.*)' -r '$1'
