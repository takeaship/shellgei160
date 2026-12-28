from dataclasses import dataclass
from decimal import Decimal


@dataclass
class Item:
    sku: str
    name: str
    price: Decimal


@dataclass
class Order:
    id: int
    status: str  # pending / paid / shipped / cancelled  TODO: Enum にする
