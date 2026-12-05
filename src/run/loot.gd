class_name Loot
extends RefCounted
## Group loot the WoW way (spec 005, decision 0063): everyone on the team rolls
## need, greed or pass on a drop. Rolls are 1-100, seeded; the highest need
## wins, failing that the highest greed. AI agents need a piece that is an
## upgrade for them and suits their class's stats, and greed anything else, so
## a drop nobody needs still goes to someone. Pure: no screens, no run state.

const NEED := "need"
const GREED := "greed"
const PASS := "pass"


## What an AI agent rolls on an item.
static func choice_for(p: AgentProgress, item: Dictionary) -> String:
	return NEED if p.upgrade_score(item) > 0.0 and suits(p.class_id, item) else GREED


## Whether an item's main stat is one the class wants.
static func suits(class_id: String, item: Dictionary) -> bool:
	var weights: Dictionary = ClassKits.kit(class_id).get("stat_weights", {})
	var stats: Dictionary = item.get("stats", {})
	var main := ""
	for stat in stats:
		if main == "" or int(stats[stat]) > int(stats[main]):
			main = str(stat)
	if main == "":
		return item.has("weapon_damage") and float(weights.get("weapon_damage", 0.0)) > 0.0
	return float(weights.get(main, 0.0)) > 0.0


## Why an agent rolled what it did: "need: +12 Armor", "greed: no upgrade".
static func reason_for(p: AgentProgress, item: Dictionary, choice: String) -> String:
	if choice == PASS:
		return PASS
	var worn: Dictionary = p.equipped.get(str(item.get("slot", "")), {})
	var gain := "no upgrade"
	if p.upgrade_score(item) > 0.0:
		var best := {}
		for line in Items.compare(item, worn)["lines"]:
			if best.is_empty() or int(line["change"]) > int(best["change"]):
				best = line
		gain = "+%d %s" % [int(best["change"]), Items.stat_name(str(best["stat"]))] if not best.is_empty() and int(best["change"]) > 0 else "upgrade"
		if worn.is_empty():
			gain += ", empty slot"
		if choice == GREED and not suits(p.class_id, item):
			gain = "not their stats"
	return "%s: %s" % [choice, gain]


## Rolls a drop. team: [{id, name, progress, choice}] where choice "" lets the
## agent decide (AI). Returns {item, rolls: [{id, name, choice, roll, reason}],
## winner (id, "" if everyone passed), winner_name}. Passing agents roll 0.
static func roll(item: Dictionary, team: Array, roll_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([roll_seed, str(item.get("id", ""))]))
	var rolls: Array = []
	for member in team:
		var p: AgentProgress = member["progress"]
		var choice := str(member.get("choice", ""))
		if choice == "":
			choice = choice_for(p, item)
		var dice := rng.randi_range(1, 100)
		rolls.append({"id": str(member["id"]), "name": str(member["name"]), "choice": choice,
			"roll": 0 if choice == PASS else dice, "reason": reason_for(p, item, choice)})
	var winner := {}
	for wanted in [NEED, GREED]:
		for r in rolls:
			if str(r["choice"]) == wanted and (winner.is_empty() or int(r["roll"]) > int(winner["roll"])):
				winner = r
		if not winner.is_empty():
			break
	return {"item": item, "rolls": rolls, "winner": str(winner.get("id", "")), "winner_name": str(winner.get("name", ""))}


## One roll as a line for the screen: "Bulwark: need, 87 (need: +12 Armor)".
static func line(r: Dictionary) -> String:
	if str(r["choice"]) == PASS:
		return "%s: pass" % str(r["name"])
	return "%s: %s, %d  (%s)" % [str(r["name"]), str(r["choice"]), int(r["roll"]), str(r["reason"]).split(": ", true, 1)[-1]]
