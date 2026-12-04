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
## The default watching speed.
const WATCH_SPEED := 2.0


static func simulate_run(class_id: String, role: String, run_seed: int, max_fights: int = 80) -> Dictionary:
	var run := RunState.start(class_id, role, run_seed)
	var fights := 0
	var trash_seconds := 0.0
	var trash_fights := 0
	var boss_seconds := {}
	var boss_fights := {}
	while run.phase != RunState.Phase.DEAD and run.phase != RunState.Phase.WON and fights < max_fights:
		if run.phase == RunState.Phase.BRIEFING:
			run.begin_operation()
			continue
		if run.phase == RunState.Phase.MAP:
			if not Autopilot.travel(run):
				break
			continue
		var boss := run.boss_id() if run.is_boss_fight() else ""
		var enc := Encounter.new(run.next_fight_setup(), run.fight_seed())
		enc.run(300.0)
		var watched := enc.time() / WATCH_SPEED
		if boss == "":
			trash_seconds += watched
			trash_fights += 1
		else:
			boss_seconds[boss] = float(boss_seconds.get(boss, 0.0)) + watched
			boss_fights[boss] = int(boss_fights.get(boss, 0)) + 1
		run.resolve_fight(enc)
		fights += 1
		Autopilot.choose(run.player)
	var real_minutes := (run.game_seconds / WATCH_SPEED + fights * SCREEN_SECONDS_PER_FIGHT
		+ (run.missions_won + 1) * SCREEN_SECONDS_PER_MISSION) / 60.0
	var boss_average := {}
	for id in boss_seconds:
		boss_average[id] = float(boss_seconds[id]) / int(boss_fights[id])
	return {
		# Average real seconds of watching at the default speed.
		"trash_watch_seconds": trash_seconds / maxi(trash_fights, 1),
		"boss_watch_seconds": boss_average,
		"dead": run.phase == RunState.Phase.DEAD, "won": run.phase == RunState.Phase.WON, "fights": fights, "fights_won": run.fights_won,
		"missions_won": run.missions_won, "operation": run.operation, "heat": run.heat,
		"level": run.player.level, "game_seconds": run.game_seconds, "real_minutes": real_minutes,
		"where": str(run.death.get("where", "")), "legacy_points": run.legacy_points(),
	}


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
	return {"seconds": enc.time() / WATCH_SPEED, "won": enc.outcome == Encounter.Outcome.VICTORY,
		"downs": enc.events_of_type("downed").size(), "level": run.player.level}
