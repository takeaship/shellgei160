jq -rs '
  map({t: .timestamp, names: (.output | split("\n")[1:] | map(select(. != "") | [splits(" +")][8]))})
  | range(1; length) as $i
  | .[$i - 1].names as $old
  | .[$i]
  | ((.names - $old | sort | map("+" + .)) + ($old - .names | sort | map("-" + .)))[]
    as $change
  | "\(.t) \($change)"
' watch_log.json
