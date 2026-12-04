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


## Consumables on the shelf each visit.
const CONSUMABLE_STOCK := 2


static func is_consumable(item: Dictionary) -> bool:
	return str(item.get("kind", "")) == "consumable"


static func price(item: Dictionary) -> int:
	if is_consumable(item):
		return int(Behaviours.CONSUMABLES[str(item["consumable"])]["price"])
	return int(PRICES.get(str(item.get("rarity", "standard")), 40))


## A line for the shop shelf.
static func describe(item: Dictionary) -> String:
	if is_consumable(item):
		var id := str(item["consumable"])
		return "%s · consumable · %s" % [Behaviours.CONSUMABLES[id]["name"], Behaviours.CONSUMABLES[id]["description"]]
	return Items.describe(item)


static func sell_price(item: Dictionary) -> int:
	return maxi(1, roundi(price(item) * SELL_SHARE))


static func stock(rng: RandomNumberGenerator, item_level: int, class_id: String = "") -> Array:
	var items: Array = []
	for rarity in STOCK_RARITIES:
		items.append(Items.generate(rng, item_level, rarity, "", class_id))
	# A Health Potion always, and one other consumable.
	var others: Array = Behaviours.CONSUMABLES.keys().filter(func(k): return k != "health_potion")
	var picks: Array = ["health_potion", others[rng.randi_range(0, others.size() - 1)]]
	for i in mini(CONSUMABLE_STOCK, picks.size()):
		var id := str(picks[i])
		items.append({"id": "%s_%d" % [id, rng.randi()], "kind": "consumable", "consumable": id,
			"name": Behaviours.CONSUMABLES[id]["name"]})
	return items
