# 01 見る・探す

ファイルの中身を見て、目的の行やファイルを探せるようになります。エージェントが `rg` や `find` で調べた結果を、どこまで信じてよいか判断できるようにもなります。

## 古典と現代の対応

| やりたいこと | 古典 | 現代 | 使い分け |
|---|---|---|---|
| ファイルの中身を見る | `cat`、`less` | `bat` | 空白や改行を確かめるなら `bat -A`（`cat -A`）。パイプに流すときは `cat` で十分 |
| ディレクトリの中を見る | `ls -la` | `eza -la`、`eza --tree` | 構造を一目で見るなら `eza --tree`。スクリプトやエージェントの出力を読むなら `ls` |
| 行を探す | `grep`、`grep -r` | `rg` | 手元のリポジトリを探すなら `rg`。どのサーバーにもあるのは `grep` |
| ファイルを名前で探す | `find` | `fd` | 普段は `fd`。日時・権限・サイズで絞る、見つけたものを消すといった細かい指定は `find` |
| 文字コードを変えて探す | `iconv` + `grep` | `rg -E` | `rg -E euc-jp` なら変換せずにそのまま探せる |

## 見る: bat と eza

`bat` は色付きの `cat` です。`-A` を付けると、空白やタブ、改行を記号で表示します。インデントのずれや、行末の余計な空白を見つけるのに使います。

```
$ bat -A --style=plain qdata/134/hoge.py
#!/usr/bin/env·python␊
␊
for·i·in·range(1,10):␊
····print(i)␊
·····print(i+1)␊
····print(i+2)␊
```

`·` が空白、`␊` が改行（LF）です。5行目だけ空白が5つあるとわかります。`cat -A` でも同じことができ、こちらは空白をそのまま、行末を `$` で表示します。

`eza --tree` は、ディレクトリの入れ子を木の形で表示します。

```
$ eza --tree qdata/21
qdata/21
├── dir_a
│   ├── file_1
│   └── file_2
├── dir_b
│   ├── dir_a
│   │   └── file_1
│   ├── dir_c
│   │   ├── file_1
│   │   └── file_2
│   ├── file_1
│   └── file_2
└── dir_c
    └── dir_b
        ├── dir_a
        │   └── file_1
        ├── file_1
        └── file_2
```

深いディレクトリでは `--level 2` で深さを制限します。`-a` を付けると `.` で始まる隠しファイルも表示します。

`bat` と `eza` は、人が端末で見るための道具です。出力をパイプで次のコマンドに渡すときは、`cat` と `ls` を使います。

## 行を探す: grep と rg

`grep` も `rg` も、正規表現に合う行を出力します。正規表現は、文字の並びの条件を書く記法です。`^` は行頭、`$` は行末を表します。

```
$ grep -n pool qdata/5/ntp.conf
16:# on 2011-02-08 (LP: #104525). See http://www.pool.ntp.org/join.html for
18:pool 0.ubuntu.pool.ntp.org iburst
19:pool 1.ubuntu.pool.ntp.org iburst
20:pool 2.ubuntu.pool.ntp.org iburst
21:pool 3.ubuntu.pool.ntp.org iburst
24:pool ntp.ubuntu.com
42:# Needed for adding pool entries
$ rg -n '^pool' qdata/5/ntp.conf
18:pool 0.ubuntu.pool.ntp.org iburst
19:pool 1.ubuntu.pool.ntp.org iburst
20:pool 2.ubuntu.pool.ntp.org iburst
21:pool 3.ubuntu.pool.ntp.org iburst
24:pool ntp.ubuntu.com
```

よく使うオプションは両方でほぼ同じです。`-n` 行番号、`-i` 大文字小文字を区別しない、`-v` 合わない行、`-w` 単語として合う、`-l` ファイル名だけ、`-c` 件数、`-o` 合った部分だけ。`rg` にはさらに、`-t py`（Python のファイルだけ）、`-g '!tests/'`（グロブで除外）、`-r '$1'`（合った部分を置き換えて出力）があります。

### 既定の動作の違い

ディレクトリを探すときの既定の動作が、`grep -r` と `rg` で大きく違います。

| | `grep -r` | `rg` | `rg` で変えるには |
|---|---|---|---|
| 再帰 | `-r` を付けたときだけ | 既定で再帰する | |
| `.` で始まる隠しファイル | 探す | 探さない | `--hidden` |
| `.gitignore` に書いたファイル | 探す | 探さない（git リポジトリの中だけ） | `--no-ignore` |
| バイナリファイル | `Binary file ... matches` とだけ出す | NUL バイトを見つけた時点で読むのをやめる | `-uuu` か `-a` |
| たどる途中で見つけたシンボリックリンク | `-R` のときだけ読む | 読まない | `-L` |
| 複数ファイルの出力順 | 引数・ディレクトリの順 | 並列に読むので毎回変わりうる | `--sort path` か `-j1` |
| パスを省略したとき | カレントディレクトリ（`-r` のとき） | 標準入力がパイプなら標準入力を読む | パスを書く |

`-u` を重ねると、制限を外せます。`-u` は `--no-ignore`、`-uu` はさらに `--hidden`、`-uuu` はさらにバイナリも探します。

小さな git リポジトリで確かめます。`dist/` は `.gitignore` で無視し、`.cache/` は隠しディレクトリです。空の一時ディレクトリで試します。

```
$ cd "$(mktemp -d)"
$ git init -q
$ mkdir src dist .cache
$ echo 'dist/' > .gitignore
$ echo '# TODO: 割引を実装' > src/cart.py
$ echo '// TODO: 割引を実装' > dist/bundle.js
$ echo 'TODO: あとで消す' > .cache/memo.txt
$ grep -rl TODO . | sort
./.cache/memo.txt
./.git/hooks/sendemail-validate.sample
./dist/bundle.js
./src/cart.py
$ rg -l TODO
src/cart.py
$ rg -l -uu TODO | sort
.cache/memo.txt
.git/hooks/sendemail-validate.sample
dist/bundle.js
src/cart.py
$ rg -l -uu -g '!.git' TODO | sort
.cache/memo.txt
dist/bundle.js
src/cart.py
```

`grep -r` は `.git` の中まで探しています。`rg` は既定では `src/cart.py` だけを返します。ビルドの成果物や依存ライブラリを探さずに済むので、普段は速くて便利です。反面、「見つからない」が「存在しない」を意味しません。`rg --files` を実行すると、`rg` が探す対象のファイル一覧を確かめられます。

git リポジトリの外では `.gitignore` は効きません。演習の採点は git の外の一時ディレクトリで行うので、`.gitignore` による除外は起きません。

## ファイルを探す: find と fd

`fd` は名前でファイルを探します。パターンは正規表現で、ファイル名のどこかに合えば対象です。隠しファイルと `.gitignore` の扱いは `rg` と同じで、`-H` で隠しファイル、`-I` で無視されたファイルも探します。

```
$ fd file_2 qdata/21 | sort
qdata/21/dir_a/file_2
qdata/21/dir_b/dir_c/file_2
qdata/21/dir_b/file_2
qdata/21/dir_c/dir_b/file_2
```

`find` と `fd` の書き方の対応です。

| やりたいこと | `find` | `fd` |
|---|---|---|
| ファイルだけ | `find DIR -type f` | `fd -t f . DIR` |
| 名前で絞る | `find . -name '*.py'` | `fd -e py`、`fd -g '*.py'` |
| 深さを限る | `find . -maxdepth 1` | `fd -d 1` |
| 見つけたものにコマンドを実行 | `find . -name '*.log' -exec gzip {} +` | `fd -e log -X gzip` |

`fd` の出力は先頭に `./` が付かず、順番は毎回変わりえます。比べたり採点したりするときは `| sort` を付けます。

```
$ fd -t f . qdata/21/dir_b | sort
qdata/21/dir_b/dir_a/file_1
qdata/21/dir_b/dir_c/file_1
qdata/21/dir_b/dir_c/file_2
qdata/21/dir_b/file_1
qdata/21/dir_b/file_2
$ find qdata/21/dir_b -type f | sort
qdata/21/dir_b/dir_a/file_1
qdata/21/dir_b/dir_c/file_1
qdata/21/dir_b/dir_c/file_2
qdata/21/dir_b/file_1
qdata/21/dir_b/file_2
```

`find` は条件を左から順に評価します。`-delete` のような動作も条件の1つとして並ぶので、書く順番で結果が変わります。`find . -delete -name '*.tmp'` は、`-name` を調べる前に `-delete` が実行され、すべてのファイルを消します。消す前に、同じ条件を `-print` で実行して一覧を確かめます。

## 文字コードの違うファイルを探す

古いシステムのファイルや Windows で作ったファイルは、UTF-8 ではないことがあります。`rg` も `grep` も、そのままでは UTF-8 の検索語に一致しません。

```
$ rg 田代 qdata/77
$ echo $?
1
$ rg -E euc-jp 田代 qdata/77
qdata/77/meme_euc:古池や田代飛びこむ水の音
```

`rg` の終了ステータス `1` は「見つからなかった」です。`-E`（`--encoding`）で文字コードを指定すると、その文字コードとして読み、UTF-8 で出力します。`grep` では、`iconv -f EUC-JP -t UTF-8` で変換してからパイプで渡します。

文字コードの見当を付けるには `file` を使います。ただし判定は不確かで、このデータの EUC-JP のファイルは `ISO-8859 text` と表示されます。

```
$ file qdata/77/*
qdata/77/meme_euc:  ISO-8859 text
qdata/77/meme_sjis: Non-ISO extended-ASCII text, with CRLF line terminators
qdata/77/meme_utf8: Unicode text, UTF-8 text
```

`with CRLF line terminators` は、改行が Windows 形式（CR と LF の2文字）だという意味です。行末に CR が残ると、`$` を使った検索や行の比較が合わなくなります。

## エージェントと使うときの視点

- エージェントはコードを調べるとき `rg` を多用します。「該当なし」と報告されたら、隠しファイル、`.gitignore`、シンボリックリンク、文字コードのどれかで漏れていないかを考えます。「`rg -uu` でも探して」「`rg --files` で対象を見せて」と頼むと確かめられます
- `rg PATTERN` のようにパスを省いたコマンドは、標準入力がパイプのときに標準入力を読んで止まります。スクリプトやエージェントのコマンドが返ってこないときは、パスが書かれているかを見ます
- `rg` と `fd` の出力順は決まっていません。2回の結果を `diff` で比べるときや、件数の上位を見るときは `| sort` か `--sort path` が付いているかを確かめます
- `grep -r` を `node_modules` や `.git` のある場所で実行すると、時間がかかり、関係ない行が大量に出ます。エージェントが `grep -r` を使っていたら、除外の指定（`--exclude-dir`）があるかを見ます
- `find ... -delete` や `fd ... -X rm` は、探す条件がそのまま消す範囲になります。実行させる前に、同じ条件で一覧だけを出させます
- 頼むときは、範囲と出力の形を指定し、使ったコマンドも見せてもらいます。例「`src/` 以下の Python ファイルで `charge(` を呼んでいる行を、ファイル名と行番号付きで探して。使ったコマンドも見せて」

## 演習

| ID | 課題 | 主に使うもの |
|---|---|---|
| 01-01 | 拡張子が `.exe` のファイル名を抜き出す | `rg`、`grep`、`$` |
| 01-02 | 設定ファイルから pool のホスト名を抜き出す | `rg -o -r`、`grep` + `cut` |
| 01-03 | ディレクトリごとに深さを変えてファイルを探す | `fd -d`、`find -maxdepth`、`eza --tree` |
| 01-04 | インデントが崩れた行を見つける | 正規表現のくり返し、`rg -n`、`bat -A` |
| 01-05 | コードベースの TODO を数える | `rg -t -g -w -c`、`grep -r --include --exclude-dir` |
| 01-06 | 文字コードの違うファイルから探す | `rg -E`、`iconv`、`tr -d '\r'` |
