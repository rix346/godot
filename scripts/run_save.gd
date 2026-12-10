extends RefCounted
## Your run, saved so you can stop and carry on later: you (HP, level, cards,
## weapon, skills, coins), what you carry, your wishes, how deep you are, and
## the floor you're on just as it is, with its enemies, coins, stairs and the
## places you've seen. In your base the base save (base.gd) already keeps the
## land, so the run only adds where you stand, what's lying on the ground and
## a raid that's on.
## main.gd saves it a moment (IDLE_SAVE) after you stop moving, every
## AUTOSAVE_EVERY turns while you keep going, when you take the stairs or a
## light hook, when you go back to the menu or quit, and when you click away
## from the game. So closing the game, or the browser tab, loses nothing.
## Play carries on from it, and dying ends it: the save is cleared.
## It's JSON (Godot's JSON.from_native, so tiles and colours keep their types)
## with the floor's tiles as rows of text, so it can still be read.

const SAVE_PATH := "user://dungeons_to_the_bottom_run.json"  # every itch.io browser game shares one storage, so the name has to be unique
const VERSION := 1  # a save from another version doesn't load
const AUTOSAVE_EVERY := 10  # turns
const IDLE_SAVE := 0.5  # seconds after your last turn: a browser tab is closed before the game hears of it
const MAX_SIZE := 400  # tiles across or down: anything bigger in a save is a broken one

static var save_path := SAVE_PATH  # the tests use their own file


## The run saved at `save_path`, or {} if there's none, it's over, or
## anything about it is odd. A run has `main` (main.gd's RUN_VARS), `player`
## (its variables, see unit_vars) and `ground` (GROUND_VARS). In the dungeon
## it also has `floor` (FLOOR_VARS, its `tiles` and `seen` rows, see
## to_rows), `enemies` and `food`; in your base, during a raid, `raid`
## (RAID_VARS and its `raiders`).
static func load_saved() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	return read(FileAccess.get_file_as_string(save_path))


## The run in `text`, the way a save file has it, or {} (see load_saved).
static func read(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var data = json.data
	# Only what JSON.from_native wrote: a cleared save is a plain {}.
	if typeof(data) != TYPE_DICTIONARY or data.get("type") != "Dictionary":
		return {}
	var run = JSON.to_native(data)  # objects aren't allowed, so a save can't make any
	if typeof(run) != TYPE_DICTIONARY or run.get("version") != VERSION:
		return {}
	for key in ["main", "player", "ground"]:
		if typeof(run.get(key)) != TYPE_DICTIONARY:
			return {}
	var depth = run.main.get("depth")
	if typeof(depth) != TYPE_INT or depth < 0 or (depth > 0 and typeof(run.get("floor")) != TYPE_DICTIONARY):
		return {}
	return run


## True if there's a run to carry on.
static func exists() -> bool:
	return not load_saved().is_empty()


## Writes `run` to `save_path`. False if it can't be written.
static func save(run: Dictionary) -> bool:
	run.version = VERSION
	return _write(JSON.stringify(JSON.from_native(run)))


## The run is over: the save is cleared. It's written empty rather than
## deleted, since the browser build can miss a delete. False if it can't be
## written.
static func clear() -> bool:
	return _write("{}")


static func _write(text: String) -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


## Every variable a unit's scripts have (player.gd, enemy.gd, cow.gd and the
## unit.gd they all extend), so new ones are saved too. Not its art or its
## animation, which aren't saved: they're made again when it loads.
static func unit_vars(u: Object) -> Dictionary:
	var vars := {}
	for p in u.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v = u.get(p.name)
			if typeof(v) not in [TYPE_NIL, TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
				vars[p.name] = v
	return vars


## Puts saved variables back on `obj`, only the ones in `names` if it's
## given, and only where the saved value is the same type as the variable,
## so an odd save can't break anything.
static func set_vars(obj: Object, saved: Dictionary, names := []) -> void:
	for key in saved:
		var name := str(key)
		if names.is_empty() or name in names:
			var now = obj.get(name)
			if now != null and typeof(saved[key]) == typeof(now):
				obj.set(name, saved[key])


## `cells` (Vector2i -> anything) in `area` as rows of text, top to bottom:
## `on` where there's a cell, `off` where there isn't.
static func to_rows(cells: Dictionary, area: Rect2i, on := ".", off := "#") -> Array[String]:
	var rows: Array[String] = []
	for y in range(area.position.y, area.end.y):
		var row := PackedStringArray()
		for x in range(area.position.x, area.end.x):
			row.append(on if cells.has(Vector2i(x, y)) else off)
		rows.append("".join(row))
	return rows


## The cells in `rows` (see to_rows) that are `on`, as Vector2i -> true. {}
## unless there's a row for every line of `area`, each as long as it's wide.
static func from_rows(rows, area: Rect2i, on := ".") -> Dictionary:
	if typeof(rows) != TYPE_ARRAY or rows.size() != area.size.y:
		return {}
	var cells := {}
	for y in rows.size():
		if typeof(rows[y]) != TYPE_STRING or rows[y].length() != area.size.x:
			return {}
		var row: String = rows[y]
		for x in row.length():
			if row[x] == on:
				cells[area.position + Vector2i(x, y)] = true
	return cells
