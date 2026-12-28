awk 'FNR == 1 {file = substr(FILENAME, 6); n = split($0, head); next}
     {for (i = 2; i <= n; i++) print file, $1, head[i], $i}' data_U data_V
