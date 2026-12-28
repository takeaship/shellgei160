awk '$1 ~ /^tests\/.*::/ && $2 != "PASSED" { o = tolower($2); if (o == "xfail") o = "xfailed"; if (o == "xpass") o = "xpassed"; print o, $1 }' pytest.log | sort -k2
