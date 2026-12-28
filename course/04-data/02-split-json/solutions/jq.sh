jq -c '.Fruits[]' fruits.json | while read -r item; do
  jq . <<<"$item" > "$(jq -r .Name <<<"$item").json"
done
