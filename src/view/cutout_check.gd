class_name CutoutCheck
extends RefCounted
## Checks a character folder of the creator's cutout layers before it goes
## into the game (spec 004, ticket 02; the rules are in docs/art/HANDOFF.md)
## and finds each part's pivot: the middle of where it overlaps its parent
## at the end nearest the parent (the top of an arm, the bottom of a head),
## the way a paper puppet is pinned. Every layer is a full canvas of the same
## size, drawn in place, facing right, feet on the bottom edge.

const ROOT := "res://art/cutouts/characters"
## The casino's characters, whose folders wait for art first.
const CASINO := ["casino_heavy", "pit_boss", "card_sharp", "dancer"]
## Required parts and the part each one hangs from.
const PARTS := {"torso": "", "head": "torso", "arm_back": "torso", "arm_front": "torso",
	"leg_back": "torso", "leg_front": "torso"}
## Optional parts: extra joints, a held prop and faces for slapstick.
const OPTIONAL := {"arm_front_lower": "arm_front", "arm_back_lower": "arm_back",
	"leg_front_lower": "leg_front", "leg_back_lower": "leg_back", "prop": "arm_front",
	"head_angry": "torso", "head_hurt": "torso", "head_ko": "torso"}
const MIN_HEIGHT := 512
## Pixels this opaque count as drawn.
const SOLID := 0.5
## Sample every this many pixels when looking for overlaps.
const STEP := 2
## A pivot is looked for in this share of a part's length, at its parent's end,
## so an arm drawn over the body still turns at the shoulder.
const PIVOT_BAND := 0.3


## {problems: [String], pivots: {part: Vector2 in canvas pixels}}.
static func check(dir: String) -> Dictionary:
	var problems: Array = []
	var pivots := {}
	var images := {}
	var files := DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray()
	for f in files:
		if not f.ends_with(".png"):
			continue
		var part := f.get_basename()
		if not PARTS.has(part) and not OPTIONAL.has(part):
			problems.append("%s.png isn't a part name I know (see the handoff sheet)" % part)
			continue
		var img := Image.load_from_file(dir + "/" + f)
		if img != null:
			images[part] = img
	for part in PARTS:
		if not images.has(part):
			problems.append("%s.png is missing" % part)
	if not images.has("torso"):
		return {"problems": problems, "pivots": pivots}
	var canvas: Vector2i = (images["torso"] as Image).get_size()
	if canvas.y < MIN_HEIGHT:
		problems.append("the canvas is %d px tall; draw at least %d px tall" % [canvas.y, MIN_HEIGHT])
	var lowest := 0
	for part in images:
		var img: Image = images[part]
		if img.get_size() != canvas:
			problems.append("%s.png is %dx%d, but the canvas size is %dx%d" % [part, img.get_width(), img.get_height(), canvas.x, canvas.y])
			continue
		var used := img.get_used_rect()
		if used.size == Vector2i.ZERO:
			problems.append("%s.png is empty" % part)
			continue
		lowest = maxi(lowest, used.end.y)
		var parent := str(PARTS.get(part, OPTIONAL.get(part, "")))
		if parent == "" or not images.has(parent) or (images[parent] as Image).get_size() != canvas:
			continue
		var pivot := pivot_of(img, images[parent], part.begins_with("head"))
		if pivot.x < 0.0:
			problems.append("%s.png doesn't overlap %s.png; let it tuck under its parent like a paper puppet" % [part, parent])
		else:
			pivots[part] = pivot
	if lowest > 0 and lowest < canvas.y - maxi(4, canvas.y / 50):
		problems.append("the feet don't reach the bottom edge of the canvas")
	return {"problems": problems, "pivots": pivots}


## Where a part turns on its parent: the middle of their overlap at the
## part's top (limbs and props hang from their parent) or, for a head, at
## its bottom (the neck). (-1, -1) if they never meet.
static func pivot_of(part: Image, parent: Image, is_head := false) -> Vector2:
	var used := part.get_used_rect()
	var band := maxi(1, int(used.size.y * PIVOT_BAND))
	var area := Rect2i(used.position.x, used.end.y - band if is_head else used.position.y, used.size.x, band)
	return overlap_centre(part, parent, area)


## The middle of where two layers are both drawn (within an area, if given),
## or (-1, -1) if they never meet.
static func overlap_centre(a: Image, b: Image, within := Rect2i()) -> Vector2:
	var area := a.get_used_rect().intersection(b.get_used_rect())
	if within.has_area():
		area = area.intersection(within)
	var sum := Vector2.ZERO
	var count := 0
	for y in range(area.position.y, area.end.y, STEP):
		for x in range(area.position.x, area.end.x, STEP):
			if a.get_pixel(x, y).a >= SOLID and b.get_pixel(x, y).a >= SOLID:
				sum += Vector2(x, y)
				count += 1
	return sum / count if count > 0 else Vector2(-1, -1)
