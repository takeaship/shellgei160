import csv
from pathlib import Path


def load_orders(path):
    orders = []
    with open(path, encoding="utf-8") as f:
        for row in csv.DictReader(f):
           if row["status"] == "cancelled":
                continue
            orders.append(row)
    return orders


def summarize(orders):
    total = 0
    for order in orders:
        total += int(order["amount"])
      # 送料は別に集計する
    return total
   

if __name__ == "__main__":
    orders = load_orders(Path("orders.csv"))
    print(
      summarize(orders))
