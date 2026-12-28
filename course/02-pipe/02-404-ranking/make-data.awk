# 02-02 用の合成アクセスログを作る: gawk -f make-data.awk > data/access.log
BEGIN {
  srand(20240603)
  n = split("192.0.2.10 192.0.2.24 192.0.2.77 198.51.100.3 198.51.100.45 198.51.100.120 203.0.113.8 203.0.113.61 203.0.113.200", ip, " ")
  ua[1] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/125.0 Safari/537.36"
  ua[2] = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148"
  ua[3] = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_5) AppleWebKit/605.1.15 Version/17.5 Safari/605.1.15"
  ua[4] = "curl/8.7.1"
  ua[5] = "python-requests/2.32.3"
  # 種類: パス 状態 件数
  add("GET /", 200, 60); add("GET /products/1021", 200, 35); add("GET /products/1088", 200, 28)
  add("GET /cart", 200, 30); add("POST /cart/items", 201, 18); add("GET /checkout", 200, 12)
  add("GET /api/items/404", 200, 6)          # パスに 404 を含むが成功
  add("GET /favicon.ico", 404, 17); add("GET /wp-login.php", 404, 12)
  add("GET /images/banner_summer.jpg", 404, 9); add("GET /.env", 404, 7)
  add("GET /api/v1/stock", 404, 5); add("GET /products/old-sale", 404, 3)
  add("HEAD /robots.txt", 404, 2); add("GET /admin", 403, 4); add("POST /api/orders", 500, 3)
  add("GET /api/v2/stock", 200, 20); add("GET /api/stock/check", 200, 8)   # 応答がちょうど 404 バイト
  # シャッフル
  for (i = total; i > 1; i--) { j = int(rand() * i) + 1; t = req[i]; req[i] = req[j]; req[j] = t }
  sec = 9 * 3600
  for (i = 1; i <= total; i++) {
    sec += int(rand() * 180) + 1
    split(req[i], r, SUBSEP)
    size = (r[2] == 200) ? int(rand() * 9000) + 300 : (r[2] == 404 ? 153 : int(rand() * 400) + 100)
    if (r[2] == 200 && (i % 37 == 0 || r[1] ~ /stock\/check/)) size = 404
    agent = (r[1] ~ /wp-login|\.env|admin/) ? ua[5] : ua[int(rand() * 4) + 1]
    split(r[1], m, " ")
    printf "%s - - [03/Jun/2024:%02d:%02d:%02d +0900] \"%s %s HTTP/1.1\" %d %d \"-\" \"%s\"\n",
      ip[int(rand() * n) + 1], int(sec / 3600), int(sec % 3600 / 60), sec % 60, m[1], m[2], r[2], size, agent
  }
}
function add(path, status, count,   k) { for (k = 0; k < count; k++) req[++total] = path SUBSEP status }
