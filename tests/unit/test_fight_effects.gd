extends GutTest
## Spec 004, ticket 05: comic hit effects in the 2.5D room. A shot leaves a
## tracer, a hit an impact star (bigger on a big hit or crit), a heal rising
## pluses, a shield a pop. Effects are looks only, short and capped.


func _fight() -> Array:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	var agent: SimUnit = enc.units[0]
	var enemy: SimUnit = null
	for u in enc.units:
		if u.team == SimUnit.Team.ENEMIES:
			enemy = u
	return [enc, agent, enemy]


func _kinds(fx: FightEffects) -> Array:
	return fx.live().map(func(f): return str(f["kind"]))


func test_a_shot_from_range_leaves_a_tracer_and_an_impact() -> void:
	var f := _fight()
	var fx := FightEffects.new()
	f[1].position = f[2].position + Vector2(20, 0)
	fx.add_event({"type": "damage", "source": f[1].id, "target": f[2].id, "ability": "shot", "amount": 50.0}, [], f[0])
	assert_eq(_kinds(fx), ["tracer", "impact"])
	assert_eq(str(fx.live()[0]["from"]), f[1].id)
	assert_eq(str(fx.live()[0]["to"]), f[2].id)


func test_a_punch_up_close_is_only_an_impact_and_big_hits_hit_bigger() -> void:
	var f := _fight()
	var fx := FightEffects.new()
	f[1].position = f[2].position + Vector2(2, 0)
	fx.add_event({"type": "damage", "source": f[1].id, "target": f[2].id, "ability": "attack", "amount": 50.0}, [], f[0])
	fx.add_event({"type": "damage", "source": f[1].id, "target": f[2].id, "ability": "attack", "amount": 900.0},
		[{"kind": "big_hit", "target": f[2].id}], f[0])
	assert_eq(_kinds(fx), ["impact", "impact"])
	assert_gt(float(fx.live()[1]["size"]), float(fx.live()[0]["size"]), "a big hit's star is bigger")


func test_heals_and_shields_have_their_own_effects() -> void:
	var f := _fight()
	var fx := FightEffects.new()
	fx.add_event({"type": "heal", "source": f[1].id, "target": f[1].id, "ability": "mend", "amount": 100.0}, [], f[0])
	fx.add_event({"type": "effect_applied", "source": f[1].id, "target": f[1].id, "effect": "shield", "absorb": true}, [], f[0])
	assert_eq(_kinds(fx), ["heal", "shield"])


func test_damage_over_time_ticks_make_no_tracers() -> void:
	var f := _fight()
	var fx := FightEffects.new()
	f[1].position = f[2].position + Vector2(20, 0)
	fx.add_event({"type": "damage", "source": f[1].id, "target": f[2].id, "ability": "hemlock", "amount": 5.0, "periodic": true}, [], f[0])
	assert_false(_kinds(fx).has("tracer"))


func test_effects_fade_out_and_are_capped() -> void:
	var f := _fight()
	var fx := FightEffects.new()
	for i in 200:
		fx.add_event({"type": "damage", "source": f[1].id, "target": f[2].id, "ability": "attack", "amount": 5.0}, [], f[0])
	assert_lte(fx.live().size(), FightEffects.MAX_EFFECTS)
	fx.advance(5.0)
	assert_eq(fx.live().size(), 0, "all gone")
	fx.add_event({"type": "damage", "source": f[1].id, "target": f[2].id, "ability": "attack", "amount": 5.0}, [], f[0])
	fx.advance(0.0)
	assert_between(float(fx.live()[0]["t"]), 0.0, 1.0, "t runs from 0 to 1 over the effect's life")
