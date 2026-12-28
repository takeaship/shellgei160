jq -r '.tests[] | select(.outcome != "passed") | "\(.outcome) \(.nodeid)"' report.json | sort -k2
