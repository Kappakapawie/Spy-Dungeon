class_name RunState
extends RefCounted
## One agent's run, from recruitment to death. Holds everything between fights
## and turns each finished fight into its consequences: experience, loot,
## credits, rests, deaths and operations (ticket 08, spec 002).
##
## Flow: start() -> BRIEFING -> begin_operation() -> MAP: choose_node() ->
## a fight node (Mission, Elite, the boss) is MISSION: next_fight_setup(), play
## it, resolve_fight() ... until the node's fights are done -> MAP again.
## Safehouse, Fence and Intel take effect at once and stay on the MAP.
## Beating the boss ends the operation -> BRIEFING for the next one; beating
## operation 3's boss, the Syndicate's head, is WON; the player's agent dying
## is DEAD. Both end the run (ticket 002/05).

## New phases go last so phases saved as numbers by older versions keep their meaning.
enum Phase { BRIEFING, MISSION, DEAD, MAP, WON }

const PLAYER_ID := "player"
const TRASH_XP := 100
const BOSS_XP := 500
## Chance a defeated enemy drops an item. Lowered from 0.4 in ticket 002/03 so
## gear mostly comes from the end of a node rather than raining from every pack.
const DROP_CHANCE := 0.15
## Gear dropped for the team to roll on when a Mission or Elite is cleared
## (spec 005, decision 0063). It replaces the gear the reward offers held:
## before rolls the team took about 4.5 gear rewards a node (the player 0.74,
## the four teammates 3.76, over 58 nodes of the guard-rail builds).
const NODE_DROPS := 4
const ELITE_NODE_DROPS := 5
## Node drops are the best of this many rolls for someone on the team.
const DROP_CANDIDATES := 3
## Elites give this much more experience per kill.
const ELITE_XP := 1.5
## Credits for winning a fight (after Slay the Spire's 10-20 gold a fight,
## 25-35 an elite, about 100 a boss; see ticket 002/02's comments).
const TRASH_CREDITS := 15
const ELITE_CREDITS := 35
const BOSS_CREDITS := 100
## Operations in a run; beating the third one's last boss wins.
const OPERATIONS := 3
const SAVE_VERSION := 2
const TEAM_ROLES: Array[String] = ["tank", "healer", "dps", "dps", "dps"]
## Classes AI teammates are drawn from for each role (any of the nine, story 8).
const ROLE_CLASSES := {
	"tank": ["enforcer", "diplomat", "chameleon"],
	"healer": ["confessor", "diplomat", "quartermaster", "chameleon"],
	"dps": ["infiltrator", "tracker", "chemist", "blackmailer"],
}
const CODENAMES: Array[String] = [
	"Magpie", "Sparrow", "Cobra", "Nightjar", "Lynx", "Raven", "Heron", "Jackal",
	"Viper", "Falcon", "Otter", "Wren", "Mink", "Badger", "Kestrel", "Marten",
]
## Where each role stands when a fight starts (the enemy waits to the east).
const ROLE_SPOTS := {
	"tank": [Vector2(-20.0, 0.0)],
	"healer": [Vector2(-30.0, 0.0)],
	"dps": [Vector2(-21.0, 3.0), Vector2(-27.0, -4.0), Vector2(-27.0, 4.0)],
}

var rng_seed: int = 1
var codename: String = ""
var player: AgentProgress
## AI teammates: [{id, name, class, role}]
var teammates: Array = []
## Carried between fights in a mission: id -> {health_fraction, resource, downed}
var team_state: Dictionary = {}
var phase: Phase = Phase.BRIEFING
var operation: int = 1
var heat: int = 0
## The lair of the current operation (0 Casino, 1 Embassy, 2 Mountain Base).
var lair_index: int = 0
var op_map: OperationMap
## Fight number inside the current node.
var fight_index: int = 0
var fights_won: int = 0
## Fight nodes (Missions, Elites, bosses) cleared.
var missions_won: int = 0
var credits: int = 0
## What the Fence on the current node offers.
var fence_stock: Array = []
## Rewards to pick from after a Mission or Elite; the map waits until one is taken.
var reward_offers: Array = []
## Gear waiting for the team to roll on (spec 005): fight drops pile up over a
## node, then the node's own drops; the team rolls before the next choice.
var drops: Array = []
## Every roll so far this run, newest last: Loot.roll results.
var roll_log: Array = []
## What the player's rules did over the current (or last) node's fights.
var node_rules: Array = []
var kills: int = 0
var game_seconds: float = 0.0
var fallen_teammates: Array = []
## Damage each agent has dealt this run, by agent id. Elite hunters read the
## file on the top one (spec 003's counter for a single carry, decision 0053).
var damage_by_agent: Dictionary = {}
## Set when the run ends: {cause, where, recap, rules, ...}
var death: Dictionary = {}
## Set when the run is won: {where, difference: [String], twists, ...}
var victory: Dictionary = {}
## Tests set the active twists directly; empty means the run's own draw.
var twist_override: Array = []
## The challenge tier the run is played at: more Heat and twists (ticket 002/06).
var tier: int = 0
## What the run has earned toward the unlock track (see legacy_points()).
var nodes_cleared: int = 0
var elite_weight: int = 0
var boss_weight: int = 0
## Set once the legacy has counted this run.
var legacy_recorded: bool = false

var _recruits: int = 0
var _player_recap: Dictionary = {}
var _last_rules: Array = []
var _last_moments: Array = []


static func start(class_id: String, role: String = "", run_seed: int = 1, legacy: Legacy = null) -> RunState:
	var r := RunState.new()
	r.rng_seed = run_seed
	r.player = AgentProgress.new(class_id, role, run_seed)
	if legacy != null:
		legacy.apply_to(r.player, run_seed)
		r.tier = clampi(legacy.chosen_tier, 0, legacy.tier)
		r.heat = r.tier
		if legacy.win_rewards.has("war_chest"):
			r.credits = Legacy.WAR_CHEST_CREDITS
	r.codename = CODENAMES[absi(hash([run_seed, "player"])) % CODENAMES.size()]
	r._fill_team()
	return r


# --- Where we are -------------------------------------------------------------

func mission_name() -> String:
	return str(Missions.lair(lair_index)["name"])


## The node the team is at (or {} before the first choice).
func current_node() -> Dictionary:
	return {} if op_map == null else op_map.position()


func node_type() -> String:
	return str(current_node().get("type", ""))


func fights_in_mission() -> int:
	return int(current_node().get("fights", 0))


func is_boss_fight() -> bool:
	return node_type() == "boss"


func boss_id() -> String:
	if not is_boss_fight():
		return ""
	return str(Missions.lair(lair_index)["bosses"][mini(fight_index, fights_in_mission() - 1)])


## The nodes the team can move to next.
func choices() -> Array:
	return [] if op_map == null or phase != Phase.MAP else op_map.choices()


## Roughly how long the run took for a person watching at 2x speed, with
## time on the screens between fights.
func estimated_minutes() -> float:
	return (game_seconds / BalanceHarness.WATCH_SPEED + fights_won * BalanceHarness.SCREEN_SECONDS_PER_FIGHT
		+ (missions_won + 1) * BalanceHarness.SCREEN_SECONDS_PER_MISSION) / 60.0


## The twists in force this operation: one more each operation (spec 002).
func twists() -> Array:
	if not twist_override.is_empty():
		return twist_override.filter(func(t): return Twists.POOL.has(str(t)))
	return Twists.for_run(rng_seed, mini(operation, OPERATIONS) + tier, player.role)


## The twist the next operation adds ("" after the last one).
func next_twist() -> String:
	if operation >= OPERATIONS:
		return ""
	var coming := Twists.for_run(rng_seed, operation + 1 + tier, player.role)
	return str(coming[coming.size() - 1]) if coming.size() > operation + tier else ""


func has_twist(id: String) -> bool:
	return twists().has(id)


## Replaces the run's twists (tests).
func set_twists(ids: Array) -> void:
	twist_override = ids.duplicate()


## Legacy points earned so far, after Slay the Spire's score: each fight
## node cleared, Elites and bosses worth more in later operations, a large
## bonus for the win, and more at higher challenge tiers.
func legacy_points() -> int:
	var raw := nodes_cleared * Legacy.POINTS_PER_NODE + elite_weight * Legacy.POINTS_PER_ELITE 		+ boss_weight * Legacy.POINTS_PER_BOSS + (Legacy.WIN_BONUS if phase == Phase.WON else 0)
	return roundi(raw * (1.0 + Legacy.TIER_BONUS * tier))


func fight_seed() -> int:
	return absi(hash([rng_seed, operation, str(current_node().get("id", "")), fight_index]))


# --- Flow ---------------------------------------------------------------------

## Starts the current operation: a fresh map, everyone fresh, fallen
## teammates replaced.
func begin_operation() -> void:
	lair_index = (operation - 1) % Missions.lairs().size()
	op_map = OperationMap.generate(absi(hash([rng_seed, operation])), lair_index)
	phase = Phase.MAP
	fight_index = 0
	fence_stock.clear()
	team_state.clear()
	_player_recap = {}
	_fill_team()


## Moves to one of the nodes on offer. False if it isn't one of them.
func choose_node(node_id: String) -> bool:
	if phase != Phase.MAP or not reward_offers.is_empty():
		return false
	for n in choices():
		if n["id"] == node_id:
			enter_node(node_id)
			return true
	return false


## Moves to a node and applies it; no check that it can be reached (tests and
## the balance harness use this to jump ahead). Returns what happened:
## {type, revived (Safehouse), bosses (Intel), revealed (Intel)}.
func enter_node(node_id: String) -> Dictionary:
	var n := op_map.node(node_id)
	op_map.route.append(node_id)
	fight_index = 0
	if str(n["type"]) in ["mission", "elite", "boss"]:
		node_rules.clear()
	fence_stock.clear()
	var result := {"type": str(n["type"])}
	match str(n["type"]):
		"mission", "elite", "boss":
			phase = Phase.MISSION
		"safehouse":
			phase = Phase.MAP
			result["revived"] = _full_rest()
		"fence":
			phase = Phase.MAP
			var rng := RandomNumberGenerator.new()
			rng.seed = fight_seed()
			fence_stock = Fence.stock(rng, player.level + heat, player.class_id)
		"intel":
			phase = Phase.MAP
			result["revealed"] = op_map.reveal_all()
			var names: Array = []
			for b in Missions.lair(lair_index)["bosses"]:
				names.append(str(Bosses.names().get(b, b)))
			result["bosses"] = names
			result["next_twist"] = next_twist()
	return result


## Safehouse: full health and mana, and the downed get back up.
func _full_rest() -> Array:
	var revived: Array = []
	if bool(team_state.get(PLAYER_ID, {}).get("downed", false)):
		revived.append(codename)
	for mate in teammates:
		if bool(team_state.get(str(mate["id"]), {}).get("downed", false)):
			revived.append(str(mate["name"]))
	team_state.clear()
	return revived


## After a Mission or Elite: offers for the player, and each AI teammate
## takes one of its own (decision 0039: you shape only your own agent).
func _offer_rewards(elite: bool) -> void:
	var node_id := str(current_node().get("id", ""))
	var item_level := player.level + heat
	reward_offers = Rewards.offers(player, absi(hash([rng_seed, operation, node_id])), elite, item_level)
	for mate in teammates:
		var progress := teammate_progress(mate)
		var offers := Rewards.offers(progress, absi(hash([rng_seed, operation, node_id, mate["id"]])), elite, item_level)
		var taken: Array = mate.get("rewards", [])
		taken.append(offers[Autopilot.pick_reward(progress, offers, false, team_classes())])
		mate["rewards"] = taken


## Takes one of the offered rewards. False if there is no such offer.
func take_reward(index: int) -> bool:
	if index < 0 or index >= reward_offers.size():
		return false
	var offer: Dictionary = reward_offers[index]
	match str(offer["kind"]):
		"gear":
			player.pick_up(offer["item"])
			if player.upgrade_score(offer["item"]) > 0.0:
				player.equip(str(offer["item"]["id"]))
		"skill":
			player.learn_skill(str(offer["skill"]))
		"behaviour":
			player.learn_behaviour(str(offer["behaviour"]))
			if Behaviours.is_tactic(str(offer["behaviour"])):
				player.add_ready_rule(Behaviours.ready_rule(str(offer["behaviour"])))
		"consumable":
			if player.add_consumable(str(offer["consumable"])):
				player.add_ready_rule(Behaviours.ready_rule(str(offer["consumable"])))
		"credits":
			credits += int(offer["amount"])
	reward_offers.clear()
	return true


## Buys an item from the Fence. False if it isn't on sale or costs too much.
func buy(item_id: String) -> bool:
	for item in fence_stock:
		if str(item["id"]) == item_id and credits >= Fence.price(item):
			if Fence.is_consumable(item):
				if not player.add_consumable(str(item["consumable"])):
					return false
				player.add_ready_rule(Behaviours.ready_rule(str(item["consumable"])))
			else:
				player.pick_up(item)
			credits -= Fence.price(item)
			fence_stock.erase(item)
			return true
	return false


## Sells an item from the bag (not worn gear) to the Fence.
func sell(item_id: String) -> bool:
	for item in player.bag:
		if str(item["id"]) == item_id:
			player.bag.erase(item)
			credits += Fence.sell_price(item)
			return true
	return false


## The Encounter setup for the next fight, with health and mana carried over.
func next_fight_setup() -> Dictionary:
	var level := player.level
	var used := {"tank": 0, "healer": 0, "dps": 0}
	var units: Array = []
	var player_spot := _take_spot(player.role, used)
	units.append(AgentBuilder.build(player.build_spec({"id": PLAYER_ID, "name": codename,
		"x": player_spot.x, "y": player_spot.y})))
	for mate in teammates:
		var spot := _take_spot(str(mate["role"]), used)
		units.append(_build_teammate(mate, level, spot))
	for u in units:
		_apply_carried_state(u)
	var tank_id := PLAYER_ID if player.role == "tank" else ""
	for mate in teammates:
		if mate["role"] == "tank":
			tank_id = str(mate["id"])
	var enemies: Array
	match node_type():
		"boss":
			enemies = Missions.boss(lair_index, fight_index, level, heat)
		"elite":
			enemies = Missions.elite(lair_index, level, heat)
		_:
			var pack := int(current_node().get("row", 0)) + int(current_node().get("col", 0)) + fight_index
			enemies = Missions.trash(lair_index, pack, level, heat)
	var threat := {}
	var targets := {}
	if tank_id != "" and not bool(team_state.get(tank_id, {}).get("downed", false)):
		for e in enemies:
			threat[e["id"]] = {tank_id: 300.0}
			targets[e["id"]] = tank_id
	_apply_twists(units, enemies, threat, targets, tank_id)
	units.append_array(enemies)
	return {"units": units, "threat": threat, "targets": targets}


## What this operation's twists change in a fight's setup.
func _apply_twists(agents: Array, enemies: Array, threat: Dictionary, targets: Dictionary, tank_id: String) -> void:
	var standing: Array = agents.filter(func(a): return not bool(a.get("downed", false)))
	if has_twist("silencers") and node_type() != "boss":
		for e in enemies:
			(e["abilities"] as Array).append(Twists.silencer_ability())
	if has_twist("dossier"):
		for e in enemies:
			if bool(e.get("boss", false)):
				e["dossier_on"] = PLAYER_ID
	# Elite hunters come with a file on the team's top damage dealer so far:
	# they take less damage from that agent, so the rest of the team has to
	# carry the fight (decision 0053).
	if node_type() == "elite":
		var marked := hunters_file()
		if marked != "":
			for e in enemies:
				e["dossier_on"] = marked
	if has_twist("ambush"):
		var others: Array = standing.filter(func(a): return str(a["id"]) != tank_id)
		if not others.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.seed = absi(hash([fight_seed(), "ambush"]))
			for e in enemies:
				var victim := str(others[rng.randi_range(0, others.size() - 1)]["id"])
				threat[e["id"]] = {victim: 100.0}
				targets[e["id"]] = victim
	if has_twist("healer_hunters") and node_type() == "elite":
		var healers: Array = standing.filter(func(a): return str(a.get("role", "")) == "healer")
		if not healers.is_empty():
			var healer := str(healers[0]["id"])
			for e in enemies:
				threat[e["id"]] = {healer: 300.0}
				targets[e["id"]] = healer


## Applies a finished fight. Returns a report for the screens:
## {outcome, summary, xp, levels, loot, credits, revived, fallen,
##  node_complete, operation_complete, run_over, notable}
func resolve_fight(enc: Encounter) -> Dictionary:
	var report := {"outcome": enc.outcome, "summary": FightReport.summarize(enc, PLAYER_ID),
		"xp": 0, "levels": 0, "loot": [], "credits": 0, "revived": [], "fallen": [],
		"node_complete": false, "operation_complete": false, "run_over": false, "node": node_type(),
		"boss": boss_id(), "mission": mission_name(), "fight": fight_index + 1, "fights": fights_in_mission(),
		"notable": false, "won": false}
	var was_boss := is_boss_fight()
	var was_elite := node_type() == "elite"
	game_seconds += enc.time()
	# Pets' damage counts for their owner (the fight reading's credit).
	var dealt := FightReading.read(enc).damage_by_agent()
	for id in dealt:
		damage_by_agent[id] = float(damage_by_agent.get(id, 0.0)) + float(dealt[id])
	report["rules"] = FightReport.rule_summary(enc, PLAYER_ID)
	node_rules = FightReport.merge_rules(node_rules, report["rules"]) if not node_rules.is_empty() else (report["rules"] as Array).duplicate(true)
	_keep_unspent(enc)
	_last_rules = report["rules"]
	_last_moments = report["summary"]["key_moments"]
	var recap := FightReport.death_recap(enc, PLAYER_ID)
	if not recap.is_empty():
		_player_recap = recap
	if enc.outcome != Encounter.Outcome.VICTORY:
		_die("The team was wiped out" if enc.outcome == Encounter.Outcome.WIPE else "The fight dragged on until the team fell")
		report["run_over"] = true
		report["notable"] = true
		return report
	fights_won += 1
	var defeated := enc.events_of_type("defeated").size()
	kills += defeated
	var xp := defeated * TRASH_XP + (BOSS_XP if was_boss else 0)
	if was_elite:
		xp = roundi(xp * ELITE_XP)
	report["xp"] = xp
	report["levels"] = player.gain_xp(xp)
	report["loot"] = _roll_loot(defeated)
	var earned := BOSS_CREDITS if was_boss else (ELITE_CREDITS if was_elite else TRASH_CREDITS)
	credits += earned
	report["credits"] = earned
	# Lockdown: no rest between fights (only a Safehouse heals).
	var revived: Array = [] if has_twist("lockdown") else Rest.apply(enc.units)
	report["revived"] = revived
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			team_state[u.id] = {"health_fraction": u.health_fraction(), "resource": u.resource, "downed": u.downed}
	fight_index += 1
	if was_boss:
		boss_weight += operation
	if fight_index >= fights_in_mission():
		report["node_complete"] = true
		missions_won += 1
		nodes_cleared += 1
		if was_elite:
			elite_weight += operation
		if was_boss:
			_end_operation(report)
		else:
			phase = Phase.MAP
			_drop_node_loot(was_elite)
			_offer_rewards(was_elite)
	report["notable"] = _is_notable(enc, report, was_boss or was_elite)
	return report


## Consumables the player used in the fight are gone; the rest stay.
func _keep_unspent(enc: Encounter) -> void:
	var me := enc.unit(PLAYER_ID)
	if me == null:
		return
	var left: Array = []
	for id in player.consumables:
		if left.has(id):
			continue
		var ab := me.ability(str(id))
		var count: int = player.consumables.count(id) if ab == null else maxi(ab.charges, 0)
		for i in count:
			left.append(id)
	player.consumables = left


## Whether a fight deserves the full after-action report rather than the short
## card (spec 002): someone went down or came back, a rare drop, a boss or
## elite kill, or the end of the run. Level-ups open their own panel anyway.
func _is_notable(enc: Encounter, report: Dictionary, was_big: bool) -> bool:
	if was_big or bool(report["run_over"]):
		return true
	if not enc.events_of_type("downed").is_empty() or not enc.events_of_type("revived").is_empty():
		return true
	if not (report["revived"] as Array).is_empty():
		return true
	for item in report["loot"]:
		if Items.RARITIES.find(str(item.get("rarity", "standard"))) >= 2:
			return true
	return false


## The boss is down: anyone still down is gone for good (decision 0004, now
## at the end of the operation), Heat rises and the next lair waits.
func _end_operation(report: Dictionary) -> void:
	if operation >= OPERATIONS:
		_win(report)
		return
	if bool(team_state.get(PLAYER_ID, {}).get("downed", false)):
		_die("Left behind when the operation ended")
		report["run_over"] = true
		return
	for mate in teammates.duplicate():
		if bool(team_state.get(str(mate["id"]), {}).get("downed", false)):
			teammates.erase(mate)
			fallen_teammates.append(mate["name"])
			report["fallen"].append(mate["name"])
	operation += 1
	heat += 1
	lair_index = (operation - 1) % Missions.lairs().size()
	report["operation_complete"] = true
	phase = Phase.BRIEFING
	team_state.clear()


## The Syndicate's head is down: the run is won and over (the team carries
## out anyone who is down).
func _win(report: Dictionary) -> void:
	phase = Phase.WON
	report["won"] = true
	report["run_over"] = true
	report["operation_complete"] = true
	victory = {"where": mission_name(), "operation": operation, "heat": heat, "level": player.level,
		"twists": twists(), "difference": _difference()}


## What made the difference in the final fights, in plain words.
func _difference() -> Array:
	var lines: Array = []
	var best: Dictionary = {}
	var best_score := 0.0
	var saves := 0
	for row in node_rules:
		var score := float(row["damage"]) + float(row["healing"]) + 500.0 * int(row["saves"]) + 300.0 * int(row["interrupts"])
		saves += int(row["saves"])
		if score > best_score:
			best = row
			best_score = score
	if not best.is_empty():
		lines.append("Your best rule against the boss: " + str(best["text"]))
	if saves > 0:
		lines.append("Your rules made %d save%s in the final fights." % [saves, "" if saves == 1 else "s"])
	for m in _last_moments.slice(0, 2):
		lines.append(str(m))
	var beaten: PackedStringArray = []
	for id in twists():
		beaten.append(str(Twists.POOL[id]["name"]))
	if not beaten.is_empty():
		lines.append("You beat the twists: " + ", ".join(beaten) + ".")
	lines.append("Teammates lost on the way: %d." % fallen_teammates.size())
	return lines


func _die(cause: String) -> void:
	phase = Phase.DEAD
	var fight_number := mini(fight_index + 1, maxi(fights_in_mission(), 1))
	var where := mission_name()
	if not current_node().is_empty():
		where += ", %s, fight %d of %d" % [node_type().capitalize(), fight_number, maxi(fights_in_mission(), 1)]
	death = {"cause": cause, "where": where,
		"recap": _player_recap, "operation": operation, "heat": heat, "level": player.level,
		"rules": _last_rules.duplicate(true)}


# --- Team ---------------------------------------------------------------------

## Fills every open role (1 tank, 1 healer, 3 damage) with fresh recruits.
func _fill_team() -> void:
	var open: Array = TEAM_ROLES.duplicate()
	open.erase(player.role)
	for mate in teammates:
		open.erase(mate["role"])
	for role in open:
		_recruits += 1
		teammates.append({"id": "mate_%d" % _recruits, "name": _recruit_name(), "class": _pick_class(str(role)), "role": role})


## A class for a recruit: one nobody on the team has yet, if possible.
func _pick_class(role: String) -> String:
	var taken: Array = [player.class_id]
	for mate in teammates:
		taken.append(mate["class"])
	var options: Array = []
	for class_id in ROLE_CLASSES[role]:
		if not taken.has(class_id):
			options.append(class_id)
	if options.is_empty():
		options = ROLE_CLASSES[role]
	return str(options[absi(hash([rng_seed, _recruits, role])) % options.size()])


## Hybrids can change role between operations; the team reshuffles around them.
func change_player_role(new_role: String) -> bool:
	if phase != Phase.BRIEFING or not player.set_role(new_role):
		return false
	for mate in teammates:
		if mate["role"] == new_role:
			teammates.erase(mate)
			break
	_fill_team()
	return true


func _recruit_name() -> String:
	var taken: Array = [codename]
	for mate in teammates:
		taken.append(mate["name"])
	var start := absi(hash([rng_seed, _recruits])) % CODENAMES.size()
	for i in CODENAMES.size():
		var candidate := CODENAMES[(start + i) % CODENAMES.size()]
		if not taken.has(candidate):
			return candidate
	return "Agent %d" % _recruits


## AI teammates level with the player and make the same simple choices as the
## autopilot, so they get skills and talents too.
func _build_teammate(mate: Dictionary, level: int, spot: Vector2) -> Dictionary:
	var mate_progress := teammate_progress(mate, level)
	return AgentBuilder.build(mate_progress.build_spec({"id": mate["id"], "name": mate["name"], "x": spot.x, "y": spot.y}))


## An AI teammate as an agent: levelled with the player, autopilot choices,
## wearing and knowing the rewards it has taken.
func teammate_progress(mate: Dictionary, level: int = -1) -> AgentProgress:
	if level < 0:
		level = player.level
	var mate_progress := AgentProgress.new(str(mate["class"]), str(mate["role"]), absi(hash([rng_seed, mate["id"]])))
	while mate_progress.level < level:
		mate_progress.gain_xp(AgentProgress.xp_for_next(mate_progress.level))
	for reward in mate.get("rewards", []):
		match str(reward["kind"]):
			"gear":
				mate_progress.pick_up(reward["item"])
			"skill":
				mate_progress.learn_skill(str(reward["skill"]))
			"behaviour":
				mate_progress.learn_behaviour(str(reward["behaviour"]))
	Autopilot.choose(mate_progress, team_classes())
	return mate_progress


## The classes on the team, the player's first.
## The agent Elite hunters have a file on: the one still in the team who has
## dealt the most damage this run ("" before anyone has).
func hunters_file() -> String:
	var best := ""
	var most := 0.0
	var present := [PLAYER_ID]
	for mate in teammates:
		present.append(str(mate["id"]))
	for id in damage_by_agent:
		if present.has(str(id)) and float(damage_by_agent[id]) > most:
			most = float(damage_by_agent[id])
			best = str(id)
	return best


## A readable name for an agent id in this run.
func agent_name(id: String) -> String:
	if id == PLAYER_ID:
		return codename
	for mate in teammates:
		if str(mate["id"]) == id:
			return str(mate["name"])
	return id


func team_classes() -> Array:
	var found: Array = [player.class_id]
	for mate in teammates:
		found.append(str(mate["class"]))
	return found


func _take_spot(role: String, used: Dictionary) -> Vector2:
	var spots: Array = ROLE_SPOTS.get(role, ROLE_SPOTS["dps"])
	var i := int(used.get(role, 0))
	used[role] = i + 1
	return spots[mini(i, spots.size() - 1)] + Vector2(0.0, 1.5 * maxi(0, i - spots.size() + 1))


func _apply_carried_state(unit: Dictionary) -> void:
	var state: Dictionary = team_state.get(str(unit["id"]), {})
	if state.is_empty():
		return
	unit["health"] = float(unit["max_health"]) * float(state["health_fraction"])
	unit["resource_value"] = float(state["resource"])
	unit["downed"] = bool(state["downed"])


## A fight's drops: they go on the pile the team rolls on, not to the player.
func _roll_loot(defeated: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = fight_seed()
	var item_level := player.level + heat
	var loot: Array = []
	for i in defeated:
		if rng.randf() < DROP_CHANCE:
			loot.append(Items.generate(rng, item_level, "", "", _trick_class(rng)))
	if is_boss_fight():
		loot.append_array(Bosses.drop(boss_id(), rng, item_level))
	if node_type() == "elite":
		# Elites always drop something better than standard.
		loot.append(Items.generate(rng, item_level, "classified" if rng.randf() < 0.3 else "field", "", _trick_class(rng)))
	drops.append_array(loot)
	return loot


## The gear a cleared Mission or Elite drops for the team. Each piece is cut
## for someone on the team in turn (the best of DROP_CANDIDATES rolls for that
## agent's class, as reward gear was), so drops are as good as the rewards they
## replace; the rolls still decide who gets it (decision 0065).
func _drop_node_loot(elite: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([rng_seed, operation, str(current_node().get("id", "")), "drops"]))
	var item_level := player.level + heat
	var classes := team_classes()
	var first := rng.randi_range(0, classes.size() - 1)
	for i in (ELITE_NODE_DROPS if elite else NODE_DROPS):
		var for_class := str(classes[(first + i) % classes.size()])
		var rarity := Rewards._roll(rng, Rewards.ELITE_RARITY_WEIGHTS) if elite else Rewards._roll(rng, Items.RARITY_WEIGHTS)
		var best := {}
		for c in DROP_CANDIDATES:
			var item := Items.generate(rng, item_level, rarity, "", for_class)
			if best.is_empty() or Items.score(item, for_class) > Items.score(best, for_class):
				best = item
		drops.append(best)


## A team member's class, so a drop's trick suits someone on the team.
func _trick_class(rng: RandomNumberGenerator) -> String:
	var classes := team_classes()
	return str(classes[rng.randi_range(0, classes.size() - 1)])


## The team as Loot.roll wants it, the player first with their choice.
func roll_team(player_choice: String) -> Array:
	var team: Array = [{"id": PLAYER_ID, "name": codename, "progress": player, "choice": player_choice}]
	for mate in teammates:
		team.append({"id": str(mate["id"]), "name": str(mate["name"]), "progress": teammate_progress(mate), "choice": ""})
	return team


## Rolls one waiting drop (spec 005). The winner gets it: the player puts on
## an upgrade at once (it's in the bag otherwise); a teammate wears it from
## its next fight. Returns the Loot.roll result, {} if there's no such drop.
func roll_drop(index: int, player_choice: String) -> Dictionary:
	if index < 0 or index >= drops.size():
		return {}
	var item: Dictionary = drops.pop_at(index)
	var result := Loot.roll(item, roll_team(player_choice), absi(hash([rng_seed, operation, fight_index, missions_won])))
	var winner := str(result["winner"])
	if winner == PLAYER_ID:
		player.pick_up(item)
		if player.upgrade_score(item) > 0.0:
			player.equip(str(item["id"]))
	else:
		for mate in teammates:
			if str(mate["id"]) == winner:
				var taken: Array = mate.get("rewards", [])
				taken.append({"kind": "gear", "item": item})
				mate["rewards"] = taken
	roll_log.append(result)
	return result


# --- Saving ---------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "seed": rng_seed, "codename": codename, "player": player.to_dict(),
		"teammates": teammates.duplicate(true), "team_state": team_state.duplicate(true),
		"phase": phase, "operation": operation, "heat": heat, "lair_index": lair_index,
		"map": {} if op_map == null else op_map.to_dict(), "credits": credits,
		"fence_stock": fence_stock.duplicate(true), "reward_offers": reward_offers.duplicate(true),
		"drops": drops.duplicate(true),
		"node_rules": node_rules.duplicate(true),
		"fight_index": fight_index, "fights_won": fights_won, "missions_won": missions_won,
		"kills": kills, "game_seconds": game_seconds, "fallen": fallen_teammates.duplicate(),
		"death": death.duplicate(true), "victory": victory.duplicate(true), "recruits": _recruits,
		"tier": tier, "nodes_cleared": nodes_cleared, "elite_weight": elite_weight, "boss_weight": boss_weight,
		"legacy_recorded": legacy_recorded, "damage_by_agent": damage_by_agent.duplicate(),
	}


static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	r.rng_seed = int(d["seed"])
	r.codename = str(d["codename"])
	r.player = AgentProgress.from_dict(d["player"])
	r.teammates = (d["teammates"] as Array).duplicate(true)
	r.team_state = (d["team_state"] as Dictionary).duplicate(true)
	var phases: Array = [Phase.BRIEFING, Phase.MISSION, Phase.DEAD, Phase.MAP, Phase.WON]
	r.phase = phases[clampi(int(d["phase"]), 0, phases.size() - 1)]
	r.operation = int(d["operation"])
	r.heat = int(d["heat"])
	r.lair_index = int(d.get("lair_index", (r.operation - 1) % Missions.lairs().size()))
	r.fight_index = int(d["fight_index"])
	r.credits = int(d.get("credits", 0))
	r.fence_stock = (d.get("fence_stock", []) as Array).duplicate(true)
	r.reward_offers = (d.get("reward_offers", []) as Array).duplicate(true)
	r.drops = (d.get("drops", []) as Array).duplicate(true)
	r.node_rules = (d.get("node_rules", []) as Array).duplicate(true)
	var saved_map: Dictionary = d.get("map", {})
	if int(d.get("version", 1)) < SAVE_VERSION or saved_map.is_empty():
		# Saved before operation maps: pick up at the operation's briefing.
		if r.phase != Phase.DEAD and r.phase != Phase.WON:
			r.phase = Phase.BRIEFING
			r.team_state.clear()
	else:
		r.op_map = OperationMap.from_dict(saved_map)
	r.fights_won = int(d["fights_won"])
	r.missions_won = int(d["missions_won"])
	r.kills = int(d["kills"])
	r.game_seconds = float(d["game_seconds"])
	r.fallen_teammates = (d.get("fallen", []) as Array).duplicate()
	r.death = (d.get("death", {}) as Dictionary).duplicate(true)
	r.victory = (d.get("victory", {}) as Dictionary).duplicate(true)
	r.tier = int(d.get("tier", 0))
	r.nodes_cleared = int(d.get("nodes_cleared", 0))
	r.damage_by_agent = (d.get("damage_by_agent", {}) as Dictionary).duplicate()
	r.elite_weight = int(d.get("elite_weight", 0))
	r.boss_weight = int(d.get("boss_weight", 0))
	r.legacy_recorded = bool(d.get("legacy_recorded", false))
	r._recruits = int(d.get("recruits", 0))
	return r
