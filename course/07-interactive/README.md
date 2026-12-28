# 07 対話的に探す: fzf と TUI

候補を絞り込みながら選ぶ操作を、手に馴染ませます。
過去のコマンドやファイル名を「正確に覚えていなくても、数文字打てば見つかる」状態にするのが目標です。

この章の演習は自動採点しません。手で操作して、エージェントにレビューを頼みます。
例のコマンドはリポジトリのルートで実行します。

## 古典と現代の対応

| やりたいこと | 古典 | 現代 | 使い分け |
|---|---|---|---|
| 過去のコマンドを探す | `history \| grep ssh`、bash 標準の Ctrl-R（打った文字列を含むものを1件ずつ） | fzf の Ctrl-R | 毎日使うなら fzf |
| ファイルを選んでコマンドに渡す | `find` の結果をコピーして貼る | fzf の Ctrl-T、`fzf --preview` | 手で選ぶなら fzf |
| ディレクトリ構造を見る | `find . -maxdepth 2`、`tree` | `eza --tree --level 2` | どちらでもよい |
| ファイルの一部を見る | `sed -n '10,20p'`、`less` | `bat -r 10:20` | 色と行番号が要るなら bat |
| コマンドの使い方を思い出す | `man`、`--help` | `tldr` | 例が欲しいなら tldr、仕様は man |

## fzf: 一覧から絞り込んで選ぶ

`fzf` は、標準入力の行を一覧にし、打った文字で絞り込み、選んだ行を標準出力に出します。
文字は飛び飛びでも一致します（あいまい検索）。`kkb` で `kakeibo.txt` が残ります。

```
fd -t f . qdata | fzf
```

| 操作 | キー |
|---|---|
| 候補を上下に動く | Ctrl-P / Ctrl-N、または矢印 |
| 確定 | Enter |
| やめる | Esc、Ctrl-C |
| 複数選ぶ（`-m` を付けたとき） | Tab / Shift-Tab |

検索語の書き方です。空白で区切ると AND になります。

| 書き方 | 意味 |
|---|---|
| `kkb` | あいまい一致 |
| `'kakeibo` | その文字列をそのまま含む |
| `^qdata/7` / `.txt$` | 先頭 / 末尾に一致 |
| `!test` | 含まないもの |
| `md$ \| txt$` | どちらか |

### シェルに組み込む: Ctrl-R、Ctrl-T、Alt-C

シェルの設定ファイルに1行足すと、キー操作で fzf を呼べます。

```
eval "$(fzf --bash)"      # ~/.bashrc
source <(fzf --zsh)       # ~/.zshrc
```

| キー | すること |
|---|---|
| Ctrl-R | 履歴から選んで、コマンドラインに入れる |
| Ctrl-T | ファイルを選んで、カーソルの位置にパスを入れる |
| Alt-C | ディレクトリを選んで `cd` する |

Ctrl-T と Alt-C の候補は `FZF_CTRL_T_COMMAND`、`FZF_ALT_C_COMMAND` で変えられます。`fd` を使うと `.gitignore` が効いて候補が減ります。

```
export FZF_CTRL_T_COMMAND='fd --type f --hidden --exclude .git'
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
```

### プレビューを付ける

`--preview` に書いたコマンドを、選んでいる行ごとに実行して横に表示します。`{}` が選んでいる行に置き換わります。

```
fd -t f . qdata | fzf --preview 'bat --color=always --style=numbers {}'
```

`bat` は出力先が端末でないと色を付けないので、プレビューでは `--color=always` が必要です。

### パイプの途中で選ぶ

fzf はフィルタなので、パイプの途中に置けます。前段が候補を作り、後段が選んだ行を使います。

```
git log --oneline | fzf | cut -d' ' -f1 | xargs git show --stat
git log --oneline | fzf --accept-nth 1 | xargs git show --stat   # 1列目だけを出す
fd -e md | fzf -m --print0 | xargs -0 wc -l                     # 複数選んで渡す
```

Esc でやめると何も出力しません。`xargs` は入力が空でもコマンドを1回実行するので、`xargs -r`（GNU）を付けておくと空のときに何もしません。

### 対話しない fzf: --filter

`--filter`（`-f`）は画面を出さず、一致した行を良い順に出して終わります。スクリプトやエージェントの中であいまい検索を使えます。

```
$ fd -t f . qdata | fzf --filter 'kakeibo'
qdata/7/kakeibo.txt
$ tmp=$(mktemp -d) && git clone -q course/06-git/repo.bundle "$tmp/kintai"
$ git -C "$tmp/kintai" log --oneline | fzf --filter '丸め' --accept-nth 1
5dac0ec
a7e3130
```

2つ目の例は、06章の合成リポジトリを一時ディレクトリに複製し、件名に「丸め」を含むコミットのハッシュだけを出します。

## eza と bat: 構造と中身を見る

`eza --tree` はディレクトリを木の形で出します。`--level` で深さを、`--git-ignore` で `.gitignore` の対象を除きます。`-D` はディレクトリだけです。

```
$ eza --tree --level 1 course/06-git
course/06-git
├── 01-authors
├── 02-todo
├── 03-hot-files
├── 04-commit-gaps
├── 05-stage-py
├── 06-lines-by-author
├── make-repo.sh
├── README.md
└── repo.bundle
```

`bat` は色付きの `cat` です。`-r` で行の範囲を、`-H` で強調する行を指定します。

```
bat -r 30:45 -H 38 course/06-git/make-repo.sh
```

出力先が端末でないとき、`bat` は装飾を外して `cat` と同じ出力になります。パイプの途中に置いても害はありません。行番号を残したいときは `--decorations=always` を付けます。

```
$ bat --decorations=always --color=never -n -r 1:3 qdata/7/kakeibo.txt
   1 20190901 ゼロカップ大関 10000
   2 20190902 *キャベツ二郎 130
   3 20191105 外食 13000
```

## tldr: 例から思い出す

`tldr tar` のように打つと、よく使う例が数行で出ます。`man` が仕様書なら、`tldr` は早見表です。
この教材の Nix 環境には入っていません。使うなら `tealdeer`（`tldr` コマンドを提供する）などを別に入れます。例は正確さより短さを優先しているので、オプションの意味は `man` で確かめます。

## エージェントと使うときの視点

- エージェントは fzf のような対話的な画面を操作できません。対話が必要なコマンドを渡すと止まります。エージェントに頼む作業は、`fzf --filter`、`rg`、`fd` のような非対話の形にします
- 逆に、エージェントが出した候補（ファイル一覧、コミット一覧、コマンド案）から自分が選ぶ場面では fzf が役立ちます。候補をファイルに書かせて `fzf < candidates.txt` で選びます
- Ctrl-R で過去のコマンドを呼び出したら、Enter の前に読み直します。別のディレクトリや別の環境で打ったコマンドがそのまま実行されます
- エージェントが `less`、`vim`、`git log`（ページャ付き）のように画面を占有するコマンドを使おうとしたら止めます。`git --no-pager`、`bat -pp`、`| head` のような形にしてもらいます
- 「`fd` と `fzf --preview` で、`.md` ファイルを選んで開く関数を書いて」のように、自分が使う道具の設定作りを頼むのは向いています。出てきたら1行ずつ意味を聞いてから設定ファイルに入れます

## 演習

| ID | 課題 | 主に使うもの |
|---|---|---|
| 07-01 | Ctrl-R と Ctrl-T を使えるようにする | `fzf --bash` / `fzf --zsh`、`fd` |
| 07-02 | プレビューしながらファイルを選ぶ | `fzf --preview`、`bat`、`eza --tree` |
| 07-03 | パイプの途中で選び、非対話に直す | `fzf -m`、`--accept-nth`、`--filter` |
