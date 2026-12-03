class_name SaveGame
extends RefCounted
## Keeps the current run in a JSON file in Godot's user folder, so the game
## can be closed at any moment and continued (story 59).

const PATH := "user://deaddrop_run.json"

## Where saves go; tests point this elsewhere so they never touch a real save.
static var current_path := PATH


static func save(run: RunState, path: String = "") -> bool:
	var file := FileAccess.open(_resolve(path), FileAccess.WRITE)
	if file == null:
		push_error("Could not save the run to " + _resolve(path))
		return false
	file.store_string(JSON.stringify(run.to_dict()))
	return true


static func has_save(path: String = "") -> bool:
	return FileAccess.file_exists(_resolve(path))


## The saved run, or null if there is none (or it can't be read).
static func load_run(path: String = "") -> RunState:
	if not has_save(path):
		return null
	var file := FileAccess.open(_resolve(path), FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return null
	return RunState.from_dict(parsed)


static func clear(path: String = "") -> void:
	if has_save(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_resolve(path)))


static func _resolve(path: String) -> String:
	return path if path != "" else current_path
