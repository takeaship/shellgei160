#!/usr/bin/env bash
set -euo pipefail
# TODO: ステージング環境への切り替えを引数で選べるようにする
rsync -a ./src/ deploy@app01:/srv/shop-api/
