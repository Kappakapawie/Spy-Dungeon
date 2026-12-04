class_name Bosses
extends RefCounted
## Boss fights and their loot tables. Each boss teaches one idea and rewards
## some answers over others (decision 0009; docs/RESEARCH.md section 5).
## Numbers are tuned at the demo team's level (FirstPlayable.TEAM_LEVEL) and
## scale with the team like trash does.

const IDS: Array[String] = ["dancer", "gentleman_traitor", "ace_of_spies", "phantom_network", "syndicate_head"]
## The Syndicate's head, at the end of operation 3: beating him wins the run.
const FINAL := "syndicate_head"
const DROPS_PER_KILL := 2
## Boss health multipliers, so boss fights last 45-90 seconds of watching at
## the default speed (spec 002). Measured before: Dancer 14 s, Traitor 23 s,
## Ace 15 s, Phantom 16 s. Health scales fight time about linearly on a single
## target; the Traitor's Old Boys add time of their own, and the Phantom must
## die before its two-minute enrage (about 100 s of fight time).
## Since ticket 002/02 Heat rises every operation (+15% health each), so the
## Embassy boss meets Heat 1 and the Mountain bosses Heat 2: their numbers are
## the old ones divided by 1.15 and 1.3, giving the same lengths in a run.
## Ticket 002/05 moved the Phantom Network to the Embassy (Heat 1), so its
## 1.77 became 1.77 x 1.3 / 1.15 = 2.0. The Syndicate's head meets Heat 2.
## Ticket 003/08 (Heat damage 80% a level) made the Traitor's Poisoned Toast
## drag his fight to 98 s as agents went down, so 2.35 became 2.05 (55 s).
const BOSS_HEALTH := {"dancer": 3.2, "gentleman_traitor": 2.05, "ace_of_spies": 2.7, "phantom_network": 2.0,
	"syndicate_head": 2.3}
## Boss damage multiplier. A fight four times longer has to be sustainable:
## steady boss damage must stay under what the healer can keep up with, so the
## mechanics (Charm, Toast, burning ground, decoys, enrage) are what kill.
## A static var so probes can sweep it.
static var boss_damage := 0.8


static func names() -> Dictionary:
	return {"dancer": "The Dancer", "gentleman_traitor": "The Gentleman Traitor",
		"ace_of_spies": "Ace of Spies", "phantom_network": "The Phantom Network",
		"syndicate_head": "The Admiral"}


## A full boss fight with the demo team. The boss's adds come first in the
## list, so the team kills them first.
static func fight(boss_id: String, level: int = FirstPlayable.TEAM_LEVEL, player: AgentProgress = null) -> Dictionary:
	var units := FirstPlayable.team(level, player)
	var enemies := enemies_of(boss_id, level)
	units.append_array(enemies)
	var threat := {}
	var targets := {}
	for e in enemies:
		threat[e["id"]] = {"bulwark": 300.0}
		targets[e["id"]] = "bulwark"
	return {"units": units, "threat": threat, "targets": targets}


static func enemies_of(boss_id: String, level: int = FirstPlayable.TEAM_LEVEL) -> Array:
	var scale := (1.0 + AgentBuilder.LEVEL_GROWTH * (level - 1)) / (1.0 + AgentBuilder.LEVEL_GROWTH * (FirstPlayable.TEAM_LEVEL - 1))
	var enemies: Array = []
	match boss_id:
		"dancer":
			enemies = [_dancer()]
		"gentleman_traitor":
			enemies = _old_boys()
			enemies.append(_gentleman_traitor())
		"ace_of_spies":
			enemies = [_ace_of_spies()]
		"phantom_network":
			enemies = [_phantom_network()]
		"syndicate_head":
			enemies = [_syndicate_head()]
	for e in enemies:
		e["max_health"] = float(e["max_health"]) * scale
		if bool(e.get("boss", false)):
			e["max_health"] = float(e["max_health"]) * float(BOSS_HEALTH.get(boss_id, 1.0))
			_scale_damage(e["abilities"], boss_damage)
			for phase in e.get("phases", []):
				_scale_damage(phase["abilities"], boss_damage)
		_scale_abilities(e["abilities"], scale)
		for phase in e.get("phases", []):
			_scale_abilities(phase["abilities"], scale)
	return enemies


## Damage only: direct hits, damage over time and burning ground.
static func _scale_damage(abilities: Array, factor: float) -> void:
	for ability in abilities:
		if ability.get("effect", "damage") == "damage":
			ability["amount"] = float(ability["amount"]) * factor
		if ability.has("apply") and ability["apply"].get("kind", "") == "dot":
			ability["apply"]["amount"] = float(ability["apply"]["amount"]) * factor
		if ability.has("zone"):
			ability["zone"]["dps"] = float(ability["zone"]["dps"]) * factor


static func _scale_abilities(abilities: Array, scale: float) -> void:
	for ability in abilities:
		if ability.get("effect", "damage") == "damage":
			ability["amount"] = float(ability["amount"]) * scale
		if ability.has("zone"):
			ability["zone"]["dps"] = float(ability["zone"]["dps"]) * scale
		for summon in ability.get("summons", []):
			summon["max_health"] = float(summon["max_health"]) * scale
			_scale_abilities(summon.get("abilities", []), scale)


## Inspired by Mata Hari. Charms the team's strongest damage dealer for 8
## seconds; a purge ends it. Fan Dance punishes melee standing close.
static func _dancer() -> Dictionary:
	return {"id": "dancer", "name": "The Dancer", "team": "enemies", "boss": true,
		"max_health": 9000.0, "armor": 200.0, "x": 0.0, "y": 0.0,
		"abilities": [
			{"id": "charm", "name": "Charm", "effect": "none", "pick": "strongest",
				"cooldown": 20.0, "reach": 30.0,
				"apply": {"id": "charm", "name": "Charmed", "kind": "charm", "duration": 8.0, "dispellable": true}},
			{"id": "fan_dance", "name": "Fan Dance", "target": "self", "amount": 150.0, "radius": 8.0,
				"cooldown": 12.0, "physical": false},
			{"id": "dancers_kiss", "name": "Dancer's Kiss", "amount": 300.0},
		]}


## Inspired by Kim Philby. Poisoned Toast stacks on his target, cutting
## healing received by 25% a stack (up to 75%); it can't be purged.
static func _gentleman_traitor() -> Dictionary:
	return {"id": "gentleman_traitor", "name": "The Gentleman Traitor", "team": "enemies", "boss": true,
		"max_health": 7000.0, "armor": 250.0, "x": 2.0, "y": 0.0,
		"abilities": [
			{"id": "poisoned_toast", "name": "Poisoned Toast", "effect": "none", "cooldown": 6.0, "reach": 10.0,
				"apply": {"id": "poisoned_toast", "name": "Poisoned Toast", "kind": "healing_taken",
					"amount": 0.75, "max_stacks": 3, "duration": 20.0, "dispellable": false}},
			{"id": "cane_strike", "name": "Cane Strike", "amount": 250.0},
		]}


## The Cambridge circle: each Old Boy alive makes every enemy near him deal
## 15% more damage. Crowd control and area damage take them apart.
static func _old_boys() -> Array:
	var boys: Array = []
	var names := ["Old Boy Burgess", "Old Boy Maclean", "Old Boy Blunt", "Old Boy Cairncross"]
	for i in names.size():
		boys.append({"id": "old_boy_%d" % (i + 1), "name": names[i], "team": "enemies",
			"max_health": 1800.0, "armor": 100.0, "x": 5.0, "y": -6.0 + i * 4.0,
			"abilities": [
				{"id": "old_boys_network", "name": "Old Boys' Network", "effect": "none", "target": "self",
					"radius": 20.0, "apply_to_self": false, "cooldown": 5.0, "gcd": false,
					"apply": {"id": "old_boys_{source}", "name": "Old Boys' Network", "kind": "damage_done",
						"amount": 1.15, "duration": 6.0}},
				{"id": "jab", "name": "Jab", "amount": 90.0},
			]})
	return boys


## Inspired by Sidney Reilly, master of disguise. Changes identity at 66% and
## 33% health, each disguise leaving more burning ground under his target.
## Ranged agents stay out of it; melee keep having to move.
static func _ace_of_spies() -> Dictionary:
	var fire := {"id": "incendiary", "name": "Incendiary Ground", "radius": 4.0, "dps": 120.0, "duration": 10.0}
	return {"id": "ace_of_spies", "name": "Ace of Spies (the Count)", "team": "enemies", "boss": true,
		"max_health": 9000.0, "armor": 250.0, "x": 0.0, "y": 0.0,
		"abilities": [
			{"id": "incendiary", "name": "Incendiary Charge", "effect": "none", "cooldown": 12.0, "reach": 30.0, "zone": fire},
			{"id": "rapier", "name": "Rapier", "amount": 260.0},
		],
		"phases": [
			{"below": 0.66, "name": "Ace of Spies (the Diplomat)", "abilities": [
				{"id": "incendiary", "name": "Incendiary Charge", "effect": "none", "cooldown": 8.0, "reach": 30.0, "zone": fire},
				{"id": "pistol_whip", "name": "Pistol Whip", "amount": 280.0},
			]},
			{"below": 0.33, "name": "Ace of Spies (the Sailor)", "abilities": [
				{"id": "incendiary", "name": "Incendiary Charge", "effect": "none", "cooldown": 6.0, "reach": 30.0,
					"zone": {"id": "incendiary", "name": "Incendiary Ground", "radius": 5.0, "dps": 120.0, "duration": 10.0}},
				{"id": "dock_brawl", "name": "Dock Brawl", "target": "self", "amount": 200.0, "radius": 8.0, "cooldown": 10.0},
				{"id": "haymaker", "name": "Haymaker", "amount": 280.0},
			]},
		]}


## Inspired by Juan Pujol Garcia ("Garbo") and his 27 invented agents. Summons
## two harmless decoys and one real agent every 15 seconds, and enrages after
## two minutes, so the team must switch targets and kill fast.
static func _phantom_network() -> Dictionary:
	var decoy := {"id": "decoy", "name": "Invented Agent", "max_health": 500.0, "abilities": []}
	var real := {"id": "real_agent", "name": "Real Agent", "max_health": 900.0,
		"abilities": [{"id": "pistol", "name": "Pistol Shot", "amount": 120.0, "reach": 25.0}]}
	return {"id": "phantom_network", "name": "The Phantom Network", "team": "enemies", "boss": true,
		"max_health": 8000.0, "armor": 200.0, "x": 0.0, "y": 0.0, "enrage_after": 120.0,
		"abilities": [
			{"id": "summon_network", "name": "Activate the Network", "effect": "summon", "cooldown": 15.0,
				"gcd": false, "summons": [decoy, decoy.duplicate(true), real]},
			{"id": "silenced_pistol", "name": "Silenced Pistol", "amount": 200.0, "reach": 20.0},
		]}


## The Syndicate's head, inspired by Wilhelm Canaris, the admiral who ran
## German military intelligence while working against his own side. Three
## phases: a Kill Order cast on the strongest damage dealer that an
## interrupt stops; then his guard (adds to switch to); then the Double Game,
## a damage buff a purge can strip. Enrages after three minutes.
static func _syndicate_head() -> Dictionary:
	var kill_order := {"id": "kill_order", "name": "Kill Order", "amount": 1100.0, "cast": 3.0, "cooldown": 16.0,
		"reach": 40.0, "pick": "strongest", "physical": false}
	var guard := {"id": "board_guard", "name": "Admiral's Guard", "max_health": 1400.0, "armor": 200.0,
		"abilities": [{"id": "baton", "name": "Baton", "amount": 110.0}]}
	var gavel := {"id": "gavel", "name": "Gavel", "amount": 250.0}
	return {"id": "syndicate_head", "name": "The Admiral", "team": "enemies", "boss": true,
		"max_health": 9000.0, "armor": 250.0, "x": 0.0, "y": 0.0, "enrage_after": 180.0,
		"abilities": [kill_order.duplicate(true), gavel.duplicate(true)],
		"phases": [
			{"below": 0.66, "name": "The Admiral (his guard)", "abilities": [
				{"id": "call_guard", "name": "Call the Guard", "effect": "summon", "cooldown": 20.0, "gcd": false,
					"summons": [guard, guard.duplicate(true)]},
				kill_order.duplicate(true), gavel.duplicate(true)]},
			{"below": 0.33, "name": "The Admiral (the Double Game)", "abilities": [
				{"id": "double_game", "name": "Double Game", "effect": "none", "target": "self", "cooldown": 15.0, "gcd": false,
					"apply": {"id": "double_game", "name": "Double Game", "kind": "damage_done", "amount": 1.3,
						"duration": 10.0, "dispellable": true}},
				kill_order.merged({"cooldown": 12.0}, true), gavel.duplicate(true)]},
		]}


# --- Loot --------------------------------------------------------------------

## Each boss has six unique items; two drop per kill. "stats" are shares of
## the item's stat budget; "mods" work like talent mods (see AgentBuilder).
static func loot_table(boss_id: String) -> Array:
	match boss_id:
		"dancer":
			return [
				{"name": "Mata's Silk Veil", "slot": "head", "stats": {"stamina": 0.4, "intellect": 0.6},
					"mods": [{"stat": "mana_regen", "mul": 1.1}], "bonus": "+10% mana regeneration"},
				{"name": "Fan of the Seventh Veil", "slot": "off_hand", "stats": {"intellect": 0.5, "wits": 0.5},
					"mods": [{"ability": "mend", "field": "amount", "mul": 1.1}], "bonus": "Mend heals 10% more"},
				{"name": "Garter Derringer", "slot": "weapon", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"stat": "crit", "add": 0.02}], "bonus": "+2% critical chance"},
				{"name": "Ankle-Bell Slippers", "slot": "feet", "stats": {"stamina": 0.5, "might": 0.5},
					"mods": [{"ability": "kick", "field": "cooldown", "add": -2.0}], "bonus": "Kick's cooldown is 2 seconds shorter"},
				{"name": "Choker of Whispers", "slot": "gadget", "stats": {"precision": 0.6, "might": 0.4},
					"mods": [{"stat": "threat_multiplier", "mul": 0.9}], "bonus": "Cause 10% less threat"},
				{"name": "Velvet Bodyguard Jacket", "slot": "chest", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"ability": "taunt", "field": "cooldown", "add": -1.0}], "bonus": "Taunt's cooldown is 1 second shorter"},
			]
		"gentleman_traitor":
			return [
				{"name": "Cambridge Scarf", "slot": "head", "stats": {"stamina": 0.5, "intellect": 0.5},
					"mods": [{"stat": "max_health", "mul": 1.03}], "bonus": "+3% maximum health"},
				{"name": "Moscow Rules Pocketbook", "slot": "off_hand", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"ability": "shield_wall", "field": "cooldown", "add": -10.0}], "bonus": "Shield Wall's cooldown is 10 seconds shorter"},
				{"name": "Sword Cane of the Third Man", "slot": "weapon", "stats": {"might": 0.6, "precision": 0.4},
					"mods": [{"stat": "power", "add": 10.0}], "bonus": "+10 power"},
				{"name": "Old Boy's Tie Pin", "slot": "gadget", "stats": {"wits": 0.5, "intellect": 0.5},
					"mods": [{"ability": "field_shield", "field": "apply.amount", "mul": 1.15}], "bonus": "Field Shield absorbs 15% more"},
				{"name": "Bespoke Savile Row Suit", "slot": "chest", "stats": {"armor": 0.4, "stamina": 0.6},
					"mods": [{"stat": "armor", "mul": 1.05}], "bonus": "+5% armor"},
				{"name": "Double Agent's Gloves", "slot": "hands", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"ability": "take_down", "field": "per_point", "mul": 1.08}], "bonus": "Take Down deals 8% more per setup"},
			]
		"ace_of_spies":
			return [
				{"name": "Reilly's Many Passports", "slot": "gadget", "stats": {"precision": 0.5, "might": 0.5},
					"mods": [{"stat": "max_health", "mul": 1.03}], "bonus": "+3% maximum health"},
				{"name": "Fireproof Greatcoat", "slot": "chest", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"stat": "armor", "mul": 1.05}], "bonus": "+5% armor"},
				{"name": "Count's Rapier", "slot": "weapon", "stats": {"might": 0.6, "precision": 0.4},
					"mods": [{"stat": "crit", "add": 0.02}], "bonus": "+2% critical chance"},
				{"name": "Sailor's Deck Shoes", "slot": "feet", "stats": {"stamina": 0.5, "wits": 0.5},
					"mods": [{"stat": "mana_regen", "mul": 1.08}], "bonus": "+8% mana regeneration"},
				{"name": "Diplomat's Pouch", "slot": "off_hand", "stats": {"intellect": 0.6, "stamina": 0.4},
					"mods": [{"ability": "flash_patch", "field": "cost", "mul": 0.9}], "bonus": "Flash Patch costs 10% less"},
				{"name": "Smoke-Stained Gloves", "slot": "hands", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"ability": "backstab", "field": "amount", "mul": 1.1}], "bonus": "Backstab deals 10% more damage"},
			]
		"phantom_network":
			return [
				{"name": "Garbo's Ledger of 27 Names", "slot": "gadget", "stats": {"intellect": 0.5, "wits": 0.5},
					"mods": [{"stat": "power", "add": 12.0}], "bonus": "+12 power"},
				{"name": "Handler's Fedora", "slot": "head", "stats": {"stamina": 0.5, "armor": 0.5},
					"mods": [{"stat": "threat_multiplier", "mul": 1.1}], "bonus": "Cause 10% more threat"},
				{"name": "Silenced Pistol of Lisbon", "slot": "weapon", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"stat": "crit", "add": 0.03}], "bonus": "+3% critical chance"},
				{"name": "Double-Cross Trench Coat", "slot": "chest", "stats": {"intellect": 0.5, "stamina": 0.5},
					"mods": [{"ability": "renew", "field": "apply.amount", "mul": 1.15}], "bonus": "Renew heals 15% more"},
				{"name": "Fortitude Cufflinks", "slot": "hands", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"ability": "shield_block", "field": "cooldown", "add": -3.0}], "bonus": "Shield Block's cooldown is 3 seconds shorter"},
				{"name": "Operation Bodyguard Boots", "slot": "feet", "stats": {"might": 0.5, "stamina": 0.5},
					"mods": [{"ability": "kick", "field": "cooldown", "add": -2.0}], "bonus": "Kick's cooldown is 2 seconds shorter"},
			]
		"syndicate_head":
			return [
				{"name": "Admiral's Braided Cap", "slot": "head", "stats": {"stamina": 0.5, "wits": 0.5},
					"mods": [{"stat": "max_health", "mul": 1.04}], "bonus": "+4% maximum health"},
				{"name": "Abwehr Signet", "slot": "gadget", "stats": {"precision": 0.5, "intellect": 0.5},
					"mods": [{"stat": "power", "add": 14.0}], "bonus": "+14 power"},
				{"name": "Naval Dirk", "slot": "weapon", "stats": {"might": 0.6, "precision": 0.4},
					"mods": [{"stat": "crit", "add": 0.03}], "bonus": "+3% critical chance"},
				{"name": "Double Game Greatcoat", "slot": "chest", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"stat": "armor", "mul": 1.06}], "bonus": "+6% armor"},
				{"name": "Kill Order Gloves", "slot": "hands", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"stat": "threat_multiplier", "mul": 0.9}], "bonus": "Cause 10% less threat"},
				{"name": "Deck Boots of the Tirpitz", "slot": "feet", "stats": {"stamina": 0.5, "intellect": 0.5},
					"mods": [{"stat": "mana_regen", "mul": 1.1}], "bonus": "+10% mana regeneration"},
			]
	return []


## Two different items from the boss's table: Classified, or Top Secret one
## time in five.
static func drop(boss_id: String, rng: RandomNumberGenerator, item_level: int) -> Array:
	var table := loot_table(boss_id).duplicate(true)
	var drops: Array = []
	while drops.size() < DROPS_PER_KILL and not table.is_empty():
		var template: Dictionary = table.pop_at(rng.randi_range(0, table.size() - 1))
		var rarity := "top_secret" if rng.randf() < 0.2 else "classified"
		var budget := Items.POINTS_PER_LEVEL * item_level * float(Items.SLOT_BUDGET[template["slot"]]) * float(Items.RARITY_BUDGET[rarity])
		var stats := {}
		for stat in template["stats"]:
			stats[stat] = maxi(1, roundi(budget * float(template["stats"][stat])))
		var item := {
			"id": "item_%d" % rng.randi(),
			"name": template["name"],
			"slot": template["slot"],
			"rarity": rarity,
			"item_level": item_level,
			"stats": stats,
			"mods": template["mods"],
			"bonus": template["bonus"],
			"boss": boss_id,
		}
		if template["slot"] == "weapon":
			item["weapon_damage"] = roundi(Items.WEAPON_DAMAGE_PER_LEVEL * item_level * float(Items.RARITY_BUDGET[rarity]))
		drops.append(item)
	return drops
