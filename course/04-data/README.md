# 04 構造化データ: JSON・YAML・CSV

JSON・YAML・CSV を、形式を理解するツールで正しく読み書きできるようになります。
柱は2つです。JSON と YAML は `jq` と `yq` で扱う。CSV は `awk -F,` や `cut -d,` で割らず、`mlr` か `duckdb` で扱う。

例のコマンドはリポジトリのルートで実行します。

## 古典と現代の対応

| やりたいこと | 古典 | 現代 | 使い分け |
|---|---|---|---|
| JSON から値を取り出す | `grep -o '"name": *"[^"]*"'` | `jq -r '.name'` | 常に jq。grep は改行や入れ子で壊れる |
| YAML から値を取り出す | `sed -n 's/^name: //p'` | `yq '.name'` | 常に yq |
| CSV の列を取り出す・集計する | `cut -d, -f2`、`awk -F,` | `mlr --icsv`、`duckdb` | 引用符が1つでもあれば mlr か duckdb |
| CSV と JSON を変換する | なし | `mlr --icsv --ojson cat`、`yq -p csv -o json` | mlr |
| 文字コードを変換する | `iconv -f CP932 -t UTF-8` | 同じ（`iconv`） | 変わらない |
| 表に SQL を書く | `sort \| uniq -c`、`awk` の連想配列 | `duckdb -c "SELECT ..."` | 結合や集計が重なるなら duckdb |

## jq: JSON の道具

`jq` は「フィルタ」を JSON に当てて、結果の JSON を出します。`.` は入力全体、`.title` はキー、`.authors[]` は配列の各要素です。
`-r` は文字列の引用符を外して出し、`-c` は1件を1行に詰めて出します。

```
$ jq -r '.authors[]' qdata/practice/article.json | head -3
今杉
上泉
田村
$ jq '.authors | length' qdata/practice/article.json
6
```

`|` は jq の中のパイプで、左の結果を右のフィルタに渡します。`select(条件)` で絞り、`"\(式)"` で文字列に埋め込みます。

```
$ jq -c '.Fruits[] | select(.Price >= 100)' qdata/54/fruits.json
{"Name":"Apple","Quantity":3,"Price":100}
{"Name":"Orange","Quantity":15,"Price":110}
{"Name":"Banana","Quantity":6,"Price":100}
$ jq -r '.Fruits[] | "\(.Name)\t\(.Quantity * .Price)"' qdata/54/fruits.json
Apple	300
Orange	1650
Mango	9000
Banana	600
Kiwifruit	2000
```

1行に1つの JSON が並ぶ形式を JSON Lines（NDJSON）と呼びます。ログでよく見ます。`jq` は1行ずつ処理するので、そのまま読めます。
全行を1つの配列にまとめて扱いたいときは `-s`（slurp）を付けます。前後の行を比べるときに使います。

```
$ jq -r '.timestamp' qdata/55/watch_log.json | head -2
2020-01-18 18:06:52
2020-01-18 18:07:06
$ jq -s 'length' qdata/55/watch_log.json
6
```

知らない JSON は、まず `jq 'keys'` や `jq '.[0]'` で形を見てから式を書きます。マニュアルは `man jq` にあります。

## yq: YAML も同じ式で

`yq`（mikefarah 版）は jq とほぼ同じ式で YAML を扱います。`-o json` で JSON に、`-p json` で JSON を読みます。

```
$ yq '.year' qdata/practice/article.yml
start: 2017
end: 2019
$ yq -o json '.year' qdata/practice/article.yml
{
  "start": 2017,
  "end": 2019
}
$ yq -p json -o yaml '.Fruits[0]' qdata/54/fruits.json
Name: Apple
Quantity: 3
Price: 100
```

`yq` という名前のツールは2つあります。Python 版は jq の薄い包みで、書き方が違います。`yq --version` に `mikefarah` と出るかを確かめてください。

## CSV は awk -F, で割らない

CSV の欄は `"` で囲めば `,` や改行を含められます。`"` 自体は `""` と2つ重ねて書きます。`awk -F,` や `cut -d,` はこれを知らないので、欄の中の `,` でも割ってしまいます。

```
$ cat qdata/59/data.csv
1,2,3
"あ","い"",","う"
"やや,""こし"",や〜","やや,""こし"",や〜",","
"もう,"",","いや,"",や"
$ awk -F, '{print NF}' qdata/59/data.csv
3
4
8
6
```

本当の列数は 3、3、3、2 です。`mlr` は CSV の規則どおりに読みます。`--allow-ragged-csv-input` は行ごとに列数が違うことを許す指定です。

```
$ mlr --icsv --implicit-csv-header --allow-ragged-csv-input --ojsonl cat qdata/59/data.csv
{"1": 1, "2": 2, "3": 3}
{"1": "あ", "2": "い\",", "3": "う"}
{"1": "やや,\"こし\",や〜", "2": "やや,\"こし\",や〜", "3": ","}
{"1": "もう,\",", "2": "いや,\",や"}
```

`awk -F,` が使えるのは、引用符が1つもないと確かめた CSV だけです。手元に来た CSV は、まず `head` で引用符と改行の有無を見ます。

## 文字コードと改行: iconv

Windows の業務システムや Excel から書き出した CSV は、文字コードが Shift_JIS（正確には CP932）で、改行が CRLF のことがよくあります。
`cat` すると文字化けし、`file` も UTF-8 とは言いません。`iconv` で UTF-8 にしてから読みます。

```
$ file qdata/practice/data.csv
qdata/practice/data.csv: CSV Non-ISO extended-ASCII text
$ iconv -f CP932 -t UTF-8 qdata/practice/data.csv | mlr --icsv --implicit-csv-header --ojsonl cat
{"1": "abc", "2": "あいう", "3": 123}
{"1": "\"abc\"", "2": "あ,い,う", "3": 123.123}
{"1": "", "2": "ｱ\"ｲ\"ｳ\"", "3": "\""}
```

`-f SHIFT_JIS` ではなく `-f CP932` を使います。`髙`、`﨑`、`①` のような Windows で追加された文字は、`SHIFT_JIS` 指定だと変換できずに止まります。全角の `～` は止まらずに、見た目の似た別の文字 `〜`（U+301C）に化けます。

CRLF の `\r` は行末に残る見えない文字です。awk では最後の列に `\r` が付いたままになります。`cat -A` で見ると `^M` と表示されます。

```
$ printf 'a,b\r\n1,2\r\n' | awk -F, '{print $2 "|"}' | cat -A
b^M|$
2^M|$
$ printf 'a,b\r\n1,2\r\n' | mlr --icsv --ojsonl cat
{"a": 1, "b": 2}
```

`mlr` と `duckdb` は CRLF をそのまま読めます。行単位のツールに渡すなら `tr -d '\r'` で消します。

## duckdb: CSV や JSON に SQL を書く

`duckdb` は、ファイル名を表の名前として SQL を書ける埋め込みデータベースです。列の型は中身から推測します。
配列は `unnest` で行に展開できます。

```
$ duckdb -c "SELECT f.Name, f.Quantity * f.Price AS 金額 FROM (SELECT unnest(Fruits) AS f FROM 'qdata/54/fruits.json') ORDER BY 金額 DESC"
┌───────────┬───────┐
│   Name    │ 金額  │
│  varchar  │ int64 │
├───────────┼───────┤
│ Mango     │  9000 │
│ Kiwifruit │  2000 │
│ Orange    │  1650 │
│ Banana    │   600 │
│ Apple     │   300 │
└───────────┴───────┘
```

推測された列名と型は `duckdb -c "DESCRIBE SELECT * FROM 'ファイル.csv'"` で確かめます。
結果を CSV で出すときは `COPY (SELECT ...) TO '/dev/stdout' (HEADER)` と書きます。`duckdb -csv` でも出せますが、日本語の値を `"` で囲むので、採点では不一致になります。

## エージェントと使うときの視点

- エージェントが JSON を `grep` や `sed` で切り出していたら、`jq` で書き直すよう頼みます。整形が変わっただけで壊れるからです
- CSV に `awk -F,` や `cut -d,` を使っていたら、まず `head` で引用符を確かめさせます。「引用符と改行を含む CSV として扱って」と言えば `mlr` か `duckdb` に切り替わります
- 知らないデータを渡すときは「まず形を見せて」と頼みます。`jq 'keys'`、`mlr --icsv --ojson head -n 3`、`duckdb` の `DESCRIBE` で構造を確かめてから処理させると、推測で書いた式の失敗が減ります
- データの値をファイル名やコマンドにする処理（`jq -r '...' | sh`、`> "$name.json"`）は、値に `../` や `;` が入ると危険です。値を一覧して確かめてから実行させます
- 文字化けを見たら、エージェントに推測させず `file` と `iconv -f CP932` で確かめます。書き戻す先が Excel なら、UTF-8 のままでよいか、CP932・CRLF に戻すかを決めて伝えます
- `jq -s` や `duckdb` はファイル全体を読みます。数 GB のログに使う前に、行数とサイズを確かめます

## 演習

| ID | 課題 | 主に使うもの |
|---|---|---|
| 04-01 | JSON と YAML から値を取り出す | `jq -r`、`yq`、`join`、文字列の埋め込み |
| 04-02 | 配列の要素ごとに JSON ファイルを作る | `jq -c` と `while read`、`yq -s` |
| 04-03 | 引用符を含む CSV を集計する | `mlr --csv`、`duckdb` |
| 04-04 | Shift_JIS の CSV を UTF-8 にして集計する | `iconv -f CP932`、`mlr`、`duckdb` |
| 04-05 | 横持ちの表を縦持ちにする | awk の配列、`mlr reshape` |
| 04-06 | JSON Lines の記録から、増えたファイルと消えたファイルを出す | `jq -s`、配列の差、awk との組み合わせ |
