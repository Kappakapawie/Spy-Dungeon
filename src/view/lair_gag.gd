class_name LairGag
extends RefCounted
## A lair's running joke (spec 004, decision 0060): its one reactive prop
## plays a gag when the fight reading's moment happens near it (the Lucky
## Lady hits the jackpot when a Casino Heavy is knocked out into her). Once a
## fight, looks only: it reads moments and never touches the encounter.

var prop := ""
var at := Vector2.ZERO
var moment := ""
var near := 0.0
## The name of who has to fall there, or "" for anyone.
var target := ""
var gag := ""
var fired := false


## The gag of a lair, with its prop where the lair's dressing stands it; null
## if the lair has no reactive prop placed.
static func for_lair(lair_id: String) -> LairGag:
	var lair := StoryBible.lair(lair_id)
	for p in lair.get("props", []):
		if p.has("reactive"):
			var piece := LairDressing.piece(lair_id, str(p["id"]))
			if piece.is_empty():
				return null
			return LairGag.new(str(p["id"]), piece["at"], p["reactive"])
	return null


func _init(prop_id: String, prop_at: Vector2, reactive: Dictionary) -> void:
	prop = prop_id
	at = prop_at
	moment = str(reactive.get("moment", "kill"))
	near = float(reactive.get("near", 3.0))
	target = str(reactive.get("target", ""))
	gag = str(reactive.get("gag", ""))


## The unit whose fall sets the gag off in these moments, or "" (the gag
## goes off once a fight).
func feed(made: Array, enc: Encounter) -> String:
	if fired:
		return ""
	for m in made:
		if str(m["kind"]) != moment:
			continue
		var u := enc.unit(str(m["target"]))
		if u == null or (target != "" and u.display_name.trim_prefix("Hunter ") != target):
			continue
		if u.position.distance_to(at) <= near:
			fired = true
			return u.id
	return ""
