# 08 壊れにくいスクリプトを書く

空白を含む名前、途中の失敗、大きな入力で壊れないシェルスクリプトを書き、実行する前に問題を見つける方法を学びます。
エージェントが書いたスクリプトを読んで、危ないところを指摘できるようになるのが目標です。

## 古典と現代の対応

| やりたいこと | 古典 | 現代 | 使い分け |
|---|---|---|---|
| 構文だけ調べる | `bash -n script.sh` | `shellcheck script.sh` | `bash -n` はどこにでもあり、最初の構文エラーで止まる。`shellcheck` はクォート漏れなど、動くが危ない書き方まで指摘する |
| 失敗したら止める | `set -e` | `set -euo pipefail` | 新しく書くスクリプトは後者から始める。ただし `pipefail` には落とし穴がある（後述） |
| 後片付けを必ず行う | 最後の行で `rm` | `trap '...' EXIT` | 途中で止まっても動くのは `trap` だけ |
| 何が実行されたか追う | `bash -x script.sh` | 同じ | 展開後のコマンドが `+` 付きで表示される |
| 時間を測る | `time cmd` | `hyperfine 'cmd1' 'cmd2'` | `time` は1回。`hyperfine` は何度も測ってばらつきを出し、複数のコマンドを比べる |

## クォートで名前を守る

変数をダブルクォートで囲まないと、シェルは中身を空白で分割し、`*` などをファイル名に展開します。
`printf '[%s]\n'` は受け取った引数を1つずつ括弧で囲んで表示するので、分割が見えます。

```
$ f='1月 売上.csv'
$ printf "[%s]\n" $f
[1月]
[売上.csv]
$ printf "[%s]\n" "$f"
[1月 売上.csv]
```

スクリプトの引数全体は `"$@"` で受け取ります。クォートしない `$@` は、引数の中の空白でも分割します。

```
$ set -- 'a b' c
$ printf "[%s]\n" $@
[a]
[b]
[c]
$ printf "[%s]\n" "$@"
[a b]
[c]
```

規則は1つです。変数とコマンド置換 `$(...)` は、分割したい理由がない限り `"..."` で囲みます。

## set -euo pipefail

3つの設定をまとめて書く定型です。

- `-e`: コマンドが失敗したら、そこでスクリプトを止める
- `-u`: 定義していない変数を使ったらエラーにする
- `-o pipefail`: パイプの途中のコマンドが失敗したら、パイプ全体を失敗とみなす

`-e` がないと、失敗しても次の行へ進みます。

```
$ bash -c 'cd /存在しない; echo ここまで来る'
bash: line 1: cd: /存在しない: No such file or directory
ここまで来る
$ bash -c 'set -e; cd /存在しない; echo ここまで来る'
bash: line 1: cd: /存在しない: No such file or directory
$ echo $?
1
```

`cd` に失敗したまま次の `rm` に進むスクリプトを想像してください。`-u` も同じ種類の事故を防ぎます。空の変数がパスの先頭に来ると、`/` になります。

```
$ bash -c 'echo "対象: $DIR/"'
対象: /
$ bash -c 'set -u; echo "対象: $DIR/"'
bash: line 1: DIR: unbound variable
$ bash -c 'echo "対象: ${DIR:?}/"'
bash: line 1: DIR: parameter null or not set
```

`set -u` が止めるのは未定義のときだけです。`${DIR:?}` は空文字のときも止めます。

`pipefail` がないと、パイプの終了ステータスは最後のコマンドのものになります。

```
$ bash -c 'false | true; echo $?'
0
$ bash -c 'set -o pipefail; false | true; echo $?'
1
```

落とし穴があります。`sort | head` のように、後ろのコマンドが入力を読み切らずに終わると、前のコマンドは書き込み先を失い、SIGPIPE というシグナルで終了します。`pipefail` はこれも失敗として扱うので、入力が大きいときだけスクリプトが黙って止まります。08-04 で確かめます。

`-e` には例外も多くあります。`if` の条件、`&&` や `||` の左側、`!` を付けたコマンドの失敗では止まりません。`set -e` は安全網であって、エラー処理の代わりにはなりません。

## trap で後片付けする

`trap 'コマンド' EXIT` は、スクリプトが終わるときに必ずコマンドを実行します。正常終了でも、`set -e` による途中終了でも、Ctrl-C で止めたときでも動きます（`kill -9` は例外）。

```
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
```

`trap` の中身はシングルクォートで囲みます。ダブルクォートだと、`trap` を書いた時点で `$tmp` が展開されます。今回はどちらでも動きますが、後で変数を変えるスクリプトでは結果が変わります。

`trap '' 2` のように空のコマンドを渡すと、そのシグナルを無視します。`qdata/practice/trap.bash` はこの形で Ctrl-C を効かなくしています（`sleep 10000` するので、読むだけにしてください）。

## 実行する前に調べる

中身を知らないスクリプトは、実行する前に読みます。`bash -n` は構文だけを調べ、何も実行しません。次の `list.sh` は `if` に対応する `fi` がありません。

```
$ cat -n list.sh
     1	#!/usr/bin/env bash
     2	for f in *.csv; do
     3	  if [[ -s $f ]]; then
     4	    echo "$f"
     5	done
$ bash -n list.sh
list.sh: line 5: syntax error near unexpected token `done'
list.sh: line 5: `done'
```

`bash` は、おかしいと気づいた5行目を報告します。間違いの元は3行目です。`shellcheck` は対応する `if` まで指してくれます。`-f gcc` は1件を1行で出す形式です。

```
$ shellcheck -f gcc list.sh
list.sh:2:1: note: The mentioned syntax error was in this for loop. [SC1009]
list.sh:3:3: error: Couldn't find 'fi' for this 'if'. [SC1046]
list.sh:3:3: error: Couldn't parse this if expression. Fix to allow more checks. [SC1073]
list.sh:5:1: error: Expected 'fi' matching previously mentioned 'if'. [SC1047]
list.sh:5:5: error: Unexpected keyword/token. Fix any mentioned problems and try again. [SC1072]
```

構文エラーがなくなると、`shellcheck` は動くけれど危ない書き方を指摘し、直し方も示します。

```
$ shellcheck backup.sh
In backup.sh line 7:
for f in $@; do
         ^-- SC2068 (error): Double quote array expansions to avoid re-splitting elements.
...
```

`SC2068` のような番号で検索すると、`https://www.shellcheck.net/wiki/SC2068` に理由と例が載っています。指摘を消すためだけに `# shellcheck disable=...` を書くのではなく、まず理由を読みます。

動かしながら追うときは `bash -x` を使います。各行が展開された後の形で、`+` 付きで標準エラー出力に出ます。

## 速さを測る

`hyperfine` は同じコマンドを何度も実行して、平均とばらつきを出します。最大値を求める2つの方法を比べた例です。2つとも `100000` を出すことは先に確かめてあります（計測値はマシンで変わります）。

```
$ hyperfine --shell=bash --warmup 3 'seq 100000 | sort -n | tail -n 1' 'seq 100000 | awk '\''$1>m{m=$1} END{print m}'\'''
Benchmark 1: seq 100000 | sort -n | tail -n 1 (166 runs)
                mean     ±       σ          min     …     max
  Wall Time     16.8 ms  ±     1.3 ms      15.6 ms  …    25.0 ms
  ...
Benchmark 2: seq 100000 | awk '$1>m{m=$1} END{print m}' (115 runs)
                mean     ±       σ          min     …     max
  Wall Time     23.8 ms  ±     0.8 ms      22.9 ms  …    27.3 ms           +41.7%  (1.4x slower)
```

全体を並べ替える `sort` のほうが、1回なめるだけの `awk` より速く終わりました。差は約 7ms で、ばらつき（σ）の 1ms 前後よりずっと大きいので、この条件では本当の差です。読む前の予想と測った結果が食い違うことはよくあります。理由を推測で決めず、データ量を10倍にして測り直すなど、条件を変えて確かめます。

数字を信じる前に確かめることがあります。

- 比べるコマンドの出力が同じか。答えが違うなら速さを比べる意味はありません
- 測っているのが本当にその処理か。`hyperfine` は既定でコマンドの出力を捨てます。出力先によって振る舞いを変えるコマンドがあります（08-06）
- パイプなどシェルの文法を使うなら `--shell=bash`、使わないなら `-N` を付けます。`hyperfine` 2.0 では、パイプを含むコマンドにどちらも付けないとエラーになります

## エージェントと使うときの視点

- エージェントが書いたスクリプトは、実行させる前に `shellcheck` を通すよう頼みます。「`shellcheck` の指摘がなくなるまで直して」と言えば、クォート漏れの多くが消えます
- スクリプトに `rm`、`mv`、`cd` があったら、その行で使う変数が空のとき何が起きるかを読みます。`set -u` や `"${VAR:?}"` があるかを見ます
- `set -euo pipefail` と書いてあっても安心しません。`| head`、`| grep -q` のように途中で読むのをやめるパイプがあれば、SIGPIPE で止まらないかを確かめます
- 一時ファイルを作るスクリプトなら、`trap ... EXIT` で消しているかを見ます
- 知らないスクリプトは、実行する前に読みます。`curl ... | bash` のように中身を見ずに実行する提案には、まず保存して読むよう頼みます
- 「速くして」と頼むときは、`hyperfine` で前後を比べた結果も出させます。出力が同じことの確認とセットにします

## 演習

| ID | 課題 | 主に使うもの |
|---|---|---|
| 08-01 | 実行せずに構文エラーの行を見つける | `bash -n`、`shellcheck -f gcc`、`2>&1` |
| 08-02 | 引数でも標準入力でも受け取るスクリプト | `$#`、`read`、`${1:-...}`、ヒアドキュメント |
| 08-03 | 空白を含むファイル名でも壊れないようにする | クォート、`"$@"`、`shellcheck` |
| 08-04 | 大きな入力でだけ黙って失敗するスクリプトを直す | `pipefail`、SIGPIPE、終了ステータス |
| 08-05 | 途中で失敗しても一時ファイルを残さない | `trap ... EXIT`、`mktemp` |
| 08-06 | 速さを測り、その数字を説明する（自動採点なし） | `hyperfine` |
