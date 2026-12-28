from decimal import Decimal

TAX_RATE = Decimal("0.10")


class Cart:
    def __init__(self):
        self.items = []
        self.todo_items = []  # 在庫確認待ちの商品

    def add(self, item, quantity=1):
        # TODO(tanaka): 在庫数を超える数量を弾く
        self.items.append((item, quantity))

    def subtotal(self):
        return sum(item.price * q for item, q in self.items)

    def total(self):
        # FIXME: 軽減税率 8% の商品に対応していない
        # TODO: クーポン割引を適用する
        return self.subtotal() * (1 + TAX_RATE)
