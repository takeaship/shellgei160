bash backup.sh '1月 売上.csv' '2月 売上.csv' 議事録.txt
find backup -type f | sort
if shellcheck backup.sh >/dev/null; then echo 'shellcheck: 指摘なし'; else echo 'shellcheck: 指摘あり'; fi
