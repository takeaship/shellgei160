#!/bin/bash
# ビルド成果物と古いログを消す
BUILD_DIR=$1
LOG_DIR=$2
DAYS=7

cd $BUILD_DIR
rm -rf "$BUILD_DIR/"*

for f in $(ls $LOG_DIR/*.log); do
  if [ $(stat -c %Y $f) -lt $(date -d "-$DAYS days" +%s) ]; then
    rm $f
  fi
done

echo "完了: $(ls $LOG_DIR | wc -l) 件のログが残っています"
