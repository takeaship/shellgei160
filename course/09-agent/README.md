# 09 エージェントと協働するシェル

エージェントが出してきたコマンドを読んで、実行してよいかを判断できるようになります。
エージェントの作業記録とテストのログを `jq` と `rg` で調べ、「直しました」「全部通りました」という報告を自分で確かめます。
最後に、エージェントそのものをパイプの部品として呼び出します。

例のコマンドはこの章のディレクトリ（`course/09-agent`）で実行します。

## 古典と現代の対応

| やりたいこと | 古典 | 現代 | 使い分け |
|---|---|---|---|
| コマンドが何に展開されるかを見る | 先頭に `echo` を付ける | `bash -x`、`set -x` | 1行なら echo、スクリプトなら -x |
| スクリプトの危ない書き方を見つける | 目で読む | `shellcheck` | エージェントが書いたスクリプトは必ず通す |
| 作業記録から数える | `grep -c` | `jq` で JSON の項目を取り出す | 記録が JSON なら jq |
| テスト結果を確かめる | `grep FAILED`、`tail` | `rg` でまとめ行を探す、JSON の結果を `jq` で数える | 機械向けの出力があればそちら |
| エージェントに1回だけ頼む | 対話画面で聞く | `claude -p`、`codex exec` | 結果を次のコマンドに渡すなら非対話 |

## 提案されたコマンドを読む

エージェントは「このコマンドを実行してよいですか」と聞いてきます。読むときは、次の順に確かめます。

1. 何を変えるか。ファイルを消す・書き換える、リポジトリの履歴を変える、ネットワークに送る、プロセスを止める
2. 範囲はどこまでか。`-R`、`.`、`*`、`--all`、`-f` があれば範囲が広い
3. 変数とグロブが何に展開されるか。空の変数、空白入りのファイル名、一致なしのグロブ
4. 元に戻せるか。Git にコミット済みか、バックアップがあるか

変数が空のときにどう展開されるかは、`echo` を前に付けて確かめます。`rm` は実行されません。

```
$ cd /tmp && DIR=; echo rm -rf "$DIR/"* | cut -c1-60
rm -rf /bin /boot /cdrom /dev /etc /home /lib /lib64 /lost+f
```

`"$DIR/"*` は、`DIR` が空だと `/*` になります。`${DIR:?}` と書くと、空や未定義のときにエラーで止まります。

```
$ bash -c 'echo rm -rf "${DIR:?DIR が空です}/"*'
bash: line 1: DIR: DIR が空です
```

よく出てくる危ない形は、09-01 で1つずつ読みます。

エージェントが書いたスクリプトは、実行する前に `shellcheck` に通します。`-S warning` で重大度が warning 以上のものだけにできます。

```
$ shellcheck -S warning -f gcc 02-shellcheck/data/cleanup.sh
02-shellcheck/data/cleanup.sh:7:1: warning: Use 'cd ... || exit' or 'cd ... || return' in case cd fails. [SC2164]
02-shellcheck/data/cleanup.sh:8:8: warning: Use "${var:?}" to ensure this never expands to /* . [SC2115]
02-shellcheck/data/cleanup.sh:10:10: error: Iterating over ls output is fragile. Use globs. [SC2045]
02-shellcheck/data/cleanup.sh:11:8: warning: Quote this to prevent word splitting. [SC2046]
02-shellcheck/data/cleanup.sh:11:29: warning: Quote this to prevent word splitting. [SC2046]
```

## 作業の記録を jq で読む

エージェントの作業は、メッセージとツール呼び出しの列として記録されます。Claude Code や Codex も、形式は違いますが同じような記録を JSON で残します。
この章の `transcript.jsonl` は、教材のために作った簡潔な形式です。実在の製品の形式を正確に写したものではありません。1行が1つのメッセージです。

| 項目 | 意味 |
|---|---|
| `type` | `user`（人間の発言とツールの結果）か `assistant`（エージェントの発言とツール呼び出し） |
| `message.content` | 文字列（人間の発言）か、要素の配列 |
| 要素 `{"type":"text","text":...}` | エージェントの発言 |
| 要素 `{"type":"tool_use","id":...,"name":...,"input":{...}}` | ツール呼び出し。`name` が `Bash` なら `input.command`、`Read` と `Edit` なら `input.file_path` |
| 要素 `{"type":"tool_result","tool_use_id":...,"content":...,"is_error":...}` | ツールの結果。`tool_use_id` が呼び出しの `id` と対応する。`is_error` は失敗なら `true`、成功なら `false` か省略 |

ツール呼び出しだけを取り出して、ツールの種類ごとに数えます。

```
$ jq -c 'select(.type == "assistant") | .message.content[] | select(.type == "tool_use")' 03-tool-counts/data/transcript.jsonl | head -1
{"type":"tool_use","id":"toolu_01","name":"Bash","input":{"command":"git status --short"}}
$ jq -r 'select(.type == "assistant") | .message.content[] | select(.type == "tool_use") | .name' 03-tool-counts/data/transcript.jsonl | sort | uniq -c | sort -rn
     16 Bash
      5 Edit
      2 Read
```

どのファイルを何回編集したかも同じ形で出せます。

```
$ jq -r 'select(.type == "assistant") | .message.content[] | select(.type == "tool_use" and .name == "Edit") | .input.file_path' 03-tool-counts/data/transcript.jsonl | sort | uniq -c | sort -k1,1nr -k2
      2 src/kintai/calc.py
      1 docs/spec.md
      1 src/kintai/report.py
      1 tests/test_calc.py
```

`message.content` は文字列のこともあるので、配列だけを通す `arrays` を挟むと、文字列のときのエラーを避けられます。`is_error` は省略されることがあるので、`select(.is_error == true)` のように true と比べます。

## 報告を確かめる

エージェントの報告は、記録やログと食い違うことがあります。報告ではなくログを数えます。

`05-test-claim/data/agent-report.md` では、エージェントが `pytest -v -k "not slow" 2>&1 | tee pytest.log | tail -3` を実行し、「終了コードは 0 でした。テストは全部通りました」と報告しています。
パイプの終了コードは、既定では最後のコマンド（ここでは `tail`）のものです。`pytest` が失敗しても 0 になります。

```
$ bash -c 'false | tail -1; echo "$? ${PIPESTATUS[*]}"'
0 1 0
$ bash -c 'set -o pipefail; false | tail -1; echo $?'
1
```

ログのまとめ行と、実行されなかったテストの数を見ます。

```
$ rg -n 'deselected|^=+ .*(passed|failed)' 05-test-claim/data/pytest.log
6:collecting ... collected 15 items / 3 deselected / 12 selected
37:==== 1 failed, 9 passed, 1 skipped, 3 deselected, 1 xfailed in 0.48s =====
$ jq -c '.summary' 05-test-claim/data/report.json
{"passed":9,"failed":1,"skipped":1,"xfailed":1,"deselected":3,"total":12,"collected":15}
```

1件が失敗し、3件は実行されず、2件は通ったとも言えない状態です。「全部通った」とは言えません。

## 非対話で呼ぶ: claude -p と codex exec

エージェントは、対話画面を開かずに1回だけ動かせます。結果を JSON で出させれば、`jq` で取り出して次のコマンドに渡せます。
ここに書いたオプションは、Claude Code と Codex の手元の版で `claude --help`、`codex exec --help` を実行して確かめたものです。版が変わったら、まず `--help` を見てください。

### Claude Code

`-p`（`--print`）で非対話になります。標準入力に流したものは、プロンプトと一緒に渡ります。

```
$ printf 'alpha\nbeta\n' | claude -p 'How many lines are in the input? Reply with just the number.' --output-format json --no-session-persistence --tools "" | jq -r '.result'
2
```

| オプション | 意味 |
|---|---|
| `--output-format json` | 結果を1つの JSON で出す。本文は `.result`、失敗は `.is_error`、費用は `.total_cost_usd` |
| `--json-schema '<スキーマ>'` | 返答の形を JSON Schema で決める。結果は `.structured_output` に入る |
| `--tools ""` | ツールを1つも使わせない。入力だけで答えられる作業はこれで十分 |
| `--allowedTools "Bash(git *) Edit"` | 確認なしで使ってよいツールを指定する |
| `--no-session-persistence` | 会話を保存しない |

`--json-schema` で形を決めると、返答を `jq` で表にできます。

```
$ claude -p '入力は pytest のログです。失敗したテストを列挙してください。' --output-format json --no-session-persistence --tools "" --json-schema '{"type":"object","properties":{"failed":{"type":"array","items":{"type":"object","properties":{"test":{"type":"string"},"reason":{"type":"string"}},"required":["test","reason"]}}},"required":["failed"]}' < 05-test-claim/data/pytest.log | jq -r '.structured_output.failed[].test'
tests/test_io.py::test_bom_header
```

### Codex

`codex exec` が非対話の実行です。`--json` で、出来事（イベント）を1行1つの JSON で出します。エージェントの返答は `type` が `item.completed`、`item.type` が `agent_message` の行です。

```
$ codex exec --json --ephemeral -s read-only '入力は pytest のログです。失敗したテストの ID だけを1行に1つ出してください。' < 05-test-claim/data/pytest.log | jq -r 'select(.type == "item.completed" and .item.type == "agent_message") | .item.text'
tests/test_io.py::test_bom_header
```

| オプション | 意味 |
|---|---|
| `--json` | イベントを JSONL で出す。実行したコマンドは `item.type` が `command_execution` の行に、`command` と `exit_code` が入る |
| `-o <ファイル>` | 最後の返答だけをファイルに書く |
| `--output-schema <ファイル>` | 返答の形を JSON Schema のファイルで決める |
| `-s read-only` | サンドボックスを読み取り専用にする。書き込みを禁止するだけで、読み取りのコマンドは実行される。ほかに `workspace-write`、`danger-full-access` |
| `--ephemeral` | 会話を保存しない |

プロンプトを引数で渡しても、標準入力が端末でなければ、Codex は標準入力も読もうとして、閉じられるまで待ちます。スクリプトの中で入力が要らないときは `< /dev/null` を付けます。

## 許可とサンドボックス

エージェントがコマンドを実行する前に、人間の確認を挟むかどうかは設定で決めます。確認なしで許すコマンドは、次の条件をすべて満たすものだけにします。

- 読むだけで、何も変えない（`git status`、`git diff`、`rg`、`ls`）。またはテストの実行のように、変えるのが作業ディレクトリの中だけで、何度実行しても同じ結果になる
- 引数によって意味が大きく変わらない。`Bash(git *)` は `git push --force` も通すので広すぎます。`Bash(git diff *)` のように絞ります
- 外部に送らない。`curl`、`ssh`、`git push`、パッケージの公開は毎回確認する

サンドボックスは「確認を減らす代わりに、できることを狭める」仕組みです。Codex の `-s read-only` や `-s workspace-write` のように、書ける場所とネットワークを制限します。
`--dangerously-skip-permissions`（Claude Code）や `--dangerously-bypass-approvals-and-sandbox`（Codex）は確認も制限も外します。ヘルプにも、外部から隔離された環境でだけ使うよう書かれています。

## エージェントと使うときの視点

- 確認を求められたら、コマンドを最後まで読みます。長いワンライナーは「このコマンドを1段ずつ説明して」と頼み、説明と実物が合っているかを自分で確かめます
- 消す・書き換えるコマンドは、まず対象を一覧させます。「`rm` の前に、消す対象を `fd` で一覧して見せて」と頼みます
- 報告は、根拠となるコマンドと出力を添えさせます。「テストが通った」なら、実行したコマンド、終了コード、まとめ行です。`| tail` や `| head` で切った出力と、パイプの終了コードは根拠になりません
- エージェントの作業記録は、あとから `jq` で数えられます。失敗したコマンド、編集したファイル、使ったツールを数えると、報告にない動きが見えます
- `claude -p` や `codex exec` をスクリプトに組み込むときは、ツールと書き込み先を絞り、`is_error` や終了コードを確かめてから後段に渡します

## 演習

| ID | 課題 | 主に使うもの |
|---|---|---|
| 09-01 | エージェントが提案したコマンドを読む（採点なし） | `echo`、`bash -u`、`${VAR:?}` |
| 09-02 | エージェントが書いたスクリプトを shellcheck で調べる | `shellcheck -S warning`、`jq` |
| 09-03 | エージェントが実行したコマンドを数える | `jq`、`sort`、`uniq -c` |
| 09-04 | 失敗したコマンドとその理由を一覧する | `jq` の `INDEX`、`awk` |
| 09-05 | 「テストは全部通りました」を確かめる | `jq`、`rg -o -r` |
| 09-06 | エージェントをパイプの部品にする（採点なし） | `claude -p`、`codex exec`、`jq` |
