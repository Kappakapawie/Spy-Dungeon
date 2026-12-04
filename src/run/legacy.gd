class_name Legacy
extends RefCounted
## What carries over from one agent to the next (decisions 0010, 0011, 0013,
## 0040; spec 002 ticket 06): an unlock track bought in order with legacy
## points that every run earns, challenge tiers opened by wins, win-only
## rewards, a hall of fame and the run history. Kept in its own file, apart
## from the current run's save.
##
## Unlocks are options (classes, starting behaviours, rule and consumable
## slots, starting kits); stat bonuses stay capped at +15% in total.

const PATH := "user://deaddrop_legacy.json"
const STAT_BONUS_STEP := 0.03
const STAT_BONUS_CAP := 0.15
const MAX_HISTORY := 50
## Classes that can be unlocked, in track order.
const LOCKED_CLASSES: Array[String] = ["diplomat", "tracker", "quartermaster", "chemist", "blackmailer", "chameleon"]

## Legacy points, after Slay the Spire's score (5 a floor, 10/20/30 an elite
## by act, 50/100/150 a boss by act): see ticket 002/06's comments.
const POINTS_PER_NODE := 5
const POINTS_PER_ELITE := 10
const POINTS_PER_BOSS := 50
const WIN_BONUS := 100
## Each challenge tier adds this share to the points a run earns.
const TIER_BONUS := 0.1
## Track costs: the first unlock costs FIRST_COST, each next one COST_STEP
## more, up to MAX_COST. Set from the harness (about 530 points a run with
## today's easy balance): about 1.2 unlocks a run over the first ten (1.0 after
## ticket 002/07's steeper Heat damage), about
## 25 runs for the whole track. Revisit with balance (ticket 002/06). The
## Elite hunters' file (decision 0053) made runs end earlier (about 140 points
## a run), so the first cost fell from 250 to 120 and the step from 40 to 12:
## about 0.8 unlocks a run over the first ten, 25-30 runs for the track.
const FIRST_COST := 120
const COST_STEP := 12
const MAX_COST := 600
## Health Potions in the "Medic's pouch" starting kit.
const POUCH_POTIONS := 2

## Rewards only a win can give, one not yet owned per win.
const WIN_REWARDS := {
	"admiral_signet": {"name": "The Admiral's Signet", "description": "Every new agent starts wearing a piece of the Admiral's own kit."},
	"big_satchel": {"name": "Spymaster's satchel", "description": "One more consumable slot for every agent."},
	"war_chest": {"name": "War chest", "description": "Every run starts with 80 credits."},
	"black_book": {"name": "The black book", "description": "Every agent starts knowing all the earned rule conditions."},
}
const WAR_CHEST_CREDITS := 80

## Where the legacy is kept; tests point this elsewhere.
static var current_path := PATH

var unlocked: Array[String] = []
## upgrade id -> times granted (by the track or older saves)
var upgrades: Dictionary = {}
## Newest last: {codename, class, level, operation, heat, missions, fights, minutes, cause, where, won}
var history: Array = []
## Points toward the next unlock.
var points: int = 0
## How many track entries are bought.
var bought: int = 0
## The highest challenge tier opened (0 until the first win), and the one the
## next run uses.
var tier: int = 0
var chosen_tier: int = 0
var win_rewards: Array = []
## Wins: {codename, class, role, level, tier, minutes, twists}
var hall_of_fame: Array = []


func _init() -> void:
	unlocked.assign(ClassKits.STARTING)


# --- The track ----------------------------------------------------------------------

## The unlock track in order: {id, name, kind, description, grant, cost}.
static func track() -> Array:
	var c := func(class_id: String) -> Dictionary:
		var kit := ClassKits.kit(class_id)
		return {"name": "Recruit: " + str(kit.get("name", class_id)), "kind": "class", "grant": "unlock_" + class_id,
			"description": "Unlocks the %s class: %s" % [str(kit.get("name", class_id)), str(kit.get("fantasy", ""))]}
	var b := func(id: String) -> Dictionary:
		return {"name": "Standing order: " + Behaviours.name_of(id).trim_prefix("When: ").trim_prefix("Tactic: ").trim_prefix("Habit: "),
			"kind": "behaviour", "grant": "behaviour_" + id,
			"description": "Every agent starts knowing it. " + Behaviours.description(id)}
	var kit := {"name": "Starting kit", "kind": "starting_kit", "grant": "starting_kit",
		"description": "Every new agent starts with a Field-grade item."}
	var rule := {"name": "Standing orders", "kind": "rule_slot", "grant": "extra_rule",
		"description": "One more behaviour rule slot (up to 6)."}
	var health := {"name": "Conditioning", "kind": "stat", "grant": "health_bonus",
		"description": "+3% maximum health for every agent (stat bonuses cap at +15% in total)."}
	var power := {"name": "Sharper training", "kind": "stat", "grant": "power_bonus",
		"description": "+3% power for every agent (stat bonuses cap at +15% in total)."}
	var entries: Array = [
		kit, c.call("diplomat"), b.call("boss_health_below"), rule,
		{"name": "Medic's pouch", "kind": "starting_kit", "grant": "starting_potions",
			"description": "Every new agent starts with %d Health Potions." % POUCH_POTIONS},
		c.call("tracker"), health,
		{"name": "Deeper pockets", "kind": "consumable_slot", "grant": "consumable_slot",
			"description": "One more consumable slot for every agent."},
		b.call("focus_healer"), c.call("quartermaster"),
		{"name": "Field experience", "kind": "talent", "grant": "extra_talent",
			"description": "Every new agent starts with one extra talent point."},
		power, b.call("enemy_targets_me"), c.call("chemist"), rule.duplicate(),
		{"name": "Better tailoring", "kind": "stat", "grant": "armor_bonus",
			"description": "+3% armor for every agent (stat bonuses cap at +15% in total)."},
		b.call("ally_targeted_by_caster"), c.call("blackmailer"),
		{"name": "Old tricks", "kind": "skill", "grant": "free_skill",
			"description": "Every new agent starts with a choice of one extra skill."},
		b.call("opening_move"), health.duplicate(), b.call("protect_healer"), c.call("chameleon"), power.duplicate(), kit.duplicate(),
	]
	for i in entries.size():
		entries[i] = (entries[i] as Dictionary).duplicate()
		entries[i]["id"] = "t%02d" % (i + 1)
		entries[i]["cost"] = mini(FIRST_COST + COST_STEP * i, MAX_COST)
	return entries


## The next unlock on the track, or {} when it's all bought.
func next_unlock() -> Dictionary:
	var t := track()
	return t[bought] if bought < t.size() else {}


func points_needed() -> int:
	var n := next_unlock()
	return maxi(int(n.get("cost", 0)) - points, 0)


## Adds points and buys every unlock they reach, in order; the rest carries
## over. Returns the unlocks bought.
func add_points(amount: int) -> Array:
	points += amount
	var gained: Array = []
	while not next_unlock().is_empty() and points >= int(next_unlock()["cost"]):
		var entry := next_unlock()
		points -= int(entry["cost"])
		take(str(entry["grant"]))
		bought += 1
		gained.append(entry)
	return gained


## Grants one upgrade: a class unlock ("unlock_<class>") or one more of an
## upgrade the track (or an older save) counts.
func take(upgrade_id: String) -> bool:
	if upgrade_id.begins_with("unlock_"):
		var class_id := upgrade_id.trim_prefix("unlock_")
		if unlocked.has(class_id) or not _kit_exists(class_id):
			return false
		unlocked.append(class_id)
	upgrades[upgrade_id] = times_taken(upgrade_id) + 1
	return true


func times_taken(upgrade_id: String) -> int:
	return int(upgrades.get(upgrade_id, 0))


func stat_bonus_total() -> float:
	var raw := STAT_BONUS_STEP * (times_taken("health_bonus") + times_taken("power_bonus") + times_taken("armor_bonus"))
	return minf(raw, STAT_BONUS_CAP)


# --- The end of a run -------------------------------------------------------------------

## Counts a finished run once: history, points (and the unlocks they buy),
## and for a win the next challenge tier, a win-only reward and a hall-of-fame
## entry. Returns {points, unlocked: [entries], win_reward, tier}.
func finish_run(run: RunState, real_minutes: float) -> Dictionary:
	var result := {"points": 0, "unlocked": [], "win_reward": "", "tier": tier}
	if run.legacy_recorded:
		return result
	run.legacy_recorded = true
	record(run, real_minutes)
	result["points"] = run.legacy_points()
	result["unlocked"] = add_points(int(result["points"]))
	if run.phase == RunState.Phase.WON:
		tier = maxi(tier, run.tier + 1)
		chosen_tier = tier
		result["tier"] = tier
		var open: Array = WIN_REWARDS.keys().filter(func(k): return not win_rewards.has(k))
		if not open.is_empty():
			var reward := str(open[absi(hash([run.rng_seed, "win"])) % open.size()])
			win_rewards.append(reward)
			result["win_reward"] = reward
		hall_of_fame.append({"codename": run.codename, "class": run.player.class_id, "role": run.player.role,
			"level": run.player.level, "tier": run.tier, "minutes": snappedf(real_minutes, 0.1), "twists": run.twists()})
	return result


# --- Applying it to a new agent -----------------------------------------------------

## Gives a freshly recruited agent its legacy: talent points, rule and
## consumable slots, a skill choice, starting behaviours, items and
## consumables, win rewards, and the stat bonuses (never over +15%).
func apply_to(p: AgentProgress, rng_seed: int) -> void:
	p.talent_points += times_taken("extra_talent")
	p.rule_slots = mini(AgentProgress.DEFAULT_RULE_SLOTS + times_taken("extra_rule"), AgentProgress.MAX_RULE_SLOTS)
	p.consumable_slots = AgentProgress.CONSUMABLE_SLOTS + times_taken("consumable_slot") + (1 if win_rewards.has("big_satchel") else 0)
	for i in times_taken("free_skill"):
		p.grant_skill_offer()
	for key in upgrades:
		if str(key).begins_with("behaviour_"):
			p.learn_behaviour(str(key).trim_prefix("behaviour_"))
	if win_rewards.has("black_book"):
		for id in Behaviours.CONDITIONS:
			p.learn_behaviour(str(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for i in times_taken("starting_kit"):
		_give(p, Items.generate(rng, 1, "field"))
	if win_rewards.has("admiral_signet"):
		for item in Bosses.drop(Bosses.FINAL, rng, 1).slice(0, 1):
			_give(p, item)
	for i in POUCH_POTIONS * times_taken("starting_potions"):
		if p.add_consumable("health_potion"):
			p.add_ready_rule(Behaviours.ready_rule("health_potion"))
	var mods: Array = []
	var left := roundi(STAT_BONUS_CAP / STAT_BONUS_STEP)
	for pair in [["health_bonus", "max_health"], ["power_bonus", "power"], ["armor_bonus", "armor"]]:
		var n := mini(times_taken(str(pair[0])), left)
		left -= n
		if n > 0:
			mods.append({"stat": pair[1], "mul": 1.0 + STAT_BONUS_STEP * n})
	p.legacy_mods = mods


func _give(p: AgentProgress, item: Dictionary) -> void:
	p.pick_up(item)
	if p.upgrade_score(item) > 0.0:
		p.equip(str(item["id"]))


func record(run: RunState, real_minutes: float) -> void:
	history.append({
		"codename": run.codename, "class": run.player.class_id, "level": run.player.level,
		"operation": run.operation, "heat": run.heat, "missions": run.missions_won,
		"fights": run.fights_won, "minutes": snappedf(real_minutes, 0.1),
		"cause": "Won: defeated the Syndicate's head" if run.phase == RunState.Phase.WON else str(run.death.get("cause", "")),
		"where": str(run.victory.get("where", run.death.get("where", ""))),
		"won": run.phase == RunState.Phase.WON, "tier": run.tier,
	})
	while history.size() > MAX_HISTORY:
		history.pop_front()


# --- Saving -------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": 2, "unlocked": unlocked.duplicate(), "upgrades": upgrades.duplicate(), "history": history.duplicate(true),
		"points": points, "bought": bought, "tier": tier, "chosen_tier": chosen_tier,
		"win_rewards": win_rewards.duplicate(), "hall_of_fame": hall_of_fame.duplicate(true)}


static func from_dict(d: Dictionary) -> Legacy:
	var l := Legacy.new()
	for class_id in d.get("unlocked", []):
		if not l.unlocked.has(str(class_id)):
			l.unlocked.append(str(class_id))
	for key in d.get("upgrades", {}):
		l.upgrades[key] = int(d["upgrades"][key])
	l.history = (d.get("history", []) as Array).duplicate(true)
	l.points = int(d.get("points", 0))
	l.bought = int(d.get("bought", 0))
	l.tier = int(d.get("tier", 0))
	l.chosen_tier = clampi(int(d.get("chosen_tier", l.tier)), 0, l.tier)
	l.win_rewards = (d.get("win_rewards", []) as Array).duplicate()
	l.hall_of_fame = (d.get("hall_of_fame", []) as Array).duplicate(true)
	return l


func save(path: String = "") -> bool:
	var file := FileAccess.open(path if path != "" else current_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	return true


## The saved legacy, or a fresh one.
static func load_or_new(path: String = "") -> Legacy:
	var p := path if path != "" else current_path
	if not FileAccess.file_exists(p):
		return Legacy.new()
	var file := FileAccess.open(p, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	return Legacy.from_dict(parsed) if parsed is Dictionary else Legacy.new()


static func clear(path: String = "") -> void:
	var p := path if path != "" else current_path
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func _kit_exists(class_id: String) -> bool:
	return FileAccess.file_exists("res://data/classes/%s.json" % class_id)
