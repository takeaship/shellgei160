# AI エージェントと学ぶ、現代のシェル作業

AI エージェントをチューターにして、シェルでの検索・集計・データ変換・ファイル操作を身につける教材です。
書籍『[シェル・ワンライナー160本ノック](https://gihyo.jp/book/2021/978-4-297-12267-6)』のデータと解答をもとに、課題を新しく書き起こしました。

## この教材の考え方

- **古典と現代の両方を使う。** `grep`・`find`・`sed`・`awk` はどのサーバーにもあり、AI エージェントも多用します。読めないと、エージェントの作業を確かめられません。手元の作業では `rg`・`fd`・`jq`・`mlr` などを使うと速く正確になります。演習の多くに両方の模範解答があります
- **エージェントは答えを教えず、伴走する。** エージェントは課題を出し、あなたのコマンドを採点し、つまずいたら段階的にヒントを出します。振る舞いは [AGENTS.md](AGENTS.md) に書いてあり、Claude Code と Codex のどちらでも同じように動きます
- **採点は機械で行う。** 各演習には期待出力があり、`bin/check` があなたのコマンドを演習データのコピーで実行して比べます。エージェントの判定もこのスクリプトを通します
- **エージェントのコマンドを読む力をつける。** 最終章では、エージェントが提案するコマンドの危険を見抜き、作業ログを `jq` で調べ、エージェントの報告をシェルで裏取りします

## 始め方

```
git clone https://github.com/takeaship/shellgei160.git
cd shellgei160
nix develop        # ツールを揃える。Nix がなければ docs/setup.md
bin/doctor         # 足りないツールがないか確かめる
claude             # または codex。起動したら「始めたい」と伝える
```

詳しくは [00 始め方](course/00-start/README.md) を読んでください。エージェントなしで進めることもできます。各章の README を読み、演習の `task.md` を解いて採点します。

```
bin/try 01-01                  # 演習データの使い捨てコピーを作ってパスを表示する。そこで試す
bin/check 01-01 '<コマンド>'    # リポジトリのルートで採点する
```

## 章の一覧

| 章 | 内容 | 主なツール |
|---|---|---|
| [00 始め方](course/00-start/README.md) | エージェントとの進め方、ヘルプの読み方 | `bin/doctor`、`bin/check` |
| [01 見る・探す](course/01-find/README.md) | ファイルの中身を見る、ファイルや文字列を探す | `bat` `eza` `fd` `rg` / `cat` `ls` `find` `grep` |
| [02 行を加工する](course/02-pipe/README.md) | パイプで並べ替え・数え上げ・置換をつなぐ | `sort` `uniq` `cut` `tr` `sed` `sd` `comm` |
| [03 集計と突き合わせ](course/03-awk/README.md) | 列ごとの集計、ファイル同士の結合 | `awk` `join` `mlr` |
| [04 構造化データ](course/04-data/README.md) | JSON・YAML・CSV と文字コード | `jq` `yq` `mlr` `iconv` `duckdb` |
| [05 ファイルの一括操作](course/05-files/README.md) | 安全に一括で消す・動かす・名前を変える | `fd -x` `xargs` `find -exec` |
| [06 Git と開発作業](course/06-git/README.md) | 履歴やコードベースを調べる | `git log` `git grep` `rg` `delta` |
| [07 対話的に探す](course/07-interactive/README.md) | 候補を絞り込みながら選ぶ | `fzf` `bat` `eza --tree` |
| [08 壊れにくいスクリプト](course/08-script/README.md) | クォート、エラー処理、静的解析、計測 | `shellcheck` `set -euo pipefail` `trap` `hyperfine` |
| [09 エージェントと協働する](course/09-agent/README.md) | エージェントのコマンドを読む、ログを調べる、報告を確かめる | `jq` `rg` `claude -p` `codex exec` |

## リポジトリの構成

| パス | 内容 |
|---|---|
| `course/` | 章の本文と演習 |
| `bin/check` | 演習の採点。不一致のときは最初に違う行だけを示す（`--diff` で全差分） |
| `bin/try` | 演習データの使い捨てコピーを作る |
| `bin/verify` | 全演習の模範解答が期待出力と一致するかの検査（CI でも実行） |
| `bin/doctor` | ツールの確認 |
| `AGENTS.md` | チューターとしてのエージェントの振る舞い（`CLAUDE.md` から読み込む） |
| `CONTRIBUTING.md` | 演習の追加・修正の手順 |
| `qdata/`、`answer/` | 書籍の問題データと解答（元のまま） |
| `docs/book.md` | 書籍のサポート情報（正誤表など、元の README） |

## ライセンス

MIT。書籍の問題データと解答は [shellgei/shellgei160](https://github.com/shellgei/shellgei160) に由来します。書籍の問題文はこのリポジトリに含みません。
