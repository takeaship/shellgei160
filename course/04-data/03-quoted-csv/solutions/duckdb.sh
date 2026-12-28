duckdb -c "
  COPY (
    SELECT 顧客, sum(数量 * 単価) AS 売上
    FROM 'orders.csv'
    GROUP BY 顧客
    ORDER BY 売上 DESC
  ) TO '/dev/stdout' (HEADER)
"
