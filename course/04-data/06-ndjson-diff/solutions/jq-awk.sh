jq -r '[.timestamp, (.output | split("\n")[1:] | map(select(. != "") | [splits(" +")][8]) | join("/"))] | @tsv' watch_log.json |
  awk -F'\t' '{
    delete cur
    n = split($2, names, "/")
    for (i = 1; i <= n; i++) cur[names[i]] = 1
    if (NR > 1) {
      for (k in cur) if (!(k in prev)) print $1, "+" k
      for (k in prev) if (!(k in cur)) print $1, "-" k
    }
    delete prev
    for (k in cur) prev[k] = 1
  }' |
  sort
