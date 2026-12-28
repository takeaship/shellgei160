jq -r '.title, (.authors | join("、")), "\(.year.start)-\(.year.end)"' article.json
