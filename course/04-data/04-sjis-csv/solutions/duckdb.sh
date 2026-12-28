iconv -f CP932 -t UTF-8 expenses.csv |
  duckdb -c "
    COPY (
      SELECT 部署, sum(金額) AS 金額
      FROM read_csv('/dev/stdin')
      GROUP BY 部署
      ORDER BY 金額 DESC
    ) TO '/dev/stdout' (HEADER)
  "
