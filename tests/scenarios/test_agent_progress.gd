extends GutTest
## Levelling, talent points, skill offers and slots (ticket 05).


func test_experience_raises_levels_and_gives_talent_points() -> void:
	var p := AgentProgress.new("infiltrator")
	assert_eq(p.gain_xp(299), 0, "300 needed for level 2")
	assert_eq(p.gain_xp(1), 1)
	assert_eq(p.level, 2)
	assert_eq(p.talent_points, 1)
	# 350 more for level 3, 400 more for level 4
	assert_eq(p.gain_xp(750), 2)
	assert_eq(p.level, 4)
	assert_eq(p.talent_points, 3)


func test_level_ten_is_the_cap() -> void:
	var p := AgentProgress.new("enforcer", "tank")
	p.gain_xp(100000)
	assert_eq(p.level, AgentProgress.MAX_LEVEL)
	assert_eq(p.talent_points, 9, "one point per level from 2")
	assert_eq(p.gain_xp(500), 0)


func test_even_levels_offer_two_new_skills() -> void:
	var p := AgentProgress.new("confessor", "healer")
	p.gain_xp(AgentProgress.xp_for_next(1))
	var offer := p.current_offer()
	assert_eq(offer.size(), 2, "two skills offered at level 2")
	assert_ne(offer[0], offer[1])
	var learnable: Array = ClassKits.kit("confessor")["learnable"]
	assert_has(learnable, offer[0])
	assert_false(p.choose_skill("mend"), "can't pick a skill that isn't on offer")
	assert_true(p.choose_skill(offer[1]))
	assert_has(p.learned, offer[1])
	assert_has(p.slotted, offer[1], "slotted while there is room")
	assert_false(p.has_pending_choices() and not p.skill_offers.is_empty(), "offer used up")


func test_offers_never_repeat_learned_skills() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 7)
	p.gain_xp(100000)
	var seen: Array = []
	while not p.skill_offers.is_empty():
		var offer := p.current_offer()
		for skill_id in offer:
			assert_false(p.learned.has(skill_id), "%s already learned" % skill_id)
		p.choose_skill(str(offer[0]))
		seen.append(offer[0])
	assert_eq(seen.size(), 5, "levels 2, 4, 6, 8 and 10")


func test_the_same_seed_gives_the_same_offers() -> void:
	var a := AgentProgress.new("infiltrator", "dps", 3)
	var b := AgentProgress.new("infiltrator", "dps", 3)
	a.gain_xp(300)
	b.gain_xp(300)
	assert_eq(a.current_offer(), b.current_offer())


func test_talents_follow_the_tier_rules() -> void:
	var p := AgentProgress.new("enforcer", "tank")
	p.gain_xp(100000)
	assert_false(p.take_talent("opportunists_shield_slam"), "tier 2 needs 2 points in Protection first")
	assert_true(p.take_talent("toughness"))
	assert_true(p.take_talent("soaking_taunt"))
	assert_true(p.take_talent("opportunists_shield_slam"))
	assert_eq(p.talent_points, 6)


func test_no_talents_without_points() -> void:
	var p := AgentProgress.new("enforcer", "tank")
	assert_false(p.take_talent("toughness"), "level 1 has no points")


func test_six_skills_at_most_are_slotted() -> void:
	var p := AgentProgress.new("infiltrator")
	p.gain_xp(100000)
	while not p.skill_offers.is_empty():
		p.choose_skill(str(p.current_offer()[0]))
	assert_eq(p.known_skills().size(), 8, "3 core + 5 learned")
	assert_eq(p.slotted.size(), 6)
	var unslotted := ""
	for skill_id in p.known_skills():
		if not p.slotted.has(skill_id):
			unslotted = skill_id
	assert_false(p.set_slotted(unslotted, true), "no room for a seventh")
	assert_true(p.set_slotted("kick", false))
	assert_true(p.set_slotted(unslotted, true), "room after unslotting Kick")


func test_the_build_reaches_the_fight() -> void:
	var p := AgentProgress.new("infiltrator")
	p.gain_xp(AgentProgress.xp_for_next(1))
	p.take_talent("malice")
	var skill := str(p.current_offer()[0])
	p.choose_skill(skill)
	var agent := AgentBuilder.build(p.build_spec({"id": "me"}))
	assert_eq(int(agent["max_health"]), 1944, "1800 x 1.08 at level 2")
	assert_almost_eq(float(agent["crit"]), 0.18, 0.0001, "15% + Malice 3%")
	var ids: Array = []
	for ability in agent["abilities"]:
		ids.append(ability["id"])
	assert_has(ids, skill)
