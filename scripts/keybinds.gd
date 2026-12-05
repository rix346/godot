extends RefCounted
## The keys you can change in Options on the title screen. Each action has up
## to SLOTS keys, and a key does only one thing. While the game runs they live
## in Godot's InputMap, and every change is saved to `save_path`, so they stay
## after you quit. Esc can't be changed, and neither can R (after dying and in
## the shop) or the number keys that pick a card (1-3, 1-4 at the well and
## 1-7 at the farmer).

const SAVE_PATH := "user://dungeons_to_the_bottom_keys.json"  # every itch.io browser game shares one storage, so the name has to be unique
const SLOTS := 2  # keys per action
## In the order Options lists them, with their default keys.
const ACTIONS := [
	{id = "move_up", name = "Move up", defaults = [KEY_W, KEY_UP]},
	{id = "move_down", name = "Move down", defaults = [KEY_S, KEY_DOWN]},
	{id = "move_left", name = "Move left", defaults = [KEY_A, KEY_LEFT]},
	{id = "move_right", name = "Move right", defaults = [KEY_D, KEY_RIGHT]},
	{id = "wait", name = "Wait a turn", defaults = [KEY_SPACE, KEY_PERIOD]},
	{id = "skill_1", name = "Skill 1", defaults = [KEY_1]},
	{id = "skill_2", name = "Skill 2", defaults = [KEY_2]},
	{id = "skill_3", name = "Skill 3", defaults = [KEY_3]},
	{id = "eat", name = "Eat", defaults = [KEY_E]},
]
const MOVES := {"move_up": Vector2i.UP, "move_down": Vector2i.DOWN, "move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT}
const SKILLS := ["skill_1", "skill_2", "skill_3"]  # the player's skills, first one first

static var save_path := SAVE_PATH  # the tests use their own file


## Puts the default keys in the InputMap, then your saved changes on top.
## The title screen and the game both call it; after the first time it does
## nothing, since the InputMap stays until you quit.
static func setup() -> void:
	if InputMap.has_action(ACTIONS[0].id):
		return
	reset(false)
	load_saved()


## Loads the keys saved at `save_path`, skipping anything odd in the file.
## An action that isn't in the file (a newer version of the game can add
## some) keeps its default keys, minus any the file gives to other actions.
static func load_saved() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("keys")) != TYPE_DICTIONARY:
		return
	var saved := {}  # action id -> its keys from the file
	var used := []  # every key the file gives out
	for a in ACTIONS:
		var list = data["keys"].get(a.id)
		if typeof(list) != TYPE_ARRAY:
			continue
		var found := []
		for k in list:
			if typeof(k) in [TYPE_INT, TYPE_FLOAT] and int(k) > 0 and int(k) != KEY_ESCAPE and int(k) not in used and found.size() < SLOTS:
				found.append(int(k))
				used.append(int(k))
		saved[a.id] = found
	for a in ACTIONS:
		var now: Array = saved.get(a.id, keys(a.id))
		_set_keys(a.id, now.filter(func(k): return saved.has(a.id) or k not in used))


## Writes every action's keys to `save_path`. False if it can't be written.
static func save() -> bool:
	var all := {}
	for a in ACTIONS:
		all[a.id] = keys(a.id)
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({version = 1, keys = all}))
	f.close()
	return true


## Back to the default keys, and saves them unless `save_now` is false.
static func reset(save_now := true) -> void:
	for a in ACTIONS:
		_set_keys(a.id, a.defaults)
	if save_now:
		save()


## The keys bound to `action`, first slot first.
static func keys(action: String) -> Array:
	var found := []
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				found.append(ev.keycode)
	return found


## Puts `key` in slot `slot` of `action`, in place of the key that was there,
## and saves. A key does only one thing, so it comes off any other action
## (or this action's other slot) first. Returns the id of the other action it
## came off, or "" if it was free.
static func bind(action: String, slot: int, key: int) -> String:
	var taken_from := ""
	for a in ACTIONS:
		var had := keys(a.id)
		if a.id != action and key in had:
			had.erase(key)
			_set_keys(a.id, had)
			taken_from = a.id
	var had := keys(action)
	var slots := []  # 0 for an empty slot
	for i in SLOTS:
		var k: int = had[i] if i < had.size() else 0
		slots.append(0 if k == key else k)
	slots[slot] = key
	_set_keys(action, slots.filter(func(k): return k != 0))  # a key in a later slot moves up
	save()
	return taken_from


## Takes the key out of slot `slot` of `action` and saves. A key in a later
## slot moves up.
static func unbind(action: String, slot: int) -> void:
	var now := keys(action)
	if slot < now.size():
		now.remove_at(slot)
		_set_keys(action, now)
		save()


## The action `key` does, or "" if none.
static func action_of(key: int) -> String:
	if key == 0:
		return ""
	for a in ACTIONS:
		if key in keys(a.id):
			return a.id
	return ""


## The name Options shows for `action`, like "Move up".
static func action_name(action: String) -> String:
	for a in ACTIONS:
		if a.id == action:
			return a.name
	return action


## The way a move key goes, or Vector2i.ZERO for any other key.
static func direction(key: int) -> Vector2i:
	return MOVES.get(action_of(key), Vector2i.ZERO)


## True if every action has its default keys.
static func is_default() -> bool:
	for a in ACTIONS:
		if keys(a.id) != a.defaults:
			return false
	return true


## A key's name as the game shows it: "W", "1", "." or "Space", "Up", ...
static func key_name(key: int) -> String:
	if key > KEY_SPACE and key < 127:
		return String.chr(key)
	return OS.get_keycode_string(key)


## The name of the first key of `action`, or "-" if it has none.
static func label(action: String) -> String:
	var k := keys(action)
	return key_name(k[0]) if not k.is_empty() else "-"


## The controls in one line, for the log when the game starts. With the
## default keys: "W A S D (or arrows) move & attack, Space waits, 1 2 3 use
## skills, E eats."
static func hint() -> String:
	var dirs := ["move_up", "move_left", "move_down", "move_right"]  # W A S D order
	var arrows := [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]
	var firsts := []
	var names := []
	var arrows_too := true  # every direction has its arrow key in some slot
	for i in dirs.size():
		var k := keys(dirs[i])
		firsts.append(k[0] if not k.is_empty() else 0)
		names.append(label(dirs[i]))
		arrows_too = arrows_too and arrows[i] in k
	var moves := "Arrows" if firsts == arrows else " ".join(names)
	if firsts != arrows and arrows_too:
		moves += " (or arrows)"
	var skills := []
	for s in SKILLS:
		skills.append(label(s))
	return "%s move & attack, %s waits, %s use skills, %s eats." % [moves, label("wait"), " ".join(skills), label("eat")]


static func _set_keys(action: String, new_keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	for k in new_keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action, ev)
