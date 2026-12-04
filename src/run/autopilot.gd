class_name Autopilot
extends RefCounted
## Simple choices for runs nobody is steering (captures, balance checks):
## the first skill on offer, the first talents that can be taken (filling the
## trees in order), every item that scores as an upgrade, and a sensible route
## through the operation map.

## Below this average health the autopilot heads for a Safehouse.
const HURT := 0.6
## At or above this average health it takes on an Elite.
const FIT := 0.85


## Combo sense (spec 003): skill picks lean toward pieces that combine with
## the team. Off only to measure what it adds.
static var combo_sense := true


## `team` is the classes on the agent's team; with it, skills that set up or
## cash in an opening the team can use are picked first.
static func choose(p: AgentProgress, team: Array = []) -> void:
	while not p.skill_offers.is_empty():
		var offer := p.current_offer()
		var pick := str(offer[0])
		for skill_id in offer:
			if fits_team(p.class_id, str(skill_id), team):
				pick = str(skill_id)
				break
		p.choose_skill(pick)
	var kit := ClassKits.kit(p.class_id)
	var guard := 0
	while p.talent_points > 0 and guard < 50:
		guard += 1
		var took := false
		for tree in kit["trees"]:
			for t in tree["talents"]:
				if not took and p.can_take_talent(str(t["id"])):
					took = p.take_talent(str(t["id"]))
		if not took:
			break
	for item in p.bag.duplicate():
		if p.upgrade_score(item) > 0.0:
			p.equip(str(item["id"]))
	# Earned tactics and carried consumables get their ready rules.
	for id in p.behaviours:
		if Behaviours.is_tactic(str(id)):
			p.add_ready_rule(Behaviours.ready_rule(str(id)))
	for id in p.consumables:
		p.add_ready_rule(Behaviours.ready_rule(str(id)))


## Picks the next node on the map, enters it and handles what it offers.
## False if there is nothing to choose.
static func travel(run: RunState) -> bool:
	if not run.reward_offers.is_empty():
		run.take_reward(pick_reward(run.player, run.reward_offers, true, run.team_classes()))
	var options := run.choices()
	if options.is_empty():
		return false
	var id := pick_node(run, options)
	run.choose_node(id)
	if run.node_type() == "fence":
		shop(run)
	return true


static func pick_node(run: RunState, options: Array) -> String:
	var health := 0.0
	var anyone_down := false
	var members: Array = [RunState.PLAYER_ID]
	for mate in run.teammates:
		members.append(str(mate["id"]))
	for id in members:
		var state: Dictionary = run.team_state.get(id, {})
		health += float(state.get("health_fraction", 1.0))
		anyone_down = anyone_down or bool(state.get("downed", false))
	health /= members.size()
	var want: Array = ["mission", "elite", "intel", "fence", "safehouse", "boss"]
	if anyone_down or health < HURT:
		want = ["safehouse", "intel", "fence", "mission", "elite", "boss"]
	elif health >= FIT:
		want = ["elite", "mission", "intel", "fence", "safehouse", "boss"]
	if run.credits >= Fence.PRICES["field"]:
		want.erase("fence")
		want.push_front("fence")
	for type in want:
		for n in options:
			if n["type"] == type:
				return str(n["id"])
	return str(options[0]["id"])


## At the Fence: sell what isn't an upgrade, buy the best affordable upgrade.
static func shop(run: RunState) -> void:
	for item in run.player.bag.duplicate():
		if run.player.upgrade_score(item) <= 0.0:
			run.sell(str(item["id"]))
	var best: Dictionary = {}
	for item in run.fence_stock:
		if Fence.is_consumable(item):
			continue
		if Fence.price(item) <= run.credits and run.player.upgrade_score(item) > 0.0:
			if best.is_empty() or run.player.upgrade_score(item) > run.player.upgrade_score(best):
				best = item
	if not best.is_empty():
		run.buy(str(best["id"]))
		run.player.equip(str(best["id"]))
	for item in run.fence_stock.duplicate():
		if Fence.is_consumable(item) and str(item["consumable"]) == "health_potion" and Fence.price(item) <= run.credits:
			run.buy(str(item["id"]))


## Which reward to take: the biggest gear upgrade, else a skill, else a
## consumable, else a behaviour, else credits. Teammates have no use for
## credits and don't carry consumables, so they take spare gear instead.
static func pick_reward(p: AgentProgress, offers: Array, wants_credits: bool = true, team: Array = []) -> int:
	for i in offers.size():
		if offers[i]["kind"] == "skill" and fits_team(p.class_id, str(offers[i]["skill"]), team):
			return i
	var best := -1
	var best_gain := 0.0
	for i in offers.size():
		if offers[i]["kind"] == "gear" and p.upgrade_score(offers[i]["item"]) > best_gain:
			best = i
			best_gain = p.upgrade_score(offers[i]["item"])
	if best >= 0:
		return best
	var wanted: Array = ["skill", "consumable", "behaviour"] if wants_credits else ["skill", "behaviour"]
	for kind in wanted:
		for i in offers.size():
			if offers[i]["kind"] == kind:
				return i
	for i in offers.size():
		if offers[i]["kind"] == ("credits" if wants_credits else "gear"):
			return i
	return 0


## Whether a skill sets up an opening someone on the team can cash in, or
## cashes in one someone can leave. With no team given, nothing "fits", so
## picks stay as they were.
static func fits_team(class_id: String, skill_id: String, team: Array) -> bool:
	if not combo_sense or team.is_empty():
		return false
	var skill: Dictionary = ClassKits.kit(class_id).get("skills", {}).get(skill_id, {})
	var opens := str(skill.get("opens", ""))
	var exploits := str(skill.get("exploits", ""))
	if opens == "" and exploits == "":
		return false
	var members: Array = team.duplicate()
	if not members.has(class_id):
		members.append(class_id)
	for member in members:
		for other in ClassKits.kit(str(member)).get("skills", {}).values():
			if opens != "" and str(other.get("exploits", "")) == opens:
				return true
			if exploits != "" and str(other.get("opens", "")) == exploits:
				return true
	return false
