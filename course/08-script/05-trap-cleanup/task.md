# 08-05 途中で失敗しても一時ファイルを残さない

`report.sh` は売上CSVから支店ごとの合計を出します。途中で `mktemp` で一時ファイル `work.XXXXXX` を作り、最後に消します。

```
$ bash report.sh 売上.csv
仙台 27000
博多 27000
札幌 44500
```

存在しないファイルを渡すと、`set -e` で途中終了し、一時ファイルが残ります。

```
$ bash report.sh 存在しない.csv
tail: cannot open '存在しない.csv' for reading: No such file or directory
$ ls work.*
work.GI23uN
```

`trap` を使って、成功しても途中で失敗しても一時ファイルが消えるようにしてください。採点に出すコマンドは `report.sh` を書き換えるところまでです。

採点では、そのあとで次を実行し、出力を比べます。

```
bash report.sh 売上.csv; echo "終了ステータス: $?"
bash report.sh 存在しない.csv; echo "終了ステータス: $?"
echo "残った一時ファイル: $(find . -name 'work.*' | wc -l)"
```

正解なら、2回目の終了ステータスは `1` のまま、最後の行は `残った一時ファイル: 0` になります。

## 発展

- `trap` を `mktemp` の行より前に書くと、何が起きる可能性がありますか（`set -u` との関係を考えてください）
- 一時ファイルを複数作るなら、`mktemp -d` で一時ディレクトリを1つ作り、それを丸ごと消す形にしてください
- リポジトリの `qdata/practice/trap.bash` と `notrap.bash` を**実行せずに**読んでください。`trap '' 2` は何をしていますか。どちらも `sleep 10000` するので、試すなら `sleep` の秒数を短くしたコピーで試します

出典: 発展で 160本ノック の `qdata/practice/trap.bash`、`notrap.bash` を参照。演習のデータは合成
