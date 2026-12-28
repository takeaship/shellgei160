sed -i '/^tmp=/a trap '"'"'rm -f "$tmp"'"'"' EXIT' report.sh
