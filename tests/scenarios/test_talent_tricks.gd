extends GutTest
## Spec 003, ticket 06: talents change how skills work instead of adding flat
## stats; each tree keeps at most one pure-stat talent.


func _pure_stat(t: Dictionary) -> bool:
	var mods: Array = t.get("mods", [])
	if mods.is_empty():
		return false
	for m in mods:
		if not (m as Dictionary).has("stat"):
			return false
	return true


func test_each_tree_keeps_at_most_one_pure_stat_talent() -> void:
	for class_id in ClassKits.ALL:
		for tree in ClassKits.kit(class_id)["trees"]:
			var stats: Array = (tree["talents"] as Array).filter(func(t): return _pure_stat(t)).map(func(t): return t["id"])
			assert_lte(stats.size(), 1, "%s %s: %s" % [class_id, tree["name"], stats])


func test_every_talent_says_what_it_changes() -> void:
	for class_id in ClassKits.ALL:
		var skills: Dictionary = ClassKits.kit(class_id)["skills"]
		for tree in ClassKits.kit(class_id)["trees"]:
			for t in tree["talents"]:
				assert_gt(str(t.get("description", "")).length(), 10, "%s.%s" % [class_id, t["id"]])
				for m in t.get("mods", []):
					if (m as Dictionary).has("ability") and skills.has(m["ability"]):
						assert_string_contains(str(t["description"]), str(skills[m["ability"]]["name"]),
							"%s.%s names its skill" % [class_id, t["id"]])


func test_talent_ids_are_unique_in_each_class() -> void:
	for class_id in ClassKits.ALL:
		var seen := {}
		for tree in ClassKits.kit(class_id)["trees"]:
			for t in tree["talents"]:
				assert_false(seen.has(t["id"]), "%s.%s" % [class_id, t["id"]])
				seen[t["id"]] = true


## The first talent that makes a damage skill leave an opening: {talent, skill, opening}.
func _opening_talent(class_id: String) -> Dictionary:
	for tree in ClassKits.kit(class_id)["trees"]:
		for t in tree["talents"]:
			for m in t.get("mods", []):
				# A damage skill, so the dummy doesn't need to cast or have a second enemy.
				var skill: Dictionary = ClassKits.kit(class_id)["skills"].get(str(m.get("ability", "")), {})
				if str(m.get("field", "")) == "opens" and str(skill.get("effect", "damage")) == "damage":
					return {"talent": str(t["id"]), "skill": str(m["ability"]), "opening": str(m["set"])}
	return {}


func _openings_left(class_id: String, found: Dictionary, with_talent: bool) -> int:
	var role := str(ClassKits.roles(class_id)[0])
	var spec := {"class": class_id, "id": "A", "role": role, "skills": [found["skill"]], "x": 1.0,
		"talents": [found["talent"]] if with_talent else [],
		"rules": [{"when": "always", "use": found["skill"], "label": "Use it"}]}
	var enc := Encounter.new({"units": [AgentBuilder.build(spec),
		{"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 2.0}]}, 1)
	enc.step_seconds(30.0)
	return enc.events_of_type("effect_applied").filter(func(e): return e["source"] == "A" and e["effect"] == found["opening"]).size()


func test_in_every_class_a_reworked_talent_changes_a_fight() -> void:
	for class_id in ClassKits.ALL:
		var found := _opening_talent(class_id)
		assert_false(found.is_empty(), class_id + " has a talent that adds an opening")
		if found.is_empty():
			continue
		var without := _openings_left(class_id, found, false)
		var with_it := _openings_left(class_id, found, true)
		assert_gt(with_it, without, "%s: %s makes %s leave %s" % [class_id, found["talent"], found["skill"], found["opening"]])


func test_a_talent_can_make_a_skill_an_exploit_or_keep_its_opening() -> void:
	var kinds := {}
	for class_id in ClassKits.ALL:
		for tree in ClassKits.kit(class_id)["trees"]:
			for t in tree["talents"]:
				for m in t.get("mods", []):
					kinds[str(m.get("field", m.get("stat", "grant")))] = true
	for field in ["opens", "exploits", "exploit.keep", "gcd", "cost", "apply", "opens_for", "every"]:
		assert_true(kinds.has(field), field)


func test_the_autopilot_still_fills_the_trees() -> void:
	for class_id in ClassKits.ALL:
		var p := AgentProgress.new(class_id, "", 3)
		while p.level < AgentProgress.MAX_LEVEL:
			p.gain_xp(AgentProgress.xp_for_next(p.level))
		Autopilot.choose(p)
		assert_eq(p.talent_points, 0, class_id)
		assert_eq(p.talents.size(), AgentProgress.MAX_LEVEL - 1, class_id)
		var unit := AgentBuilder.build(p.build_spec({"id": "A"}))
		assert_gt((unit["abilities"] as Array).size(), 0)
