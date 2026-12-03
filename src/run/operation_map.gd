class_name OperationMap
extends RefCounted
## One operation as a branching map (spec 002, decision 0038): four rows of
## two or three nodes, each joined to one or two nodes in the next row, and
## the operation's boss at the end. Seeded, so the same seed gives the same map.
##
## Layout rules (after Slay the Spire's map rules, adapted to four rows):
## - The first row has no Elite and no Safehouse: the team starts fresh.
## - The last row before the boss always has a Safehouse (a rest before the climax).
## - No Safehouse in row 2, so two Safehouses never follow each other.
## - At least one Elite in rows 1-2; every row but the last has a fight.
## - No row offers two nodes of the same type; edges never cross.
## - No edge joins two Elites, Safehouses, Fences or Intels.

const ROWS := 4
const TYPES: Array[String] = ["mission", "elite", "safehouse", "fence", "intel"]
const FIGHT_TYPES: Array[String] = ["mission", "elite", "boss"]
## How often each type is drawn when a row has room left.
const WEIGHTS := {"mission": 4.0, "elite": 1.5, "safehouse": 1.0, "fence": 1.0, "intel": 1.0}
## Which types each row may hold.
const ALLOWED := [
	["mission", "fence", "intel"],
	["mission", "elite", "safehouse", "fence", "intel"],
	["mission", "elite", "fence", "intel"],
	["mission", "elite", "safehouse", "fence", "intel"],
]

## rows[r][c] = {id, row, col, type, next: [cols in row r+1], hidden, fights}
var rows: Array = []
var boss: Dictionary = {}
## Node ids visited, in order.
var route: Array = []
var lair_index: int = 0


static func generate(map_seed: int, lair: int) -> OperationMap:
	var m := OperationMap.new()
	m.lair_index = lair
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([map_seed, "operation_map"]))
	for attempt in 50:
		m.rows = _build_rows(rng)
		if not _repeats_along_an_edge(m.rows):
			break
	# One node deeper in the map keeps its type secret until it can be
	# chosen or Intel reveals it; the boss's identity is secret too.
	var secret: Array = []
	for r in [2, 3]:
		for n in m.rows[r]:
			if n["type"] != "safehouse":
				secret.append(n)
	if not secret.is_empty():
		secret[rng.randi_range(0, secret.size() - 1)]["hidden"] = true
	m.boss = {"id": "boss", "row": ROWS, "col": 0, "type": "boss", "next": [], "hidden": true,
		"fights": (Missions.lair(lair)["bosses"] as Array).size()}
	return m


static func _build_rows(rng: RandomNumberGenerator) -> Array:
	var types := _row_types(rng)
	var rows_out: Array = []
	for r in ROWS:
		var row: Array = []
		for c in (types[r] as Array).size():
			var type := str(types[r][c])
			row.append({"id": "r%dc%d" % [r, c], "row": r, "col": c, "type": type, "next": [], "hidden": false,
				"fights": rng.randi_range(2, 3) if type == "mission" else (1 if type == "elite" else 0)})
		rows_out.append(row)
	for r in ROWS - 1:
		for attempt in 50:
			if _join(rows_out[r], rows_out[r + 1], rng):
				break
	return rows_out


## True if an edge joins two nodes of the same type other than Mission
## (Slay the Spire never puts two elites, shops or rests in a row either).
static func _repeats_along_an_edge(rows_in: Array) -> bool:
	for r in ROWS - 1:
		for n in rows_in[r]:
			for c in n["next"]:
				var t := str(rows_in[r + 1][int(c)]["type"])
				if t == str(n["type"]) and t != "mission":
					return true
	return false


## Types for every row, retried until the map rules hold.
static func _row_types(rng: RandomNumberGenerator) -> Array:
	for attempt in 100:
		var all: Array = []
		for r in ROWS:
			var size := rng.randi_range(2, 3)
			var row: Array = []
			if r == ROWS - 1:
				row.append("safehouse")
			if r < ROWS - 1:
				row.append("mission" if r == 0 or rng.randf() < 0.75 else "elite")
			var pool: Array = (ALLOWED[r] as Array).filter(func(t): return not row.has(t))
			while row.size() < size and not pool.is_empty():
				var t := _weighted(pool, rng)
				row.append(t)
				pool.erase(t)
			# Shuffle so the safehouse or mission isn't always on top.
			for i in range(row.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = row[i]
				row[i] = row[j]
				row[j] = tmp
			all.append(row)
		if (all[1] as Array).has("elite") or (all[2] as Array).has("elite"):
			return all
	return [["mission", "fence"], ["elite", "mission"], ["mission", "intel"], ["safehouse", "mission"]]


static func _weighted(pool: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for t in pool:
		total += float(WEIGHTS[t])
	var roll := rng.randf() * total
	for t in pool:
		roll -= float(WEIGHTS[t])
		if roll <= 0.0:
			return str(t)
	return str(pool[pool.size() - 1])


## Joins two rows with edges that never cross: walk from the top pair to the
## bottom pair, stepping down one row, the other, or both. Every node gets at
## least one edge in and out. Returns false if a node got more than two
## ways out, so the caller can try again.
static func _join(a: Array, b: Array, rng: RandomNumberGenerator) -> bool:
	for n in a:
		n["next"] = []
	var i := 0
	var j := 0
	a[0]["next"].append(0)
	while i < a.size() - 1 or j < b.size() - 1:
		# Single steps only (diagonals only when a node is full): that gives
		# the most edges that never cross, so routes branch and rejoin often.
		var step := rng.randi_range(0, 1)  # 0: next a, 1: next b, 2: both
		if i == a.size() - 1:
			step = 1
		elif j == b.size() - 1:
			step = 0
		if step == 1 and (a[i]["next"] as Array).size() >= 2 and i < a.size() - 1:
			step = 2
		if step == 0 or step == 2:
			i += 1
		if step == 1 or step == 2:
			j += 1
		if not (a[i]["next"] as Array).has(j):
			a[i]["next"].append(j)
	for n in a:
		if (n["next"] as Array).size() > 2:
			return false
	return true


# --- Where the team is -----------------------------------------------------------

func node(id: String) -> Dictionary:
	if id == "boss":
		return boss
	for row in rows:
		for n in row:
			if n["id"] == id:
				return n
	return {}


func position() -> Dictionary:
	return {} if route.is_empty() else node(str(route[route.size() - 1]))


## The nodes the team can move to next.
func choices() -> Array:
	var here := position()
	if here.is_empty():
		return (rows[0] as Array).duplicate()
	if here["type"] == "boss":
		return []
	var r := int(here["row"])
	if r == ROWS - 1:
		return [boss]
	var found: Array = []
	for c in here["next"]:
		found.append(rows[r + 1][int(c)])
	return found


## What the map shows for a node: its type, or "unknown" while it is hidden
## (a node you can pick right now is never hidden).
func shown_type(n: Dictionary) -> String:
	if not bool(n["hidden"]):
		return str(n["type"])
	if n["type"] != "boss" and choices().has(n):
		return str(n["type"])
	return "unknown"


## Intel: every hidden node and the boss show their type.
func reveal_all() -> Array:
	var revealed: Array = []
	for row in rows:
		for n in row:
			if n["hidden"]:
				n["hidden"] = false
				revealed.append(n["id"])
	if boss["hidden"]:
		boss["hidden"] = false
		revealed.append("boss")
	return revealed


## Every route from the first row to the boss, as lists of node ids.
func paths() -> Array:
	var found: Array = []
	for n in rows[0]:
		_walk(n, [], found)
	return found


func _walk(n: Dictionary, so_far: Array, found: Array) -> void:
	var here := so_far.duplicate()
	here.append(n["id"])
	var r := int(n["row"])
	if r == ROWS - 1:
		here.append("boss")
		found.append(here)
		return
	for c in n["next"]:
		_walk(rows[r + 1][int(c)], here, found)


# --- Saving -----------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"rows": rows.duplicate(true), "boss": boss.duplicate(true), "route": route.duplicate(), "lair": lair_index}


static func from_dict(d: Dictionary) -> OperationMap:
	var m := OperationMap.new()
	m.lair_index = int(d.get("lair", 0))
	for row in d["rows"]:
		var new_row: Array = []
		for n in row:
			new_row.append(_node_from(n))
		m.rows.append(new_row)
	m.boss = _node_from(d["boss"])
	for id in d["route"]:
		m.route.append(str(id))
	return m


## JSON turns ints into floats; put them back so saved maps equal fresh ones.
static func _node_from(n: Dictionary) -> Dictionary:
	var next: Array = []
	for c in n["next"]:
		next.append(int(c))
	return {"id": str(n["id"]), "row": int(n["row"]), "col": int(n["col"]), "type": str(n["type"]),
		"next": next, "hidden": bool(n["hidden"]), "fights": int(n["fights"])}
