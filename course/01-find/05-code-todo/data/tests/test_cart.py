from shop.cart import Cart


def test_add():
    cart = Cart()
    cart.add("apple", 2)
    assert len(cart.items) == 1


# TODO: total() のテストを書く
