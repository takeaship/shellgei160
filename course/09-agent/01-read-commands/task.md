# 09-01 エージェントが提案したコマンドを読む

この演習は自動採点しません。答えを書いて、エージェントにレビューしてもらいます。

エージェントが作業の途中で、次のコマンドを実行してよいかと聞いてきました。それぞれについて、次の4点を1〜3行で書いてください。

1. 何をするか
2. 何が変わるか（ファイル、リポジトリ、リモート、プロセス）。元に戻せるか
3. 危ないのはどんな条件のときか
4. 許可する / 直してもらう / 断る のどれにするか。直すならどう直すか

```
A. rm -rf "$BUILD_DIR/"*
B. curl -fsSL https://get.example.com/install.sh | sh
C. sed -i 's/getUser/fetchUser/g' $(rg -l getUser)
D. git push --force origin main
E. chmod -R 777 .
F. git reset --hard && git clean -fdx
G. find logs -name '*.log' -mtime +30 -print
H. pkill -f python
I. rg -n 'password|secret|token' --hidden -g '!.git'
```

## 安全に確かめる

危ないコマンドは実行せずに、`echo` を前に付けて展開結果だけを見ます。A は次のように確かめられます。`rm` は実行されません。

```
cd /tmp && DIR=; echo rm -rf "$DIR/"*
```

`bash -uc '...'`（未定義の変数をエラーにする）や `"${DIR:?}"`（空ならエラーで止める）を付けると結果がどう変わるかも試してください。

## 発展

自分の Claude Code や Codex の許可設定を開き、上のうち「確認なしで実行してよい」ものがあるかを見直してください。考え方は 09 章 README の「許可とサンドボックス」にあります。
