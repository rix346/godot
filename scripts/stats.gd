extends RefCounted
## Your stats over every run, for Stories at the campfire. main.gd counts
## them as you play and saves them to `save_path`, so they stay after you quit.

const SAVE_PATH := "user://dungeons_to_the_bottom_stats.json"  # every itch.io browser game shares one storage, so the name has to be unique
## Everything that's counted, and what it starts at. The best_ ones keep the
## best of any run. `last` is how the last run ended: {depth, region, level,
## kills, turns, by} (region is the overworld's, 0 if it ended elsewhere).
const START := {
	runs = 0, kills = 0, bosses = 0, raids = 0, coins = 0, wishes = 0, trees = 0, burned = 0,
	regions = 0, chests = 0, best_depth = 0, best_level = 1, best_kills = 0, best_turns = 0, last = {},
}

static var save_path := SAVE_PATH  # the tests use their own file


## The stats saved at `save_path`, or START if there are none yet. Anything
## odd in the file is skipped.
static func load_saved() -> Dictionary:
	var stats := START.duplicate(true)
	if not FileAccess.file_exists(save_path):
		return stats
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY:
		return stats
	for key in START:
		var v = data.get(key)
		if key == "last":
			if typeof(v) == TYPE_DICTIONARY:
				stats.last = _read_last(v)
		elif typeof(v) in [TYPE_INT, TYPE_FLOAT]:
			stats[key] = maxi(int(v), START[key])
	return stats


static func _read_last(v: Dictionary) -> Dictionary:
	var last := {}
	for key in ["depth", "level", "kills", "turns"]:
		if typeof(v.get(key)) not in [TYPE_INT, TYPE_FLOAT]:
			return {}
		last[key] = maxi(0, int(v[key]))
	last.region = maxi(0, int(v.region)) if typeof(v.get("region")) in [TYPE_INT, TYPE_FLOAT] else 0
	last.by = str(v.get("by", ""))
	return last


## Writes `stats` to `save_path`. False if it can't be written.
static func save(stats: Dictionary) -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(stats))
	f.close()
	return true


## "a Knight", "an Elite Orc", or "poison": what killed you, for the text.
static func killer(by: String) -> String:
	if by == "" or by == "poison":
		return by
	return ("an " if by[0].to_upper() in ["A", "E", "I", "O", "U"] else "a ") + by


## The last run in one line, like "Died on depth 7 at level 9, killed by a
## Knight." Empty before your first death. Depth 0 is your base, unless
## you were out in the overworld.
static func last_run(stats: Dictionary) -> String:
	var last: Dictionary = stats.last
	if last.is_empty():
		return ""
	var where := "in your base" if last.depth == 0 else "on depth %d" % last.depth
	if last.get("region", 0) > 0:
		where = "in the overworld"
	var text := "Died %s at level %d" % [where, last.level]
	if last.by != "":
		text += ", killed by %s" % killer(last.by)
	return text + ". %s in %s." % [count(last.kills, "kill"), count(last.turns, "turn")]


## "1 kill", "3 kills".
static func count(n: int, thing: String) -> String:
	return "%d %s%s" % [n, thing, "" if n == 1 else "s"]
