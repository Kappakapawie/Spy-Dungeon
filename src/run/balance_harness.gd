class_name BalanceHarness
extends RefCounted
## Plays whole runs headless with autopilot choices and reports how far they
## get and how long they take (ticket 12's tool, used early to tune ticket 08).

## Seconds a player spends on screens between fights (reports, choices).
const SCREEN_SECONDS_PER_FIGHT := 12.0
## Seconds on the briefing, map and debrief per fight node.
const SCREEN_SECONDS_PER_MISSION := 40.0
## A typical route through an operation map: about five trash fights and one
## elite before the boss (used to level the team for boss_fight).
const ROUTE_TRASH_FIGHTS := 5
const ROUTE_ELITES := 1
## Seconds on a loot screen, where the team rolls on a node's drops (spec 005).
const LOOT_SECONDS := 15.0
## The default watching speed.
const WATCH_SPEED := 2.0


static func simulate_run(class_id: String, role: String, run_seed: int, max_fights: int = 80) -> Dictionary:
	var run := RunState.start(class_id, role, run_seed)
	var fights := 0
	var trash_seconds := 0.0
	var trash_fights := 0
	var elite_seconds := 0.0
	var elite_fights := 0
	var boss_seconds := {}
	var boss_fights := {}
	# The operation of the first agent lost for good (the player or a teammate).
	var first_loss := 0
	var combos := 0
	var beat_seconds := 0.0
	var beat_extra := 0.0
	var beats := 0
	# Per agent id: {class, tricks, behaviours, damage {ability: amount}, heal {ability: amount}}.
	var agents := {}
	var loot_screens := 0
	while run.phase != RunState.Phase.DEAD and run.phase != RunState.Phase.WON and fights < max_fights:
		# The team rolls on what dropped before the next choice (spec 005).
		if run.phase != RunState.Phase.MISSION and Autopilot.roll_drops(run) > 0:
			loot_screens += 1
		if run.phase == RunState.Phase.BRIEFING:
			run.begin_operation()
			continue
		if run.phase == RunState.Phase.MAP:
			if not Autopilot.travel(run):
				break
			continue
		var boss := run.boss_id() if run.is_boss_fight() else ""
		var elite := run.node_type() == "elite"
		var setup := run.next_fight_setup()
		var enc := Encounter.new(setup, run.fight_seed())
		enc.run(300.0)
		# Watching time includes the cinematic beats, which slow the fight.
		var watch := watch_fight(enc)
		_tally_pieces(agents, setup, watch["reading"])
		var watched := float(watch["real_seconds"])
		beat_seconds += float(watch["beat_seconds"])
		beat_extra += watched - enc.time() / WATCH_SPEED
		beats += int(watch["beats"])
		if elite:
			elite_seconds += watched
			elite_fights += 1
		elif boss == "":
			trash_seconds += watched
			trash_fights += 1
		else:
			boss_seconds[boss] = float(boss_seconds.get(boss, 0.0)) + watched
			boss_fights[boss] = int(boss_fights.get(boss, 0)) + 1
		var op_before := run.operation
		combos += enc.events_of_type("combo").size()
		run.resolve_fight(enc)
		if first_loss == 0 and (run.phase == RunState.Phase.DEAD or not run.fallen_teammates.is_empty()):
			first_loss = op_before
		fights += 1
		Autopilot.choose(run.player, run.team_classes())
	var real_minutes := (run.game_seconds / WATCH_SPEED + beat_extra
		+ fights * (SCREEN_SECONDS_PER_FIGHT + CinematicDirector.BURST_IN_SECONDS)
		+ (run.missions_won + 1) * SCREEN_SECONDS_PER_MISSION + loot_screens * LOOT_SECONDS) / 60.0
	var player_gear := 0
	for r in run.roll_log:
		if str(r["winner"]) == RunState.PLAYER_ID:
			player_gear += 1
	var boss_average := {}
	for id in boss_seconds:
		boss_average[id] = float(boss_seconds[id]) / int(boss_fights[id])
	return {
		# Average real seconds of watching at the default speed.
		"trash_watch_seconds": trash_seconds / maxi(trash_fights, 1), "trash_fights": trash_fights,
		"elite_watch_seconds": elite_seconds / maxi(elite_fights, 1), "elite_fights": elite_fights,
		"boss_watch_seconds": boss_average,
		"dead": run.phase == RunState.Phase.DEAD, "won": run.phase == RunState.Phase.WON, "fights": fights, "fights_won": run.fights_won,
		"missions_won": run.missions_won, "operation": run.operation, "heat": run.heat,
		"level": run.player.level, "game_seconds": run.game_seconds, "real_minutes": real_minutes,
		"where": str(run.death.get("where", "")), "legacy_points": run.legacy_points(),
		"first_loss_operation": first_loss, "combos": combos, "teammates_lost": run.fallen_teammates.size(),
		"agents": agents, "beat_seconds": beat_seconds, "beats": beats,
		"watch_seconds": run.game_seconds / WATCH_SPEED + beat_extra,
		# Gear the team rolled on and how much of it the player won (spec 005).
		"gear_rolled": run.roll_log.size(), "player_gear": player_gear,
	}


## One fight's watching time at the default speed with its cinematic beats:
## {real_seconds, beat_seconds, share, beats, reading (the fight read whole)}.
static func watch_fight(enc: Encounter) -> Dictionary:
	var director := CinematicDirector.from_encounter(enc)
	for e in enc.events:
		director.feed(e)
	var watch := CinematicDirector.watch(director.beats, enc.time(), WATCH_SPEED)
	watch["beats"] = director.beats.size()
	watch["reading"] = director.reading
	return watch


## Adds one fight's agents and their damage and healing by ability to the tally.
static func _tally_pieces(agents: Dictionary, setup: Dictionary, reading: FightReading) -> void:
	for unit in setup["units"]:
		if str(unit.get("team", "")) != "agents":
			continue
		var id := str(unit["id"])
		if not agents.has(id):
			agents[id] = {"class": str(unit.get("class", "")), "tricks": [], "behaviours": [], "damage": {}, "heal": {}}
		var pieces: Dictionary = unit.get("pieces", {})
		for key in ["tricks", "behaviours"]:
			for piece in pieces.get(key, []):
				if not (agents[id][key] as Array).has(piece):
					agents[id][key].append(piece)
	# The reading credits pets' work to their owner.
	for id in agents:
		var done := reading.by_ability(str(id))
		for kind in ["damage", "heal"]:
			var by: Dictionary = agents[id][kind]
			for ability in done[kind]:
				by[ability] = float(by.get(ability, 0.0)) + float(done[kind][ability])


## One boss fight as a run would meet it: the team levelled with the
## experience a run has earned by then (three kills a trash pack, bosses on
## top), autopilot choices, fresh health. Returns {seconds (watching), won}.
## Used to pace bosses even when runs die before reaching them.
static func boss_fight(boss_id: String, run_seed: int, class_id: String = "infiltrator", role: String = "dps") -> Dictionary:
	var run := RunState.start(class_id, role, run_seed)
	var lair_index := 0
	var boss_slot := 0
	for i in Missions.lairs().size():
		var bosses: Array = Missions.lairs()[i]["bosses"]
		if bosses.has(boss_id):
			lair_index = i
			boss_slot = bosses.find(boss_id)
	var route_xp := ROUTE_TRASH_FIGHTS * 3 * RunState.TRASH_XP + roundi(ROUTE_ELITES * 4 * RunState.TRASH_XP * RunState.ELITE_XP)
	var xp := 0
	for i in lair_index:
		xp += route_xp + (Missions.lairs()[i]["bosses"] as Array).size() * (RunState.TRASH_XP + RunState.BOSS_XP)
	xp += route_xp + boss_slot * (RunState.TRASH_XP + RunState.BOSS_XP)
	run.player.gain_xp(xp)
	Autopilot.choose(run.player)
	run.operation = lair_index + 1
	run.heat = lair_index
	run.begin_operation()
	run.enter_node("boss")
	run.fight_index = boss_slot
	var enc := Encounter.new(run.next_fight_setup(), run.fight_seed())
	enc.run(400.0)
	return {"seconds": float(watch_fight(enc)["real_seconds"]), "won": enc.outcome == Encounter.Outcome.VICTORY,
		"downs": enc.events_of_type("downed").size(), "level": run.player.level}


## The builds the guard rails play: one per starting role.
const BUILDS := [["enforcer", "tank"], ["confessor", "healer"], ["infiltrator", "dps"]]


## Whole uncapped runs for every build and seed, summed up (spec 002, ticket
## 07): {runs, trash_watch_seconds (per trash fight over all runs),
## average_minutes, longest_minutes, unfinished, win_rate, wins,
## deaths_by_operation, early_losses (runs that lost an agent for good
## before operation 3), average_operation, lines (one per run)}.
static func run_report(seeds: Array, builds: Array = BUILDS, max_fights: int = 200) -> Dictionary:
	var runs := 0
	var trash_seconds := 0.0
	var trash_fights := 0
	var minutes := 0.0
	var longest := 0.0
	var unfinished := 0
	var wins := 0
	var early := 0
	var operations := 0
	var deaths := {}
	var lines: Array = []
	var piece_runs: Array = []
	var beat_seconds := 0.0
	var watch_seconds := 0.0
	var beats := 0
	var combos := 0
	var fights := 0
	var gear_rolled := 0
	var player_gear := 0
	for build in builds:
		for s in seeds:
			var r := simulate_run(str(build[0]), str(build[1]), int(s), max_fights)
			runs += 1
			piece_runs.append({"won": bool(r["won"]), "agents": r["agents"]})
			beat_seconds += float(r["beat_seconds"])
			watch_seconds += float(r["watch_seconds"])
			beats += int(r["beats"])
			combos += int(r["combos"])
			fights += int(r["fights"])
			gear_rolled += int(r["gear_rolled"])
			player_gear += int(r["player_gear"])
			trash_seconds += float(r["trash_watch_seconds"]) * int(r["trash_fights"])
			trash_fights += int(r["trash_fights"])
			minutes += float(r["real_minutes"])
			longest = maxf(longest, float(r["real_minutes"]))
			operations += int(r["operation"])
			if bool(r["won"]):
				wins += 1
			elif bool(r["dead"]):
				deaths[int(r["operation"])] = int(deaths.get(int(r["operation"]), 0)) + 1
			else:
				unfinished += 1
			var lost := int(r["first_loss_operation"])
			if lost > 0 and lost < RunState.OPERATIONS:
				early += 1
			var ending := "won" if bool(r["won"]) else ("died in operation %d" % int(r["operation"]) if bool(r["dead"]) else "unfinished")
			lines.append("%s %s seed %d: %s, %.1f minutes, %d fights" % [build[0], build[1], s, ending, float(r["real_minutes"]), int(r["fights"])])
	return {"runs": runs, "trash_watch_seconds": trash_seconds / maxi(trash_fights, 1),
		"average_minutes": minutes / maxi(runs, 1), "longest_minutes": longest, "unfinished": unfinished,
		"wins": wins, "win_rate": float(wins) / maxi(runs, 1), "deaths_by_operation": deaths,
		"early_losses": early, "average_operation": float(operations) / maxi(runs, 1), "lines": lines,
		"combos_per_fight": float(combos) / maxi(fights, 1), "pieces": piece_report(piece_runs),
		# The share of watching time spent in cinematic beats (ticket 09).
		"cinematic_share": beat_seconds / maxf(watch_seconds, 0.001), "beats_per_fight": float(beats) / maxi(fights, 1),
		# The player's share of the gear the team rolled on (spec 005).
		"player_gear_share": float(player_gear) / maxi(gear_rolled, 1), "gear_per_run": float(gear_rolled) / maxi(runs, 1)}


## A piece is flagged when it shows up in at least this many runs and...
const FLAG_MIN_RUNS := 4
## ...wins this much more often than the average run (17lands' "win rate when
## present" against the field)...
const FLAG_WIN_LIFT := 0.25
## ...or one skill does more than this share of its class's damage or healing
## (in Warcraft Logs breakdowns a spec's top ability is usually 20-35%).
const FLAG_SHARE := 0.4


## Which pieces appear in winning runs (spec 003, ticket 10). Takes
## [{won, agents: {id: {class, tricks, behaviours, damage, heal}}}] and returns
## {runs, win_rate, classes: {class: {skills, tricks, behaviours}}, flags}.
## Skills carry {runs, wins, win_rate, damage, heal, damage_share, heal_share}
## (shares of the class's own damage and healing over all runs); tricks and
## behaviours carry {runs, wins, win_rate, team_share} (the carrier's average
## share of its team's damage plus healing). Flags name pieces that win far
## more than the average or do most of a class's work: counter ideas, not nerfs.
static func piece_report(runs: Array, min_runs: int = FLAG_MIN_RUNS) -> Dictionary:
	var wins := 0
	var classes := {}
	var class_totals := {}
	for run in runs:
		var won := bool(run["won"])
		if won:
			wins += 1
		var team_total := 0.0
		for id in run["agents"]:
			team_total += _sum(run["agents"][id]["damage"]) + _sum(run["agents"][id]["heal"])
		var seen := {}
		for id in run["agents"]:
			var a: Dictionary = run["agents"][id]
			var class_id := str(a["class"])
			if not classes.has(class_id):
				classes[class_id] = {"skills": {}, "tricks": {}, "behaviours": {}}
				class_totals[class_id] = {"damage": 0.0, "heal": 0.0}
			for kind in ["damage", "heal"]:
				for ability in a[kind]:
					var row: Dictionary = _row(classes[class_id]["skills"], str(ability))
					row[kind] = float(row.get(kind, 0.0)) + float(a[kind][ability])
					class_totals[class_id][kind] += float(a[kind][ability])
					_count(row, seen, class_id + "/skill/" + str(ability), won)
			var share := (_sum(a["damage"]) + _sum(a["heal"])) / maxf(team_total, 1.0)
			for key in ["tricks", "behaviours"]:
				for piece in a[key]:
					var row: Dictionary = _row(classes[class_id][key], str(piece))
					var tag: String = class_id + "/" + key + "/" + str(piece)
					if not seen.has(tag):
						row["share_sum"] = float(row.get("share_sum", 0.0)) + share
					_count(row, seen, tag, won)
	var base := float(wins) / maxi(runs.size(), 1)
	var flags: Array = []
	for class_id in classes:
		for key in ["skills", "tricks", "behaviours"]:
			for piece in classes[class_id][key]:
				var row: Dictionary = classes[class_id][key][piece]
				row["win_rate"] = float(row["wins"]) / maxi(int(row["runs"]), 1)
				if key == "skills":
					row["damage_share"] = float(row.get("damage", 0.0)) / maxf(class_totals[class_id]["damage"], 1.0)
					row["heal_share"] = float(row.get("heal", 0.0)) / maxf(class_totals[class_id]["heal"], 1.0)
				else:
					row["team_share"] = float(row["share_sum"]) / maxi(int(row["runs"]), 1)
				if int(row["runs"]) < min_runs:
					continue
				var why := ""
				if float(row["win_rate"]) - base >= FLAG_WIN_LIFT:
					why = "wins %d%% of %d runs against %d%% for all runs" % [roundi(100.0 * float(row["win_rate"])), row["runs"], roundi(100.0 * base)]
				elif key == "skills" and maxf(float(row["damage_share"]), float(row["heal_share"])) > FLAG_SHARE:
					why = "does %d%% of the %s's %s" % [roundi(100.0 * maxf(float(row["damage_share"]), float(row["heal_share"]))),
						class_id, "damage" if float(row["damage_share"]) >= float(row["heal_share"]) else "healing"]
				if why != "":
					flags.append({"class": class_id, "kind": key, "piece": str(piece), "why": why})
	return {"runs": runs.size(), "win_rate": base, "classes": classes, "flags": flags}


static func _sum(by: Dictionary) -> float:
	var total := 0.0
	for k in by:
		total += float(by[k])
	return total


static func _row(table: Dictionary, id: String) -> Dictionary:
	if not table.has(id):
		table[id] = {"runs": 0, "wins": 0}
	return table[id]


## Counts a run once per piece, however many agents or abilities carried it.
static func _count(row: Dictionary, seen: Dictionary, tag: String, won: bool) -> void:
	if seen.has(tag):
		return
	seen[tag] = true
	row["runs"] = int(row["runs"]) + 1
	if won:
		row["wins"] = int(row["wins"]) + 1


## The piece report as readable lines, for the test log.
static func report_lines(report: Dictionary) -> Array:
	var lines: Array = []
	for class_id in report["classes"]:
		var c: Dictionary = report["classes"][class_id]
		var skills: Array = c["skills"].keys()
		skills.sort_custom(func(a, b): return float(c["skills"][a]["damage_share"]) + float(c["skills"][a]["heal_share"]) > float(c["skills"][b]["damage_share"]) + float(c["skills"][b]["heal_share"]))
		var parts: Array = []
		for id in skills.slice(0, 6):
			var s: Dictionary = c["skills"][id]
			parts.append("%s %d%%dmg %d%%heal (%d/%d won)" % [id, roundi(100.0 * float(s["damage_share"])), roundi(100.0 * float(s["heal_share"])), s["wins"], s["runs"]])
		lines.append("%s skills: %s" % [class_id, ", ".join(parts)])
		for key in ["tricks", "behaviours"]:
			if c[key].is_empty():
				continue
			parts = []
			for id in c[key]:
				var t: Dictionary = c[key][id]
				parts.append("%s %d/%d won, %d%% of team" % [id, t["wins"], t["runs"], roundi(100.0 * float(t["team_share"]))])
			lines.append("%s %s: %s" % [class_id, key, ", ".join(parts)])
	for f in report["flags"]:
		lines.append("FLAG %s %s %s: %s" % [f["class"], f["kind"], f["piece"], f["why"]])
	return lines
