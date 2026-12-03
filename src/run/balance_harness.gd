class_name BalanceHarness
extends RefCounted
## Plays whole runs headless with autopilot choices and reports how far they
## get and how long they take (ticket 12's tool, used early to tune ticket 08).

## Seconds a player spends on screens between fights (reports, choices).
const SCREEN_SECONDS_PER_FIGHT := 12.0
## Seconds on the briefing and debrief per mission.
const SCREEN_SECONDS_PER_MISSION := 40.0
## The default watching speed.
const WATCH_SPEED := 2.0


static func simulate_run(class_id: String, role: String, run_seed: int, max_fights: int = 80) -> Dictionary:
	var run := RunState.start(class_id, role, run_seed)
	var fights := 0
	while run.phase != RunState.Phase.DEAD and fights < max_fights:
		if run.phase == RunState.Phase.BRIEFING:
			run.begin_mission()
		var enc := Encounter.new(run.next_fight_setup(), run.fight_seed())
		enc.run(300.0)
		run.resolve_fight(enc)
		fights += 1
		Autopilot.choose(run.player)
	var real_minutes := (run.game_seconds / WATCH_SPEED + fights * SCREEN_SECONDS_PER_FIGHT
		+ (run.missions_won + 1) * SCREEN_SECONDS_PER_MISSION) / 60.0
	return {
		"dead": run.phase == RunState.Phase.DEAD, "fights": fights, "fights_won": run.fights_won,
		"missions_won": run.missions_won, "operation": run.operation, "heat": run.heat,
		"level": run.player.level, "game_seconds": run.game_seconds, "real_minutes": real_minutes,
		"where": str(run.death.get("where", "")),
	}
