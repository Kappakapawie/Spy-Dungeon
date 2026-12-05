extends GutTest
## The fight reading: one pass over a fight's events that says what happened
## (saves, kills, combo kills, signature hits, big hits, interrupts, crowd
## control) and who gets the credit, pets counting for their owner. Every
## reader (key moments, cinematic beats, the fight report, the harness, the
## hunters' file) asks it instead of filtering raw events.

const UNITS := {
	"A": {"team": "agents", "max_health": 1000.0, "signatures": ["kill_shot"]},
	"H": {"team": "agents", "max_health": 1000.0},
	"E1": {"team": "enemies", "max_health": 500.0},
	"BOSS": {"team": "enemies", "max_health": 9000.0, "boss": true},
}


func _at(seconds: float, type: String, data: Dictionary) -> Dictionary:
	var e := data.duplicate()
	e["type"] = type
	e["tick"] = roundi(seconds * Encounter.TICKS_PER_SECOND)
	return e


func _kinds(r: FightReading) -> Array:
	return r.moments.map(func(m): return str(m["kind"]))


func test_a_save_means_the_same_everywhere_with_a_clutch_tier() -> void:
	var r := FightReading.from_events([
		_at(1.0, "heal", {"source": "H", "target": "A", "ability": "mend", "amount": 300.0, "before": 200.0}),
		_at(2.0, "heal", {"source": "H", "target": "A", "ability": "mend", "amount": 300.0, "before": 50.0}),
		_at(3.0, "heal", {"source": "H", "target": "A", "ability": "mend", "amount": 300.0, "before": 300.0}),
		_at(4.0, "effect_applied", {"source": "H", "target": "A", "effect": "shield", "name": "Shield", "absorb": true, "health": 0.08}),
		_at(5.0, "heal", {"source": "A", "target": "A", "ability": "bandage", "amount": 100.0, "before": 100.0})], UNITS)
	var saves := r.moments_of("save")
	assert_eq(saves.size(), 4, "below 25%: 20%, 5%, the 8% shield and a self-heal at 10%; 30% is not a save")
	assert_false(bool(saves[0]["clutch"]))
	assert_true(bool(saves[1]["clutch"]), "below 10% is a clutch save")
	assert_true(bool(saves[2]["clutch"]))
	assert_true(bool(saves[3]["self"]))
	assert_eq(FightReading.SAVE_BELOW, 0.25)
	assert_eq(FightReading.CLUTCH_BELOW, 0.1)


func test_pets_count_for_their_owner() -> void:
	var r := FightReading.from_events([
		_at(0.5, "summoned", {"source": "A", "target": "wolf_1", "name": "Wolf"}),
		_at(1.0, "damage", {"source": "wolf_1", "target": "E1", "ability": "bite", "amount": 40.0}),
		_at(1.0, "damage", {"source": "A", "target": "E1", "ability": "shot", "amount": 60.0}),
		_at(1.5, "damage", {"source": "E1", "target": "A", "ability": "punch", "amount": 30.0})], UNITS)
	assert_eq(r.owner_of("wolf_1"), "A")
	assert_almost_eq(float(r.damage_by_agent()["A"]), 100.0, 0.001, "the wolf's bite counts for A")
	assert_almost_eq(float(r.by_ability("A")["damage"]["bite"]), 40.0, 0.001)
	assert_false(r.damage_by_agent().has("E1"), "enemies get no credit")


func test_a_combo_kill_is_read_whichever_event_comes_first() -> void:
	var r := FightReading.from_events([
		_at(1.0, "damage", {"source": "A", "target": "E1", "ability": "cash", "amount": 600.0}),
		_at(1.0, "defeated", {"source": "A", "target": "E1"}),
		_at(1.0, "combo", {"source": "A", "setup": "H", "target": "E1", "opening": "marked", "ability": "cash"})], UNITS)
	var combo: Dictionary = r.moments_of("combo")[0]
	assert_true(bool(combo["kill"]), "the kill came first in the same moment")
	assert_eq(str(combo["setup"]), "H")
	assert_eq(r.moments_of("kill").size(), 1)


func test_signature_hits_kills_and_bosses() -> void:
	var r := FightReading.from_events([
		_at(1.0, "ability_used", {"source": "A", "ability": "kill_shot", "target": "E1"}),
		_at(1.0, "damage", {"source": "A", "target": "E1", "ability": "kill_shot", "amount": 500.0}),
		_at(1.0, "defeated", {"source": "A", "target": "E1"}),
		_at(9.0, "defeated", {"source": "H", "target": "BOSS"})], UNITS)
	assert_eq(_kinds(r).filter(func(k): return k == "signature").size(), 1)
	assert_eq(r.moments_of("signature_hit").size(), 1)
	var kills := r.moments_of("kill")
	assert_eq(str(kills[0]["signature_by"]), "A")
	assert_true(bool(kills[1]["boss"]))


func test_big_hits_crits_interrupts_and_crowd_control() -> void:
	var r := FightReading.from_events([
		_at(1.0, "damage", {"source": "A", "target": "E1", "ability": "shot", "amount": 100.0, "crit": true}),
		_at(2.0, "damage", {"source": "A", "target": "E1", "ability": "shot", "amount": 50.0, "crit": true}),
		_at(3.0, "interrupted", {"source": "H", "target": "E1", "ability": "fireball"}),
		_at(4.0, "effect_applied", {"source": "H", "target": "E1", "effect": "bashed", "name": "Bashed", "disables": true, "harmful": true}),
		_at(5.0, "effect_applied", {"source": "H", "target": "E1", "effect": "asleep", "name": "Asleep", "disables": true, "harmful": true})], UNITS)
	assert_eq(_kinds(r), ["big_hit", "crit", "interrupt", "control"], "20% of health is a big hit; an opening is not crowd control")
	assert_true(bool(r.moments[0]["crit"]))
	assert_eq(str(r.biggest("A", "damage")["ability"]), "shot")


func test_it_reads_a_real_fight_and_streams_the_same_as_a_whole_pass() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	enc.run(300.0)
	var whole := FightReading.read(enc)
	var streamed := FightReading.for_encounter(enc)
	var count := 0
	for e in enc.events:
		count += streamed.feed(e).size()
	assert_eq(count, whole.moments.size())
	assert_gt(whole.damage_by_agent().size(), 0)
