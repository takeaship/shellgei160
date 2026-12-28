yq '.title, (.authors | join("、")), "\(.year.start)-\(.year.end)"' article.yml
