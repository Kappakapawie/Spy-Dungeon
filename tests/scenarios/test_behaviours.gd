extends GutTest
## Behaviours and consumables are the build (spec 002, ticket 04): consumables
## used through rules and spent, new conditions and tactics earned as rewards,
## the Fence selling consumables, and a summary of which rules fired.


## A lone agent that only swings, against one bruiser that hits 200 a second.
func _duel(rules: Array, consumables: Array = [], enemy_health: float = 1100.0) -> Encounter:
	var abilities: Array = []
	for c in consumables:
		abilities.append(Behaviours.consumable_ability(str(c), 1))
	var agent := {"id": "player", "name": "Wren", "team": "agents", "max_health": 1000.0,
		"weapon_damage": 200.0, "weapon_speed": 1.0, "rules_only": true, "x": 0.0, "y": 0.0,
		"abilities": abilities, "rules": rules}
	var enemy := {"id": "bruiser", "name": "Bruiser", "team": "enemies", "max_health": enemy_health,
		"weapon_damage": 200.0, "weapon_speed": 1.0, "x": 2.0, "y": 0.0}
	var enc := Encounter.new({"units": [agent, enemy], "threat": {"bruiser": {"player": 100.0}},
		"targets": {"bruiser": "player"}}, 7)
	enc.run(60.0)
	return enc


const POTION_RULE := {"when": "self_health_below", "below": 0.3, "use": "health_potion", "label": "Potion below 30%"}


# --- Consumables in a fight ---------------------------------------------------------

func test_a_potion_rule_drinks_below_thirty_percent_and_the_potion_is_spent() -> void:
	var enc := _duel([POTION_RULE], ["health_potion"], 5000.0)
	var drunk := enc.events_of_type("ability_used").filter(func(e): return e["ability"] == "health_potion")
	assert_eq(drunk.size(), 1, "drunk once: there was only one")
	var heal: Dictionary = enc.events_of_type("heal").filter(func(e): return e["ability"] == "health_potion")[0]
	assert_lt(float(heal["before"]), 300.0, "only once health was below 30%")
	assert_gt(float(heal["before"]), 0.0)
	assert_almost_eq(float(heal["amount"]), 350.0, 1.0, "35% of maximum health")
	assert_eq(enc.unit("player").ability("health_potion").charges, 0, "and it is spent")


func test_a_potion_rule_survives_a_fight_that_downs_the_agent_without_it() -> void:
	var without := _duel([POTION_RULE])
	assert_eq(without.outcome, Encounter.Outcome.WIPE, "no potion: the bruiser wins the race")
	var with_potion := _duel([POTION_RULE], ["health_potion"])
	assert_eq(with_potion.outcome, Encounter.Outcome.VICTORY, "the potion buys the last swing")
	assert_false(with_potion.unit("player").downed)


func test_consumables_are_only_used_through_rules() -> void:
	var enc := _duel([], ["health_potion"])
	assert_eq(enc.events_of_type("ability_used").size(), 0, "no rule, no potion")


# --- New conditions and tactics --------------------------------------------------------

func _skirmish(rules: Array, tactics: Array = []) -> Encounter:
	var abilities: Array = [{"id": "jab", "name": "Jab", "amount": 50.0, "cooldown": 1.0, "reach": 30.0}]
	for t in tactics:
		abilities.append(Behaviours.tactic_ability(str(t)))
	var agent := {"id": "player", "name": "Wren", "team": "agents", "max_health": 5000.0, "rules_only": true,
		"x": 0.0, "y": 0.0, "abilities": abilities, "rules": rules}
	var healer := {"id": "medic", "name": "Medic", "team": "agents", "role": "healer", "max_health": 5000.0,
		"x": -6.0, "y": 0.0}
	var boss := {"id": "boss", "name": "Boss", "team": "enemies", "boss": true, "max_health": 4000.0,
		"weapon_damage": 10.0, "weapon_speed": 2.0, "x": 3.0, "y": 0.0}
	var mender := {"id": "mender", "name": "Mender", "team": "enemies", "max_health": 4000.0, "x": 6.0, "y": 2.0,
		"abilities": [{"id": "patch_up", "name": "Patch Up", "effect": "heal", "amount": 10.0, "cast": 2.0, "cooldown": 6.0, "reach": 40.0}]}
	var enc := Encounter.new({"units": [agent, healer, boss, mender], "threat": {"boss": {"player": 100.0}, "mender": {"medic": 100.0}},
		"targets": {"boss": "player", "mender": "medic"}}, 3)
	return enc


func test_boss_health_below_waits_for_the_boss() -> void:
	var rule := {"when": "boss_health_below", "below": 0.5, "use": "jab", "label": "Jab the boss below half"}
	var enc := _skirmish([rule])
	enc.step_seconds(3.0)
	assert_eq(enc.events_of_type("rule_fired").size(), 0, "the boss is healthy")
	enc.unit("boss").health = 1500.0
	enc.step_seconds(1.0)
	var fired := enc.events_of_type("rule_fired")
	assert_gt(fired.size(), 0, "fires once the boss is below half")
	assert_eq(str(fired[0]["target"]), "boss", "and hits the boss")


func test_enemy_attacking_me_fires_only_when_targeted() -> void:
	var rule := {"when": "enemy_targets_me", "use": "jab", "label": "Jab back"}
	var enc := _skirmish([rule])
	enc.step_seconds(1.0)
	assert_gt(enc.events_of_type("rule_fired").size(), 0, "the boss is on me")
	var other := _skirmish([rule])
	other.unit("boss").current_target = other.unit("medic")
	other.unit("boss").taunt_ticks = 1000
	other.step_seconds(1.0)
	assert_eq(other.events_of_type("rule_fired").size(), 0, "nobody is on me")


func test_ally_targeted_by_a_caster_points_at_the_caster() -> void:
	var rule := {"when": "ally_targeted_by_caster", "use": "jab", "label": "Hit casters going for my friends"}
	var quiet := _skirmish([rule])
	quiet.unit("boss").health = 1000.0  # the mender's heal goes to the boss, not at an ally
	quiet.step_seconds(3.0)
	assert_eq(quiet.events_of_type("rule_fired").size(), 0, "a heal on their own side doesn't count")
	var enc := _skirmish([rule])
	enc.unit("mender").abilities = [SimAbility.from_dict({"id": "snipe", "name": "Snipe", "amount": 300.0,
		"cast": 2.0, "cooldown": 6.0, "reach": 40.0})]
	enc.step_seconds(1.0)
	var fired := enc.events_of_type("rule_fired")
	assert_gt(fired.size(), 0, "the mender is aiming a shot at our medic")
	assert_eq(str(fired[0]["target"]), "mender", "so the jab goes to the caster")


func test_switch_to_their_healer_changes_the_focus() -> void:
	var rules := [{"when": "always", "use": "focus_healer", "label": "Switch to their healer"},
		{"when": "always", "use": "jab", "label": "Jab"}]
	var enc := _skirmish(rules, ["focus_healer"])
	enc.step_seconds(4.0)
	var jabs := enc.events_of_type("damage").filter(func(e): return e["ability"] == "jab")
	assert_gt(jabs.size(), 0)
	for e in jabs:
		assert_eq(str(e["target"]), "mender", "every jab goes to the enemy healer")
	var switched := enc.events_of_type("rule_fired").filter(func(e): return e["ability"] == "focus_healer")
	assert_eq(switched.size(), 1, "the switch fires once, not every tick")


func test_protect_the_healer_hits_whoever_is_on_our_healer() -> void:
	var rules := [{"when": "always", "use": "protect_healer", "label": "Guard our healer"},
		{"when": "always", "use": "jab", "label": "Jab"}]
	var enc := _skirmish(rules, ["protect_healer"])
	enc.unit("mender").abilities.clear()
	enc.step_seconds(4.0)
	var jabs := enc.events_of_type("damage").filter(func(e): return e["ability"] == "jab")
	assert_gt(jabs.size(), 0)
	assert_eq(str(jabs[0]["target"]), "mender", "the mender is attacking our medic")


# --- Rewards, the rule editor and the Fence -----------------------------------------------

func test_conditions_and_tactics_reach_the_rule_editor_once_earned() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 1)
	var whens: Array = Behaviours.conditions_for(p).map(func(c): return c["when"])
	assert_has(whens, "self_health_below", "the basics are always there")
	assert_does_not_have(whens, "boss_health_below", "new conditions are earned")
	assert_does_not_have(Behaviours.uses_for(p), "focus_healer")
	assert_true(p.learn_behaviour("boss_health_below"))
	assert_true(p.learn_behaviour("focus_healer"))
	assert_false(p.learn_behaviour("focus_healer"), "once only")
	whens = Behaviours.conditions_for(p).map(func(c): return c["when"])
	assert_has(whens, "boss_health_below")
	assert_has(Behaviours.uses_for(p), "focus_healer")
	var unit := AgentBuilder.build(p.build_spec())
	var ids: Array = (unit["abilities"] as Array).map(func(a): return a["id"])
	assert_has(ids, "focus_healer", "a known tactic is on the agent in a fight")


func test_behaviours_and_consumables_are_offered_as_rewards() -> void:
	var kinds := {}
	var p := AgentProgress.new("enforcer", "dps", 1)
	for s in 60:
		for o in Rewards.offers(p, s, false, 3):
			kinds[o["kind"]] = true
			assert_ne(str(o.get("reason", "")), "")
			assert_ne(Rewards.title(o), "")
	for kind in ["skill", "behaviour", "consumable", "credits"]:
		assert_true(kinds.has(kind), kind + " is sometimes on offer")
	assert_false(kinds.has("gear"), "gear drops for the team to roll on instead (spec 005)")


func test_taking_a_consumable_reward_carries_it_with_a_ready_rule() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.reward_offers = [{"kind": "consumable", "consumable": "health_potion", "name": "Health Potion", "reason": "x"}]
	assert_true(run.take_reward(0))
	assert_eq(run.player.consumables, ["health_potion"])
	var uses: Array = run.player.rules.map(func(r): return r["use"])
	assert_has(uses, "health_potion", "a rule to drink it is ready")
	assert_eq(run.player.rules.size(), run.player.rule_slots, "made room by replacing a plain 'always' rule")
	run.reward_offers = [{"kind": "behaviour", "behaviour": "boss_health_below", "name": "x", "reason": "x"}]
	assert_true(run.take_reward(0))
	assert_has(run.player.behaviours, "boss_health_below")


func test_spent_consumables_leave_the_bag_and_the_rest_stay() -> void:
	var run := RunState.start("enforcer", "tank", 5)
	run.begin_operation()
	run.player.add_consumable("health_potion")
	run.player.add_consumable("smoke_pellet")
	run.player.add_consumable("smoke_pellet")
	run.player.rules.push_front({"when": "always", "use": "health_potion", "label": "Drink"})
	run.enter_node("boss")
	var setup := run.next_fight_setup()
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u.erase("phases")
		elif u["id"] == RunState.PLAYER_ID:
			u["health"] = float(u["max_health"]) * 0.5  # a potion at full health would do nothing (spec 003)
	var enc := Encounter.new(setup, run.fight_seed())
	enc.run(60.0)
	run.resolve_fight(enc)
	assert_eq(run.player.consumables, ["smoke_pellet", "smoke_pellet"], "the potion was drunk; no rule threw the pellets")


func test_the_fence_sells_consumables() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var stock := Fence.stock(rng, 3)
	var potions := stock.filter(func(i): return str(i.get("kind", "")) == "consumable")
	assert_gt(potions.size(), 0, "consumables on the shelf")
	var run := RunState.start("confessor", "healer", 2)
	run.fence_stock = stock
	run.credits = 1000
	var id := str(potions[0]["id"])
	assert_true(run.buy(id))
	assert_eq(run.player.consumables.size(), 1)
	assert_eq(run.credits, 1000 - Fence.price(potions[0]))
	run.player.consumables = ["health_potion", "health_potion", "health_potion"]
	run.fence_stock = Fence.stock(rng, 3)
	var more: Dictionary = run.fence_stock.filter(func(i): return str(i.get("kind", "")) == "consumable")[0]
	assert_false(run.buy(str(more["id"])), "no room: three slots")


func test_consumables_and_behaviours_survive_saving() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 1)
	p.add_consumable("smoke_pellet")
	p.learn_behaviour("enemy_targets_me")
	var back := AgentProgress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(back.consumables, ["smoke_pellet"])
	assert_eq(back.behaviours, ["enemy_targets_me"])


# --- The rule summary ---------------------------------------------------------------------

func test_the_rule_summary_says_what_each_rule_did_and_which_never_fired() -> void:
	var rules := [POTION_RULE, {"when": "enemy_casting", "use": "health_potion", "label": "Never happens"}]
	var enc := _duel(rules, ["health_potion"])
	var summary := FightReport.rule_summary(enc, "player")
	assert_eq(summary.size(), 2, "every rule is listed")
	assert_eq(int(summary[0]["fired"]), 1)
	assert_almost_eq(float(summary[0]["healing"]), 350.0, 1.0)
	assert_eq(int(summary[0]["saves"]), 1, "a heal below 30% is a save")
	assert_string_contains(str(summary[0]["text"]), "Potion below 30%")
	assert_eq(int(summary[1]["fired"]), 0)
	assert_string_contains(str(summary[1]["text"]), "never fired")


func test_every_fight_report_carries_the_rule_summary() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	run.enter_node("boss")
	var setup := run.next_fight_setup()
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u.erase("phases")
	var enc := Encounter.new(setup, run.fight_seed())
	enc.run(60.0)
	var report := run.resolve_fight(enc)
	assert_eq((report["rules"] as Array).size(), run.player.rules.size())
	assert_ne(FightReport.rule_line(report["rules"]), "")


# --- Screens --------------------------------------------------------------------------

func test_taking_a_consumable_opens_the_rule_editor_with_it_ready() -> void:
	SaveGame.current_path = "user://test_behaviours_save.json"
	Legacy.current_path = "user://test_behaviours_legacy.json"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen.run = RunState.start("infiltrator", "dps", 4)
	screen.run.begin_operation()
	screen.run.reward_offers = [{"kind": "consumable", "consumable": "health_potion", "name": "Health Potion", "reason": "x"}]
	screen._on_reward_picked(0)
	await wait_process_frames(2)
	var editor := screen.find_child("DebriefPanel", true, false)
	assert_not_null(editor, "the rule editor opens")
	var text := ""
	for o in editor.find_children("*", "OptionButton", true, false):
		var ob := o as OptionButton
		text += ob.get_item_text(ob.selected) + " "
	assert_string_contains(text, "Health Potion", "with the potion's rule in it")
	assert_string_contains(text, "My health below")
	(editor as DebriefPanel).finished.emit()
	await wait_process_frames(2)
	assert_not_null(screen.find_child("EditRules", true, false), "the map has a way back to the rules")
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH
