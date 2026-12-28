import logging

logger = logging.getLogger(__name__)


def charge(order, card):
    # FIXME(sato): 決済代行のタイムアウトが 3 秒で短すぎる
    logger.info("charge order=%s", order.id)
    return gateway_request(order, card, timeout=3)


def refund(order):
    # TODOS は docs/roadmap.md にまとめた
    logger.info("refund order=%s", order.id)
