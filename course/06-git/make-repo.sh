#!/usr/bin/env bash
# 06 章の演習で使う合成リポジトリ（勤怠集計ツール）を作り、git bundle にする。
# 使い方: course/06-git/make-repo.sh [出力先]   （既定: このディレクトリの repo.bundle）
# 作者と日時を固定しているので、何度作ってもコミットの内容と順番は同じになる。
set -euo pipefail

out=$(realpath -m "${1:-$(dirname "$0")/repo.bundle}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# 学習者や作者の git 設定（署名、既定ブランチ名など）に左右されないようにする
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 TZ=Asia/Tokyo

declare -A NAME=(
  [sato]="Sato Hanako" [suzuki]="Suzuki Ichiro" [tanaka]="Tanaka Ken" [bot]="ci-bot"
)
declare -A MAIL=(
  [sato]=hanako.sato@example.co.jp [suzuki]=ichiro.suzuki@example.co.jp
  [tanaka]=ken.tanaka@example.co.jp [bot]=ci-bot@example.co.jp
)

# commit <作者> <日時> <件名>: 作業ツリーの変更をすべて記録する
commit() {
  git add -A
  GIT_AUTHOR_NAME=${NAME[$1]} GIT_AUTHOR_EMAIL=${MAIL[$1]} GIT_AUTHOR_DATE="$2 +0900" \
  GIT_COMMITTER_NAME=${NAME[$1]} GIT_COMMITTER_EMAIL=${MAIL[$1]} GIT_COMMITTER_DATE="$2 +0900" \
    git commit -q -m "$3"
}

# merge <作者> <日時> <ブランチ>
merge() {
  GIT_AUTHOR_NAME=${NAME[$1]} GIT_AUTHOR_EMAIL=${MAIL[$1]} GIT_AUTHOR_DATE="$2 +0900" \
  GIT_COMMITTER_NAME=${NAME[$1]} GIT_COMMITTER_EMAIL=${MAIL[$1]} GIT_COMMITTER_DATE="$2 +0900" \
    git merge -q --no-ff -m "Merge branch '$3'" "$3"
}

cd "$work"
git init -q -b main

mkdir -p src/kintai tests scripts docs .github/workflows

# 1
cat >README.md <<'EOF'
# kintai

勤怠データ（CSV）から月次の残業時間を集計するツールです。

    python -m kintai attendance.csv
EOF
printf 'out/\n__pycache__/\n*.pyc\n' >.gitignore
printf 'pandas==2.2.1\n' >requirements.txt
printf '"""勤怠集計"""\n' >src/kintai/__init__.py
cat >src/kintai/calc.py <<'EOF'
"""勤務時間の計算"""

STANDARD_MINUTES = 8 * 60
EOF
commit sato "2026-04-01 09:30:00" "初期構成を追加"

# 2
cat >>src/kintai/calc.py <<'EOF'


def overtime(worked_minutes):
    """所定労働時間を超えた分を返す"""
    return max(0, worked_minutes - STANDARD_MINUTES)
EOF
cat >tests/test_calc.py <<'EOF'
from kintai.calc import overtime


def test_overtime():
    assert overtime(540) == 60
    assert overtime(400) == 0
EOF
commit sato "2026-04-01 14:12:00" "残業時間の計算を追加"

# 3
cat >src/kintai/io.py <<'EOF'
"""勤怠 CSV の読み込み"""
import csv


def read_attendance(path):
    with open(path, encoding="utf-8") as f:
        return list(csv.DictReader(f))
EOF
cat >tests/test_io.py <<'EOF'
from kintai.io import read_attendance


def test_read(tmp_path):
    p = tmp_path / "a.csv"
    p.write_text("社員番号,日付,出勤,退勤\n1001,2026-04-01,09:00,18:30\n", encoding="utf-8")
    assert read_attendance(p)[0]["社員番号"] == "1001"
EOF
commit suzuki "2026-04-02 10:00:00" "CSV 読み込みを追加"

# 4
cat >src/kintai/report.py <<'EOF'
"""月次レポート"""


def monthly_report(rows):
    lines = ["社員番号,残業時間"]
    for r in rows:
        lines.append(f"{r['社員番号']},{r['残業']}")
    return "\n".join(lines)
EOF
cat >"scripts/old report.py" <<'EOF'
# 旧形式のレポートを作る（移行が終わったら消す）
import sys

for line in sys.stdin:
    print(line.strip().replace(",", "\t"))
EOF
commit tanaka "2026-04-02 18:48:00" "月次レポートの出力を追加"

# 5
cat >.github/workflows/test.yml <<'EOF'
name: test
on: [push]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.12"
      # TODO: pip のキャッシュを有効にする
      - run: pip install -r requirements.txt pytest
      - run: pytest
EOF
commit bot "2026-04-03 09:12:00" "CI の設定を追加"

# 6
cat >>src/kintai/calc.py <<'EOF'


def late_night(start_hour, end_hour):
    """22時から翌5時までの時間を返す"""
    hours = 0
    for h in range(start_hour, end_hour):
        if h % 24 >= 22 or h % 24 < 5:
            hours += 1
    return hours
EOF
cat >>tests/test_calc.py <<'EOF'


def test_late_night():
    from kintai.calc import late_night
    assert late_night(20, 26) == 4
EOF
cat >docs/spec.md <<'EOF'
# 集計仕様

## 残業の区分

| 区分 | 時間帯 |
|---|---|
| 通常残業 | 所定時間を超えた分 |
| 深夜残業 | 22:00〜翌5:00 |
EOF
commit sato "2026-04-06 11:18:00" "深夜残業の区分を追加"

# 7
cat >src/kintai/io.py <<'EOF'
"""勤怠 CSV の読み込み"""
import csv


def read_attendance(path, encoding="utf-8"):
    # FIXME: BOM 付き UTF-8 だと先頭の列名がずれる
    with open(path, encoding=encoding) as f:
        return list(csv.DictReader(f))
EOF
cat >>tests/test_io.py <<'EOF'


def test_read_sjis(tmp_path):
    p = tmp_path / "s.csv"
    p.write_bytes("社員番号,日付\n1002,2026-04-01\n".encode("cp932"))
    assert read_attendance(p, encoding="cp932")[0]["社員番号"] == "1002"
EOF
commit suzuki "2026-04-06 16:00:00" "文字コードを Shift_JIS にも対応"

# 8: feature/export ブランチ
git switch -q -c feature/export
cat >scripts/export.sh <<'EOF'
#!/bin/sh
# 月次レポートを CSV で書き出す
set -eu
# TODO: 出力先が無いときに作る
python -m kintai.report "$1" > out/report.csv
EOF
commit tanaka "2026-04-07 10:30:00" "エクスポート用スクリプトを追加"

# 9: main
git switch -q main
cat >src/kintai/calc.py <<'EOF'
"""勤務時間の計算"""

STANDARD_MINUTES = 8 * 60
# TODO: 祝日カレンダーを外部ファイルにする
HOLIDAYS = {"2026-04-29", "2026-05-03", "2026-05-04", "2026-05-05", "2026-05-06"}


def overtime(worked_minutes, date=None):
    """所定労働時間を超えた分を返す。休日は全時間が対象"""
    if date in HOLIDAYS:
        return worked_minutes
    return max(0, worked_minutes - STANDARD_MINUTES)


def late_night(start_hour, end_hour):
    """22時から翌5時までの時間を返す"""
    hours = 0
    for h in range(start_hour, end_hour):
        if h % 24 >= 22 or h % 24 < 5:
            hours += 1
    return hours
EOF
commit sato "2026-04-07 13:06:00" "休日出勤の判定を修正"

# 10: feature/export
git switch -q feature/export
cat >scripts/export.sh <<'EOF'
#!/bin/sh
# 月次レポートを CSV で書き出す
set -eu
OUT_DIR=${OUT_DIR:-out}
# TODO: 出力先が無いときに作る
python -m kintai.report "$1" > "$OUT_DIR/report.csv"
EOF
cat >>README.md <<'EOF'

## エクスポート

    OUT_DIR=/tmp/kintai scripts/export.sh attendance.csv
EOF
printf 'PK\003\004\000\000\010\000sample\000\377\376' >docs/sample.xlsx
commit tanaka "2026-04-08 09:00:00" "エクスポートの出力先を設定可能に"

# 11: マージ
git switch -q main
merge sato "2026-04-08 15:30:00" feature/export
git branch -q -d feature/export

# 12
cat >src/kintai/io.py <<'EOF'
"""勤怠 CSV の読み込み"""
import csv

REQUIRED = ["社員番号", "日付", "出勤", "退勤"]


def read_attendance(path, encoding="utf-8"):
    # FIXME: BOM 付き UTF-8 だと先頭の列名がずれる
    with open(path, encoding=encoding) as f:
        reader = csv.DictReader(f)
        missing = [c for c in REQUIRED if c not in (reader.fieldnames or [])]
        if missing:
            raise ValueError(f"列がありません: {missing}")
        return list(reader)
EOF
cat >>tests/test_io.py <<'EOF'


def test_missing_column(tmp_path):
    import pytest
    p = tmp_path / "m.csv"
    p.write_text("社員番号,日付\n", encoding="utf-8")
    with pytest.raises(ValueError):
        read_attendance(p)
EOF
commit suzuki "2026-04-09 10:12:00" "読み込み時の列名チェックを追加"

# 13
cat >>docs/spec.md <<'EOF'

## 丸め

残業時間は 15 分単位で切り捨てます。

TODO: 端数処理の例を追加する
EOF
cat >>src/kintai/calc.py <<'EOF'


def round_down(minutes, unit=15):
    return minutes // unit * unit
EOF
commit sato "2026-04-10 17:42:00" "仕様書に丸め規則を追記"

# 14
printf 'pandas==2.2.3\n' >requirements.txt
commit bot "2026-04-13 09:24:00" "依存関係を更新"

# 15
cat >src/kintai/report.py <<'EOF'
"""月次レポート"""


def monthly_report(rows, sep=","):
    lines = [sep.join(["社員番号", "残業時間", "深夜残業"])]
    for r in rows:
        lines.append(sep.join([r["社員番号"], str(r["残業"]), str(r.get("深夜", 0))]))
    return "\n".join(lines)
EOF
cat >"scripts/old report.py" <<'EOF'
# 旧形式のレポートを作る（移行が終わったら消す）
import sys

from kintai.report import monthly_report

rows = [dict(zip(["社員番号", "残業"], l.strip().split(","))) for l in sys.stdin]
print(monthly_report(rows, sep="\t"))
EOF
commit tanaka "2026-04-13 14:48:00" "旧レポートを新形式に合わせる"

# 16
sed -i 's/        return list(reader)/        return [r for r in reader if any(r.values())]/' src/kintai/io.py
commit suzuki "2026-04-14 11:00:00" "空行を読み飛ばす"

# 17
cat >>tests/test_calc.py <<'EOF'


def test_round_down():
    from kintai.calc import round_down
    assert round_down(44) == 30
    assert round_down(45) == 45
EOF
sed -i 's/^def round_down(minutes, unit=15):/def round_down(minutes, unit=15):\n    """unit 分単位で切り捨てる"""/' src/kintai/calc.py
commit sato "2026-04-15 10:00:00" "丸め処理のテストを追加"

# 18
cat >src/kintai/io.py <<'EOF'
"""勤怠 CSV の読み込み"""
import csv
import logging

log = logging.getLogger(__name__)
REQUIRED = ["社員番号", "日付", "出勤", "退勤"]


def read_attendance(path, encoding="utf-8"):
    # FIXME: BOM 付き UTF-8 だと先頭の列名がずれる
    with open(path, encoding=encoding) as f:
        reader = csv.DictReader(f)
        missing = [c for c in REQUIRED if c not in (reader.fieldnames or [])]
        if missing:
            raise ValueError(f"列がありません: {missing}")
        rows = [r for r in reader if any(r.values())]
    log.info("%s: %d 行", path, len(rows))
    return rows
EOF
sed -i 's/^    return "\\n".join(lines)$/    log.debug("%d 行を出力", len(lines) - 1)\n    return "\\n".join(lines)/' src/kintai/report.py
sed -i 's/^"""月次レポート"""$/"""月次レポート"""\nimport logging\n\nlog = logging.getLogger(__name__)/' src/kintai/report.py
commit suzuki "2026-04-15 19:18:00" "ログ出力を追加"

git bundle create -q "$out" HEAD main
