class_name Fence
extends RefCounted
## The Fence node: buys gear cheap and sells it dear, for credits earned in
## fights. Prices follow Slay the Spire's shop: a common buy costs about three
## ordinary fights of income, a rare about ten (see ticket 002/02's comments).

const STOCK_SIZE := 3
## Buying price by rarity.
const PRICES := {"standard": 40, "field": 70, "classified": 130, "top_secret": 250}
## The fence pays this share of the buying price.
const SELL_SHARE := 0.25
## One of each so there is a cheap, a middling and a dear choice.
const STOCK_RARITIES: Array[String] = ["standard", "field", "classified"]


static func price(item: Dictionary) -> int:
	return int(PRICES.get(str(item.get("rarity", "standard")), 40))


static func sell_price(item: Dictionary) -> int:
	return maxi(1, roundi(price(item) * SELL_SHARE))


static func stock(rng: RandomNumberGenerator, item_level: int) -> Array:
	var items: Array = []
	for rarity in STOCK_RARITIES:
		items.append(Items.generate(rng, item_level, rarity))
	return items
