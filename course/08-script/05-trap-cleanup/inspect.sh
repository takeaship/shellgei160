bash report.sh 売上.csv; echo "終了ステータス: $?"
bash report.sh 存在しない.csv; echo "終了ステータス: $?"
echo "残った一時ファイル: $(find . -name 'work.*' | wc -l)"
