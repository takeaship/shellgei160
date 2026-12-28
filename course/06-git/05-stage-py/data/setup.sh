#!/usr/bin/env bash
# 作業途中のリポジトリを用意する: repo.bundle を repo/ に展開し、いくつかのファイルを書き換える
git clone -q repo.bundle repo
cd repo || exit 1
printf '\n\ndef total(values):\n    return sum(values)\n' >> src/kintai/calc.py
sed -i 's/encoding="utf-8"):/encoding="utf-8-sig"):/' src/kintai/io.py
sed -i '1s/.*/# 旧形式のレポートを作る（2026年5月に削除予定）/' "scripts/old report.py"
printf '\n## 開発\n\n    pytest\n' >> README.md
sed -i 's/^set -eu$/set -eux/' scripts/export.sh
printf '"""祝日カレンダー"""\n' > src/kintai/holiday.py
