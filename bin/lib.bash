# bin/check と bin/verify が共有する演習の解決と実行。
# 演習ディレクトリ: task.md, data/（作業ディレクトリ）, expected.txt, solutions/*.sh, 任意で inspect.sh

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export LC_ALL=C.UTF-8 TZ=Asia/Tokyo

# "03-02" や "course/03-awk/02-xxx" を演習ディレクトリの絶対パスに解決する
resolve_exercise() {
  local id=$1 dirs
  if [[ -f $id/task.md ]]; then (cd "$id" && pwd); return; fi
  [[ $id =~ ^([0-9]{2})-([0-9]{2})$ ]] || { echo "演習IDは 03-02 の形で指定してください: $id" >&2; return 1; }
  dirs=("$ROOT"/course/"${BASH_REMATCH[1]}"-*/"${BASH_REMATCH[2]}"-*/)
  [[ -f ${dirs[0]}task.md ]] || { echo "演習 $id が見つかりません" >&2; return 1; }
  echo "${dirs[0]%/}"
}

# 演習の data/ を一時ディレクトリへ実体コピーし、そこで bash -c "$2" と inspect.sh を実行して標準出力を返す。
# 標準入力は /dev/null にする（パスを省いた rg などが端末でない標準入力を待って止まるため）。
# HOME も一時ディレクトリにして、`rm -rf ~` のような誤りが本物のホームに届かないようにする。
# 学習者の設定ファイル（~/.gitconfig など）で出力が変わることも防ぐ。
# これは誤操作よけで、セキュリティ上のサンドボックスではない。絶対パスを書けば外に届く。
run_in_sandbox() {
  local ex=$1 cmd=$2 work rc
  work=$(mktemp -d)
  [[ -d $ex/data ]] && cp -RL "$ex/data/." "$work/"
  (
    cd "$work" || exit 1
    export HOME=$work XDG_CONFIG_HOME=$work/.config
    unset RIPGREP_CONFIG_PATH  # 学習者の rg 設定で出力が変わらないように
    bash -c "$cmd" </dev/null 2>&1 >&3 | sed 's/^/[stderr] /' >&2
    if [[ -f $ex/inspect.sh ]]; then
      bash "$ex/inspect.sh" </dev/null 2>&1 >&3 | sed 's/^/[inspect stderr] /' >&2
    fi
  ) 3>&1
  rc=$?
  rm -rf "$work"
  return $rc
}
