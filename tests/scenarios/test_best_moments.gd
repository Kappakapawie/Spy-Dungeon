extends GutTest
## Spec 003, ticket 09: the fight report names each agent's best moment (a
## combo, a save, an interrupt, crowd control or a signature hit), and the
## after-action panel shows it with portraits.


func _agent(id: String, abilities: Array, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": id, "name": id, "class": "enforcer", "team": "agents", "max_health": 1000.0, "abilities": abilities}
	d.merge(extra, true)
	return d


func _fight() -> Encounter:
	var mark := {"id": "mark", "name": "Mark", "effect": "none", "cooldown": 30.0, "reach": 30.0, "opens": "marked"}
	var cash := {"id": "cash", "name": "Cash In", "amount": 100.0, "reach": 30.0, "cooldown": 30.0,
		"exploits": "marked", "exploit": {"damage": 2.0}}
	var mend := {"id": "mend", "name": "Mend", "effect": "heal", "amount": 300.0, "reach": 30.0, "cooldown": 30.0}
	var bash := {"id": "bash", "name": "Bash", "effect": "none", "cooldown": 30.0, "reach": 30.0,
		"apply": {"id": "bashed", "name": "Bashed", "kind": "stun", "duration": 2.0}}
	var enc := Encounter.new({"units": [
		_agent("Setter", [mark]),
		_agent("Striker", [cash], {"x": 0.5, "rules_only": true, "rules": [{"when": "target_has_opening", "use": "cash", "label": "Cash in"}]}),
		_agent("Medic", [mend], {"rules_only": true, "rules": [{"when": "ally_health_below", "below": 0.5, "use": "mend", "label": "Mend"}]}),
		_agent("Hurt", [], {"health": 150.0, "x": -1.0}),
		_agent("Basher", [bash], {"x": 1.0}),
		{"id": "E", "name": "Thug", "team": "enemies", "max_health": 100000.0, "x": 2.0}]}, 1)
	enc.step_seconds(6.0)
	return enc


func test_each_agent_gets_their_best_moment() -> void:
	var best := FightReport.best_moments(_fight())
	assert_eq(str(best["Setter"]["kind"]), "setup")
	assert_string_contains(str(best["Setter"]["text"]), "Striker", "the setup credits who cashed it in")
	assert_eq(str(best["Striker"]["kind"]), "combo")
	assert_string_contains(str(best["Striker"]["text"]), "Cash In")
	assert_eq(str(best["Medic"]["kind"]), "save")
	assert_string_contains(str(best["Medic"]["text"]), "Hurt")
	assert_eq(str(best["Basher"]["kind"]), "control")
	assert_false(best.has("E"), "enemies get no credit")


func test_the_summary_carries_best_moments_and_classes() -> void:
	var summary := FightReport.summarize(_fight(), "Setter")
	assert_true(summary.has("best_moments"))
	assert_eq(str(summary["agents"]["Setter"]["class"]), "enforcer")


func test_the_after_action_panel_shows_best_moments_with_portraits() -> void:
	var enc := _fight()
	var report := {"outcome": Encounter.Outcome.VICTORY, "summary": FightReport.summarize(enc, "Setter"), "mission": "Test",
		"fight": 1, "fights": 1, "xp": 0, "levels": 0, "loot": [], "revived": [], "fallen": [], "operation_complete": false}
	var panel: AfterActionPanel = add_child_autofree(AfterActionPanel.new(report, "Setter"))
	await wait_frames(1)
	var portraits := panel.find_children("*", "ComicPortrait", true, false)
	assert_eq(portraits.size(), (report["summary"]["best_moments"] as Dictionary).size())
	var text := ""
	for label in panel.find_children("*", "Label", true, false):
		text += (label as Label).text + " "
	assert_string_contains(text, "Best moments")
	assert_string_contains(text, str(report["summary"]["best_moments"]["Medic"]["text"]))
