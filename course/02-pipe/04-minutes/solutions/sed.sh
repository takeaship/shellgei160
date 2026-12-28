sed '/^$/d' gijiroku.txt | paste -d: - - | sed 's/^すず:/鈴木:/; s/^さと:/佐藤:/; s/^やま:/山田:/'
