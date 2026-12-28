rg -v '^$' gijiroku.txt | paste -d: - - | sd '^すず:' '鈴木:' | sd '^さと:' '佐藤:' | sd '^やま:' '山田:'
