# 06 Git と開発作業をシェルで調べる

リポジトリの履歴と中身を、表として取り出して集計できるようになります。
「誰がどのファイルをよく触っているか」「TODO はどこに残っているか」「この変更はいつ入ったか」に、コマンド1行で答えます。

この章の演習は、勤怠集計ツールの小さなリポジトリ（作者4人、コミット18件）を使います。`repo.bundle` はリポジトリを1ファイルにまとめたもので、`git clone` で展開できます。
作り方は [make-repo.sh](make-repo.sh) にあります。作者と日時を固定しているので、何度作っても同じ履歴になります。

例のコマンドは、展開したリポジトリの中で実行します。

```
$ git clone -q course/06-git/repo.bundle /tmp/kintai && cd /tmp/kintai
```

## 古典と現代の対応

| やりたいこと | 古典 | 現代 | 使い分け |
|---|---|---|---|
| 履歴を1行ずつ取り出す | `git log` を `grep` と `awk` で削る | `git log --format='%an%x09%s'` | 最初から必要な列だけ出す |
| 変更されたファイルを数える | `git log --stat` を目で読む | `git log --format= --name-only` / `--numstat` | 集計するなら後者 |
| 管理下のファイルを列挙する | `find . -path ./.git -prune -o -type f -print` | `git ls-files` | Git の中なら ls-files |
| 文字列を探す | `grep -rn` | `git grep -n`、`rg -n` | 管理下だけなら git grep、作業ツリー全体なら rg |
| 差分を読む | `git diff` | `git diff` を `delta` で表示 | 読むのは delta、加工するのは素の出力 |

## git log を表として使う

`--format` で、コミットごとに出す項目を決められます。`%x09` はタブです。

```
$ git log --format='%h %ad %an %s' --date=short -3
8e74d94 2026-04-15 Suzuki Ichiro ログ出力を追加
5dac0ec 2026-04-15 Sato Hanako 丸め処理のテストを追加
d80d87c 2026-04-14 Suzuki Ichiro 空行を読み飛ばす
```

よく使う項目です。一覧は `git log --help` の PRETTY FORMATS にあります。

| 項目 | 意味 |
|---|---|
| `%h` / `%H` | 短いハッシュ / 完全なハッシュ |
| `%an` / `%ae` | 作者の名前 / メールアドレス |
| `%ad` | 作者の日時。形式は `--date=short`、`--date=iso` などで決める |
| `%ct` | コミットの日時（UNIX 秒）。差を計算するときに使う |
| `%s` | 件名（コミットメッセージの1行目） |

`--format=`（空）にすると、コミットの行を出さずにファイルの情報だけを出せます。`--name-only` は変更したファイル名、`--numstat` は `追加行数<TAB>削除行数<TAB>パス` です。

```
$ git log -1 --format='%s' --numstat 855d85a
旧レポートを新形式に合わせる

4	2	scripts/old report.py
3	3	src/kintai/report.py
```

パスや期間で絞り込めます。`--` の後ろはパスの指定です。

```
$ git log --format='%h %s' -- 'scripts/*'
855d85a 旧レポートを新形式に合わせる
368d339 エクスポートの出力先を設定可能に
99ad734 エクスポート用スクリプトを追加
dd21ba1 月次レポートの出力を追加
```

`--since=2026-04-13` のように日付だけを書くと、時刻は「今の時刻」になります。その日の朝のコミットが漏れるので、`--since='2026-04-13 00:00'` と時刻まで書きます。

```
$ git log --since='2026-04-13 00:00' --format='%ad%x09%an%x09%s' --date=short
2026-04-15	Suzuki Ichiro	ログ出力を追加
2026-04-15	Sato Hanako	丸め処理のテストを追加
2026-04-14	Suzuki Ichiro	空行を読み飛ばす
2026-04-13	Tanaka Ken	旧レポートを新形式に合わせる
2026-04-13	ci-bot	依存関係を更新
```

## 管理下のファイルを扱う: git ls-files と pathspec

`git ls-files` は Git が管理しているファイルを出します。`.git/` の中身や、`.gitignore` で無視したファイルは出ません。

```
$ git ls-files '*.py'
scripts/old report.py
src/kintai/__init__.py
src/kintai/calc.py
src/kintai/io.py
src/kintai/report.py
tests/test_calc.py
tests/test_io.py
```

`'*.py'` は pathspec（Git のパス指定）です。シェルではなく Git が解釈するので、クォートして渡します。`*` は `/` もまたぐので、サブディレクトリの `.py` も対象です。
pathspec は `git add`、`git diff`、`git grep`、`git log` で同じように使えます。

| オプション | 出すもの |
|---|---|
| `git ls-files -m` | 変更されたファイル（削除も含む） |
| `git ls-files -o --exclude-standard` | 未追跡のファイル（無視されたものを除く） |
| `-z` | 区切りを改行ではなく NUL にする。`xargs -0` と組み合わせる |

ファイル名に空白があると、`git ls-files | xargs git add` は名前を2つに分けて渡します。`-z` と `xargs -0` を使うか、`git add -u -- '*.py'` のように pathspec で済ませます。

## 中身を探す: git grep、rg、git log -S

`git grep` は管理下のファイルだけを探します。`rg` は作業ツリーを探し、`.gitignore` に書かれたものと隠しファイル（`.` で始まるもの）を飛ばします。

```
$ git grep -c TODO
.github/workflows/test.yml:1
docs/spec.md:1
scripts/export.sh:1
src/kintai/calc.py:1
```

同じことを `rg -c TODO` ですると、`.github/` が隠しディレクトリなので出てきません。`rg --hidden` にすると、今度は `.git/hooks/` のサンプルまで拾います。`rg --hidden -g '!.git'` で `.git/` だけを除きます。
「管理下のファイルだけ」を `rg` で探すなら、`git ls-files -z | xargs -0 rg -n -H パターン` の形もあります。

`rg` は、パスを省略し、標準入力が端末でない（パイプやエージェント経由の実行）とき、標準入力を検索します。何も流れてこないと待ち続けます。スクリプトやエージェントに書かせるときは `rg パターン .` とパスを明示します。

いつ入った変更かを探すには `git log -S` を使います。その文字列が増えたり減ったりしたコミットを出します。行ごとに最後に変更したコミットを見るのは `git blame` です。

```
$ git log --oneline -S'HOLIDAYS'
ac2f4f9 休日出勤の判定を修正
$ git blame -L 4,5 src/kintai/calc.py
ac2f4f9 (Sato Hanako 2026-04-07 13:06:00 +0900 4) # TODO: 祝日カレンダーを外部ファイルにする
ac2f4f9 (Sato Hanako 2026-04-07 13:06:00 +0900 5) HOLIDAYS = {"2026-04-29", "2026-05-03", "2026-05-04", "2026-05-05", "2026-05-06"}
```

## 差分を読む: delta

`delta` は `git diff` の出力に、構文の色付け、行番号、単語単位の強調を加えます。読むための道具で、出力を加工するときには使いません。

```
git diff | delta                 # 1回だけ使う
git diff | delta --side-by-side  # 左右に並べる
git config --global core.pager delta                        # git の表示を常に delta にする
git config --global interactive.diffFilter 'delta --color-only'   # git add -p でも使う
git config --global delta.navigate true                     # n / N でファイル単位に移動する
```

`core.pager` を設定しても、パイプやファイルに出すとき（端末でないとき）はページャを通らないので、`| wc -l` などの集計には影響しません。

変更の全体像を先に見るには `--stat` を使います。

```
$ git diff --stat HEAD~3 HEAD
 src/kintai/calc.py   | 1 +
 src/kintai/io.py     | 6 +++++-
 src/kintai/report.py | 4 ++++
 tests/test_calc.py   | 6 ++++++
 4 files changed, 16 insertions(+), 1 deletion(-)
```

## エージェントと使うときの視点

- エージェントが変更を終えたら、報告を読む前に `git status --short` と `git diff --stat` を見ます。報告にないファイルが変わっていないか、想定外に大きい差分がないかがすぐわかります。中身は `git diff | delta` で読みます
- `git add -A` や `git add .` を提案されたら、未追跡のファイル（`.env`、生成物、ログ）を巻き込まないか `git status --short` で確かめます。必要なものだけを pathspec で指定する形（`git add -- src/ tests/`）に直してもらいます
- `git checkout -- .`、`git restore .`、`git reset --hard`、`git clean -fd` はコミットしていない作業を消します。`git push --force` は他人の変更を消すことがあります。実行前に止まって理由を聞きます。詳しくは [09 章](../09-agent/README.md) で扱います
- `git shortlog` と `rg` は、端末につながっていないと標準入力を読みに行きます。エージェントの実行が止まったら、この2つを疑います。`git shortlog -sn HEAD`、`rg パターン .` のように対象を明示します
- 頼むときは出力の形を指定します。「`git log --format` で日付・作者・件名をタブ区切りで、2026-04-13 以降」のように言うと、そのまま集計に回せる出力が返ってきます

## 演習

コマンドは `git clone -q repo.bundle repo && cd repo && ...` の形で始めます（06-05 だけは `bash setup.sh && cd repo && ...`）。

| ID | 課題 | 主に使うもの |
|---|---|---|
| 06-01 | 作者ごとのコミット数を数える | `git log --format`、`git shortlog` |
| 06-02 | リポジトリに残った TODO と FIXME を探す | `git grep`、`rg` |
| 06-03 | よく変更されるファイルの上位5件 | `--name-only`、`--numstat`、`sort`、`uniq -c` |
| 06-04 | コミットの間隔を時間で出す | `%ct`、`awk` |
| 06-05 | Python ファイルの変更だけをステージする | `git ls-files -z`、`xargs -0`、pathspec |
| 06-06 | 作者ごとの追加行数と削除行数 | `--numstat`、`awk` |
