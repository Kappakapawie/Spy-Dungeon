class_name SimFixtures
extends RefCounted
## Small builders for encounter setups in scenario tests. Every number here is
## chosen so expected results can be worked out by hand.


static func strike(amount: float = 10.0, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "strike", "effect": "damage", "amount": amount, "reach": 5.0}
	d.merge(extra, true)
	return d


static func enemy(id: String = "E", extra: Dictionary = {}) -> Dictionary:
	var d := {
		"id": id, "team": "enemies", "max_health": 100000.0,
		"abilities": [strike(10.0)],
	}
	d.merge(extra, true)
	return d


static func agent(id: String, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": id, "team": "agents", "max_health": 1000.0, "x": 2.0}
	d.merge(extra, true)
	return d


## The first damage event a unit caused, or an empty dictionary.
static func first_hit_by(enc: Encounter, source_id: String) -> Dictionary:
	for e in enc.events_of_type("damage"):
		if e["source"] == source_id:
			return e
	return {}
