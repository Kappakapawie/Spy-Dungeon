extends GutTest
## Spec 003, ticket 09: the cinematic director turns fight events into short
## beats (combo kills, signature hits, clutch saves, boss kills), at most one
## ordinary beat per 8 s of fight time; special beats break through, never
## closer than 3 s. It reads events only.

const UNITS := {
	"A": {"team": "agents", "max_health": 1000.0, "signatures": ["kill_shot"]},
	"B": {"team": "agents", "max_health": 1000.0, "signatures": []},
	"H": {"team": "agents", "max_health": 1000.0, "signatures": []},
	"E1": {"team": "enemies", "max_health": 500.0, "boss": false},
	"E2": {"team": "enemies", "max_health": 500.0, "boss": false},
	"E3": {"team": "enemies", "max_health": 500.0, "boss": false},
	"BOSS": {"team": "enemies", "max_health": 9000.0, "boss": true},
}


func _at(seconds: float, type: String, data: Dictionary) -> Dictionary:
	var e := data.duplicate()
	e["type"] = type
	e["tick"] = roundi(seconds * Encounter.TICKS_PER_SECOND)
	return e


## A kill the way the encounter emits it: the hit, the defeat, then the combo.
func _combo_kill(seconds: float, payoff: String, setup: String, target: String) -> Array:
	return [_at(seconds, "damage", {"source": payoff, "target": target, "ability": "cash", "amount": 600.0}),
		_at(seconds, "defeated", {"source": payoff, "target": target}),
		_at(seconds, "combo", {"source": payoff, "setup": setup, "target": target, "opening": "marked", "ability": "cash"})]


func _save(seconds: float, healer: String, target: String) -> Dictionary:
	return _at(seconds, "heal", {"source": healer, "target": target, "ability": "mend", "amount": 300.0, "before": 60.0})


func _signature(seconds: float, target: String, kill: bool) -> Array:
	var events := [_at(seconds, "ability_used", {"source": "A", "ability": "kill_shot", "target": target}),
		_at(seconds, "damage", {"source": "A", "target": target, "ability": "kill_shot", "amount": 400.0})]
	if kill:
		events.append(_at(seconds, "defeated", {"source": "A", "target": target}))
	return events


func _kinds(beats: Array) -> Array:
	return beats.map(func(b): return str(b["kind"]))


func test_it_picks_the_right_beats() -> void:
	var events: Array = []
	events += _combo_kill(1.0, "A", "B", "E1")
	events.append(_save(10.0, "H", "B"))
	events += _signature(20.0, "E2", false)
	events.append(_at(30.0, "defeated", {"source": "B", "target": "BOSS"}))
	var beats := CinematicDirector.beats_for(events, UNITS)
	assert_eq(_kinds(beats), ["combo_kill", "save", "signature", "boss_kill"])
	assert_true(bool(beats[0]["special"]), "a two-agent combo kill is special")
	assert_false(bool(beats[1]["special"]))
	assert_true(bool(beats[3]["special"]))


func test_ordinary_moments_are_not_beats() -> void:
	var events := [_at(1.0, "damage", {"source": "A", "target": "E1", "ability": "jab", "amount": 300.0, "crit": true}),
		_at(2.0, "defeated", {"source": "A", "target": "E1"}),
		_at(3.0, "heal", {"source": "H", "target": "B", "ability": "mend", "amount": 300.0, "before": 400.0})]
	assert_eq(CinematicDirector.beats_for(events, UNITS).size(), 0, "a crit, a plain kill and a top-up")


func test_a_combo_kill_shows_both_agents() -> void:
	var beats := CinematicDirector.beats_for(_combo_kill(1.0, "A", "B", "E1"), UNITS)
	assert_eq(beats[0]["agents"], ["A", "B"], "payoff and setup side by side")
	assert_eq(str(beats[0]["target"]), "E1")


func test_a_combo_kill_by_one_agent_is_an_ordinary_beat() -> void:
	var beats := CinematicDirector.beats_for(_combo_kill(1.0, "A", "A", "E1"), UNITS)
	assert_eq(_kinds(beats), ["combo_kill"])
	assert_false(bool(beats[0]["special"]))
	assert_eq(beats[0]["agents"], ["A"])


func test_a_shield_on_someone_below_10_percent_is_a_save() -> void:
	var shield := _at(1.0, "effect_applied", {"source": "H", "target": "B", "effect": "field_shield", "absorb": true, "health": 0.05})
	var late := _at(10.0, "effect_applied", {"source": "H", "target": "B", "effect": "field_shield", "absorb": true, "health": 0.5})
	assert_eq(_kinds(CinematicDirector.beats_for([shield, late], UNITS)), ["save"])


func test_the_cooldown_holds_ordinary_beats_to_one_per_8_seconds() -> void:
	var events := [_save(1.0, "H", "A"), _save(4.0, "H", "B"), _save(8.5, "H", "A"), _save(9.5, "H", "B")]
	var beats := CinematicDirector.beats_for(events, UNITS)
	assert_eq(beats.size(), 2, "at 1 s and 9.5 s")
	assert_almost_eq(float(beats[1]["tick"]) / Encounter.TICKS_PER_SECOND, 9.5, 0.01)


func test_special_beats_break_through_but_never_closer_than_3_seconds() -> void:
	var events: Array = [_save(1.0, "H", "A")]
	events += _combo_kill(2.0, "A", "B", "E1")
	events += _combo_kill(3.5, "A", "B", "E2")
	events.append(_at(6.0, "defeated", {"source": "B", "target": "BOSS"}))
	var beats := CinematicDirector.beats_for(events, UNITS)
	assert_eq(_kinds(beats), ["save", "boss_kill"], "the combo kills at 2 s and 3.5 s were within 3 s of a beat")
	events = [_save(1.0, "H", "A")]
	events += _combo_kill(4.0, "A", "B", "E1")
	assert_eq(_kinds(CinematicDirector.beats_for(events, UNITS)), ["save", "combo_kill"], "3 s later breaks through")


func test_a_signature_kill_upgrades_the_signature_beat() -> void:
	var beats := CinematicDirector.beats_for(_signature(1.0, "E1", true), UNITS)
	assert_eq(_kinds(beats), ["signature_kill"])
	assert_true(bool(beats[0]["special"]))


func test_beats_last_1_to_2_seconds_and_the_share_is_reported() -> void:
	var events: Array = _combo_kill(1.0, "A", "B", "E1")
	events.append(_save(20.0, "H", "A"))
	var beats := CinematicDirector.beats_for(events, UNITS)
	for b in beats:
		assert_between(float(b["seconds"]), 1.0, 2.0)
	var watch := CinematicDirector.watch(beats, 60.0, 2.0)
	var beat_seconds := float(beats[0]["seconds"]) + float(beats[1]["seconds"])
	assert_almost_eq(float(watch["beat_seconds"]), beat_seconds, 0.001)
	assert_almost_eq(float(watch["real_seconds"]), 30.0 + beat_seconds * (1.0 - CinematicDirector.SLOW), 0.001,
		"the fight runs slow during a beat, so it adds time")
	assert_almost_eq(float(watch["share"]), beat_seconds / float(watch["real_seconds"]), 0.001)


func test_it_reads_a_real_encounter() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	enc.run(300.0)
	var director := CinematicDirector.from_encounter(enc)
	var beats: Array = []
	for e in enc.events:
		var beat := director.feed(e)
		if bool(beat.get("replaces", false)):
			beats[-1] = beat
		elif not beat.is_empty():
			beats.append(beat)
	assert_eq(beats.size(), director.beats.size())
	for b in beats:
		assert_true(b.has("kind") and b.has("agents") and b.has("seconds"))
