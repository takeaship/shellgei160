find . -type f | sort
for f in *.json; do
  [[ $f == fruits.json ]] && continue
  echo "== $f"
  jq -cS . "$f"
done
