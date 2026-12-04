extends GutTest
## Spec 003, ticket 10: the harness reports which skills, tricks and
## behaviours appear in winning runs, their share of damage and healing, and
## combos per fight. Reports only; the guard rails stay in test_guard_rails.gd.


func _agent(class_id: String, damage: Dictionary, heal: Dictionary = {}, tricks: Array = [], behaviours: Array = []) -> Dictionary:
	return {"class": class_id, "damage": damage, "heal": heal, "tricks": tricks, "behaviours": behaviours}


func _runs() -> Array:
	# Four runs: the Kill Shot carrier wins twice of two, the other two lose.
	return [
		{"won": true, "agents": {"P": _agent("infiltrator", {"kill_shot": 800.0, "hemorrhage": 200.0}, {}, ["double_tap"], ["opening_move"])}},
		{"won": true, "agents": {"P": _agent("infiltrator", {"kill_shot": 600.0, "hemorrhage": 400.0}, {}, ["double_tap"])}},
		{"won": false, "agents": {"P": _agent("infiltrator", {"hemorrhage": 500.0, "attack": 500.0})}},
		{"won": false, "agents": {"P": _agent("infiltrator", {"hemorrhage": 500.0, "attack": 500.0}),
			"M": _agent("confessor", {}, {"mend": 900.0, "miracle": 100.0})}},
	]


func test_pieces_are_listed_per_class_with_win_appearance_and_share() -> void:
	var report := BalanceHarness.piece_report(_runs())
	var skills: Dictionary = report["classes"]["infiltrator"]["skills"]
	assert_eq(int(skills["kill_shot"]["runs"]), 2)
	assert_eq(int(skills["kill_shot"]["wins"]), 2)
	assert_almost_eq(float(skills["kill_shot"]["win_rate"]), 1.0, 0.001)
	assert_almost_eq(float(skills["kill_shot"]["damage_share"]), 1400.0 / 4000.0, 0.001, "of all Infiltrator damage")
	assert_eq(int(skills["hemorrhage"]["runs"]), 4)
	assert_almost_eq(float(skills["hemorrhage"]["win_rate"]), 0.5, 0.001)
	var heals: Dictionary = report["classes"]["confessor"]["skills"]
	assert_almost_eq(float(heals["mend"]["heal_share"]), 0.9, 0.001)


func test_tricks_and_behaviours_show_win_appearance_and_their_carriers_share() -> void:
	var report := BalanceHarness.piece_report(_runs())
	var inf: Dictionary = report["classes"]["infiltrator"]
	assert_eq(int(inf["tricks"]["double_tap"]["runs"]), 2)
	assert_almost_eq(float(inf["tricks"]["double_tap"]["win_rate"]), 1.0, 0.001)
	assert_almost_eq(float(inf["tricks"]["double_tap"]["team_share"]), 1.0, 0.001, "the carrier did all the work")
	assert_eq(int(inf["behaviours"]["opening_move"]["wins"]), 1)


func test_a_piece_that_carries_wins_is_flagged_for_a_counter() -> void:
	var report := BalanceHarness.piece_report(_runs(), 1)
	assert_almost_eq(float(report["win_rate"]), 0.5, 0.001)
	var flagged: Array = report["flags"].map(func(f): return str(f["piece"]))
	assert_has(flagged, "kill_shot", "wins 100% against a 50% baseline")
	assert_has(flagged, "mend", "90% of the Confessor's healing")
	assert_does_not_have(flagged, "attack", "loses more than the baseline")
	assert_does_not_have(flagged, "hemorrhage")
	for line in BalanceHarness.report_lines(report):
		assert_typeof(line, TYPE_STRING)


func test_a_real_run_reports_pieces_combos_and_the_cinematic_slot() -> void:
	var r := BalanceHarness.run_report([1], [["infiltrator", "dps"]])
	assert_true(r["pieces"]["classes"].has("infiltrator"))
	var skills: Dictionary = r["pieces"]["classes"]["infiltrator"]["skills"]
	assert_gt(skills.size(), 1)
	var total := 0.0
	for id in skills:
		total += float(skills[id]["damage_share"])
	assert_almost_eq(total, 1.0, 0.001)
	assert_true(r.has("combos_per_fight"))
	assert_true(r.has("cinematic_share"), "filled once ticket 09's director exists")
