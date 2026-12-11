extends RefCounted
## Save codes, from Options on the title screen: all your progress (your
## base, your run, your stats and your keys) as one line of text to copy and
## keep somewhere safe, then paste back in later, on another computer or in
## another browser too.
## The save files go in just as they are, packed and compressed, so a code
## looks like random letters. And it's signed: it starts with a checksum of
## the rest mixed with SECRET, so a code someone changed by hand, or one cut
## off when it was copied, doesn't load. SECRET is in the game's code, so
## someone who digs through that could still make a code: this stops casual
## cheating, not a determined cheater.

const Base := preload("res://scripts/base.gd")
const Stats := preload("res://scripts/stats.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const RunSave := preload("res://scripts/run_save.gd")

const PREFIX := "DTTB1:"  # Dungeons: To The Bottom, save codes version 1
const SECRET := "c12d45c8acf56f715c2347b1"  # change it and older codes stop loading
const SIGN_BYTES := 8  # the checksum at the start of a code
const MAX_SIZE := 16 * 1024 * 1024  # bytes a code can unpack to: more is a broken one
const PARTS := ["base", "run", "stats", "keys"]  # the save files in a code
const BROKEN := "That code is broken. Copy all of it again, from the first letter to the last."


## Where each part of a code is saved. The base's file is `base_path` (the
## tests use their own), the others are where their scripts save them.
static func paths(base_path: String) -> Dictionary:
	return {base = base_path, run = RunSave.save_path, stats = Stats.save_path, keys = Keybinds.save_path}


## Your progress now as a code. A part with no file yet (no run, say) is
## empty in it.
static func make(base_path: String) -> String:
	var files := {}
	var where := paths(base_path)
	for part in PARTS:
		files[part] = FileAccess.get_file_as_string(where[part]) if FileAccess.file_exists(where[part]) else ""
	var packed := var_to_bytes(files).compress(FileAccess.COMPRESSION_DEFLATE)
	return PREFIX + Marshalls.raw_to_base64(_sign(packed) + packed)


## The save files in `code`, as {files = {base, run, stats, keys}}, or
## {error = what's wrong with it}. Spaces and line breaks in it don't matter.
static func read(code: String) -> Dictionary:
	code = RegEx.create_from_string("\\s").sub(code, "", true)
	if code.is_empty():
		return {error = "Paste a save code in the box first."}
	if not code.begins_with(PREFIX):
		return {error = "That isn't a save code from this game."}
	var body := code.substr(PREFIX.length())
	if body.length() % 4 != 0 or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(body) == null:
		return {error = BROKEN}  # not base64, as a code that's cut off isn't
	var raw := Marshalls.base64_to_raw(body)
	if raw.size() <= SIGN_BYTES:
		return {error = BROKEN}
	var packed := raw.slice(SIGN_BYTES)
	if raw.slice(0, SIGN_BYTES) != _sign(packed):
		return {error = BROKEN}
	var files = bytes_to_var(packed.decompress_dynamic(MAX_SIZE, FileAccess.COMPRESSION_DEFLATE))  # plain data only: no objects
	if typeof(files) != TYPE_DICTIONARY or not PARTS.all(func(p): return typeof(files.get(p)) == TYPE_STRING):
		return {error = BROKEN}
	return {files = files}


## Puts the progress in `files` (see read) in place of yours, and uses its
## keys from now on. A part the code has no file for is started over. False
## if something couldn't be written.
static func apply(files: Dictionary, base_path: String) -> bool:
	var ok := true
	var where := paths(base_path)
	for part in PARTS:
		var text: String = files[part]
		if text != "":
			ok = _write(where[part], text) and ok
		elif part == "base":
			ok = Base.reset_save(where.base) and ok
		elif part == "run":
			ok = RunSave.clear() and ok
		elif part == "stats":
			ok = Stats.save(Stats.START.duplicate(true)) and ok
		else:
			Keybinds.reset()
	Keybinds.reset(false)  # the code's keys, from the file just written
	Keybinds.load_saved()
	return ok


## What's in `files` (see read), in a line: "A run on depth 7 at level 9."
static func describe(files: Dictionary) -> String:
	var run := RunSave.read(files.run)
	if run.is_empty():
		return "No run in progress."
	var level = run.player.get("level", 1)
	var depth: int = run.main.depth
	var region = run.main.get("region", 0)
	var where := "in your base" if depth == 0 else "on depth %d" % depth
	if typeof(region) == TYPE_INT and region > 0:
		where = "in region %d of the overworld" % region
	return "A run %s at level %d." % [where, level if typeof(level) == TYPE_INT else 1]


static func _sign(packed: PackedByteArray) -> PackedByteArray:
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(SECRET.to_utf8_buffer())
	sha.update(packed)
	return sha.finish().slice(0, SIGN_BYTES)


static func _write(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true
