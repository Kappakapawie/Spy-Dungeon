extends GutTest
## Spec 004, ticket 01: the story bible. Every lair has a villain's plan you
## can see in the room, a history, henchmen at their jobs, props with stories
## and one reactive running-joke prop; every enemy and boss has a voice of
## their own (decision 0057, 0060).

const OCCASIONS := ["start", "kill", "death"]


func test_every_lair_has_a_plan_a_history_jobs_and_props_with_stories() -> void:
	for l in Missions.lairs():
		var id := str(l["id"])
		var lair := StoryBible.lair(id)
		assert_false(lair.is_empty(), "a bible entry for " + id)
		for key in ["plan", "plan_in_room", "history"]:
			assert_gt(str(lair.get(key, "")).length(), 40, "%s: %s is written" % [id, key])
		assert_gte((lair.get("jobs", []) as Array).size(), 3, id + ": henchmen at their jobs")
		var props: Array = lair.get("props", [])
		assert_gte(props.size(), 4, id + ": at least four props")
		for p in props:
			assert_gt(str(p.get("story", "")).length(), 40, "%s: %s has a story" % [id, str(p.get("name", ""))])


func test_every_lair_has_exactly_one_reactive_prop_triggered_by_a_fight_moment() -> void:
	var kinds := ["kill", "big_hit", "crit", "downed", "combo", "signature_hit"]
	for l in Missions.lairs():
		var id := str(l["id"])
		var reactive := (StoryBible.lair(id)["props"] as Array).filter(func(p): return p.has("reactive"))
		assert_eq(reactive.size(), 1, id + ": exactly one reactive prop")
		var r: Dictionary = reactive[0]["reactive"]
		assert_has(kinds, str(r.get("moment", "")), id + ": triggered by a fight reading moment")
		assert_gt(float(r.get("near", 0.0)), 0.0, id + ": only near the prop")
		assert_gt(str(r.get("gag", "")).length(), 20, id + ": the gag is written")


func test_every_enemy_and_boss_has_a_voice_of_their_own() -> void:
	var names: Array = []
	for l in Missions.lairs():
		for role in ["bruiser", "gunman", "specialist"]:
			names.append(str(l[role]))
	names.append_array(Bosses.names().values())
	var hows: Array = []
	var seen: Dictionary = {}
	for n in names:
		var v := StoryBible.voice(n)
		assert_false(v.is_empty(), "a voice for " + n)
		if v.is_empty():
			continue
		assert_does_not_have(hows, str(v["how"]), n + " doesn't sound like anyone else")
		hows.append(str(v["how"]))
		var count := 0
		for occasion in OCCASIONS:
			var lines: Array = v["lines"].get(occasion, [])
			assert_gt(lines.size(), 0, "%s has a %s line" % [n, occasion])
			count += lines.size()
			for line in lines:
				assert_false(seen.has(line), "%s and %s share a line" % [n, seen.get(line, "")])
				seen[line] = n
		assert_gte(count, 3, n + ": at least three sample lines")


func test_the_casino_samples_from_the_spec_are_in() -> void:
	var props := (StoryBible.lair("casino")["props"] as Array).map(func(p): return str(p["id"]))
	for id in ["lucky_lady", "roulette_wheel", "cashiers_cage", "dancers_stage"]:
		assert_has(props, id)
	assert_has(StoryBible.voice("Casino Heavy")["lines"]["start"], "Youse can leave walkin' or leave in a bucket. House rules.")
	assert_has(StoryBible.voice("Pit Boss")["lines"]["start"], "I have a board meeting at nine and a body in the vault. Let's make this quick, darling.")
