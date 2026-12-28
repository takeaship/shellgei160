# 08-03 空白を含むファイル名でも壊れないようにする

`backup.sh` は、引数で渡したファイルを `backup/` にコピーし、行数とファイル名を表示するスクリプトです。
名前に空白がないファイルでは動きますが、`1月 売上.csv` を渡すと失敗します。

```
$ bash backup.sh '1月 売上.csv'
cp: cannot stat '1月': No such file or directory
```

`backup.sh` を直してください。採点に出すコマンドは `backup.sh` を書き換えるところまでです（`sed -i` で直す、ヒアドキュメントで書き直す、のどちらでも構いません）。

採点では、そのあとで次の3つを実行し、出力を比べます。

```
bash backup.sh '1月 売上.csv' '2月 売上.csv' 議事録.txt
find backup -type f | sort
if shellcheck backup.sh >/dev/null; then echo 'shellcheck: 指摘なし'; else echo 'shellcheck: 指摘あり'; fi
```

正解なら1行目は `3 1月 売上.csv`、最後の行は `shellcheck: 指摘なし` になります。

- まず `shellcheck backup.sh` を実行し、どの行のどの変数が問題かを読んでください
- 表示の形式（`行数 ファイル名`）は変えません

## 発展

- `-` で始まる名前のファイル（`-メモ.txt`）を渡すとどうなりますか。`cp` に `--` を付けると何が変わりますか
- `for f in $@` と `for f in "$@"` と `for f in "$*"` の違いを、`printf '[%s]\n'` で確かめてください
