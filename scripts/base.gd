extends RefCounted
## Your base: where every run starts. No fog, and you can build. The only
## enemies come with land you buy (see below).
## LAYOUT is the starting map (drawn by Rihards), one character per tile:
##   .  floor              #  wall (a wooden one: players can take it down)
##   T  tree (walk into it to chop it down for wood)
##   R  rock (walk into it for stone)
##   I  ore (walk into it for steel)
##   ~  water              f  campfire
##   O  the portal down to depth 1
##   @  where you appear
## Players chop trees, mine rocks and ore, and build with the mouse (see
## builds.gd): walls, gates, spikes and barricades, more campfires, a
## crafting table, soil on water, and moving the portal and the spot where
## they appear. They plant seeds too (see farm.gd). Only those changes (and
## their materials, seeds, crops and food) are saved, so LAYOUT can still be
## edited later without wiping anyone's base.
##
## The land: LAYOUT is the middle plot of a 3 x 3 grid of plots, each the size
## of LAYOUT. The 8 around it are bought with wood at the campfire
## (PLOT_PRICES), each next to land you already own. A bought plot gets random
## trees, water, rocks and ore (make_plot), which are saved, and PLOT_ENEMIES
## enemies. They can follow you anywhere on your land, but each one belongs to
## the plot it came with, and is back inside it (inner_rect) when the base
## loads. Cells count from LAYOUT's top-left corner, so the plots to the west
## and north have negative cells.

const Builds := preload("res://scripts/builds.gd")
const Farm := preload("res://scripts/farm.gd")

const LAYOUT: Array[String] = [
	"TTTT.....TT.....TTT......TTTTT",
	"TTT..............T.........TTT",
	"TT..#######.TT.......TT.....TT",
	"T...#.....#.........TT...TT..T",
	"....#.@...#.....T.........TT..",
	"....#.....#....TTT............",
	"....#.....#........TT.........",
	"....##.####.TT....TT...#.#....",
	"T...........TT..........O.....",
	"TT.....................#.#....",
	"T.............................",
	"........f......T.............T",
	"....~~........TTT.....T.....TT",
	"...~~~~.......TTTT...TTT......",
	"...~~~~.........T....T........",
	"T...~~...T...T...............T",
	"TT......TT..........T......TTT",
	"TTTT.......TT......TT.....TTTT",
]
## Things you can't walk through or build over. Their art is art/<name>.png.
const PROPS := {"T": "tree", "~": "water", "f": "campfire", "R": "rock", "I": "ore"}
## Every itch.io browser game shares one storage, so the name has to be unique.
const SAVE_PATH := "user://dungeons_to_the_bottom_base.json"
const WOOD_PER_TREE := 2  # wood you get for chopping down one tree
const STONE_PER_ROCK := 2  # stone you get for breaking one rock
const STEEL_PER_ORE := 2  # steel you get for mining one ore
## What walking into a tree, rock or ore gives you: [material, how much].
const YIELDS := {tree = ["wood", WOOD_PER_TREE], rock = ["stone", STONE_PER_ROCK], ore = ["steel", STEEL_PER_ORE]}
const PLOT := Vector2i(30, 18)  # one plot of land: the size of LAYOUT, one screen
const HOME := Vector2i.ZERO  # LAYOUT's plot; the ones around it go from (-1, -1) to (1, 1)
const PLOT_PRICES := [50, 100, 250, 500, 1000, 2500, 5000, 10000]  # wood for the 1st, 2nd, 3rd... plot you buy
## Enemies on a plot when you buy it. They're as strong as the enemies on the
## depth that matches your level then, and once killed they're gone for good.
const PLOT_ENEMIES := 6
const PLOT_NAMES := {
	Vector2i(-1, -1): "north-west", Vector2i(0, -1): "north", Vector2i(1, -1): "north-east",
	Vector2i(-1, 0): "west", Vector2i(1, 0): "east",
	Vector2i(-1, 1): "south-west", Vector2i(0, 1): "south", Vector2i(1, 1): "south-east",
}
const PLOT_TREES := 0.12  # share of a new plot in clumps of trees, besides the forest along the edge of your land
const FOREST := [0.75, 0.45, 0.2, 0.08]  # chance of a tree 0, 1, 2 and 3 tiles in from the edge of your land
const POND_SIZE := Vector2i(8, 18)  # tiles of water in each of a new plot's 1 or 2 ponds
const SHORE := 3  # ponds and enemies stay this many tiles from a new plot's sides
const PLOT_ROCKS := 10  # rocks on a new plot, in clumps of 2 to 4
const PLOT_ORE := 4  # ore on a new plot, in one vein


## The map character at `cell`: from LAYOUT, or from the rows of the plot
## it's on in `land` (bought plot -> rows, see make_plot). "" on land you
## don't own.
static func tile(cell: Vector2i, land := {}) -> String:
	var p := plot_of(cell)
	var rows: Array = []
	if p == HOME:
		rows = LAYOUT
	elif land.has(p):
		rows = land[p]
	if rows.is_empty():
		return ""
	var at := cell - p * PLOT
	return rows[at.y][at.x]


## The plot `cell` is on (HOME for LAYOUT's cells).
static func plot_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / PLOT.x), floori(float(cell.y) / PLOT.y))


## The cells of plot `p`.
static func plot_rect(p: Vector2i) -> Rect2i:
	return Rect2i(p * PLOT, PLOT)


## All 9 plots: LAYOUT's and the 8 around it. Walking off its edge, from
## land you bought, takes you out into the overworld (see overworld.gd).
static func all_land() -> Rect2i:
	return Rect2i(plot_rect(Vector2i(-1, -1)).position, PLOT * 3)


## The plots you own: HOME and the ones you bought.
static func owned(land: Dictionary) -> Array:
	return [HOME] + land.keys()


## True if plot `p` is for sale: one of the 8 around LAYOUT that you don't own
## yet, next to land you do own, so you can walk onto it.
static func can_buy(p: Vector2i, land: Dictionary) -> bool:
	if not PLOT_NAMES.has(p) or land.has(p):
		return false
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if p + d == HOME or land.has(p + d):
			return true
	return false


## Wood for the next plot you buy, or -1 once you own them all.
static func price(land: Dictionary) -> int:
	return PLOT_PRICES[land.size()] if land.size() < PLOT_PRICES.size() else -1


## "the land to the north", for messages.
static func plot_name(p: Vector2i) -> String:
	return "your base" if p == HOME else "the land to the " + PLOT_NAMES.get(p, "?")


## A new plot's rows (PLOT.y strings of PLOT.x characters, like LAYOUT) for
## plot `p`: open ground with 1 or 2 ponds, clumps of trees and rocks, a vein
## of ore, and forest along the sides that are the edge of your land. Water
## never cuts any ground off, since trees, rocks and ore can be cleared but
## water can't (without soil).
static func make_plot(p: Vector2i) -> Array:
	var grid := []
	for attempt in 100:
		grid.clear()
		for y in PLOT.y:
			var row := []
			for x in PLOT.x:
				var edge := _edge_distance(p, Vector2i(x, y))
				row.append("T" if edge < FOREST.size() and randf() < FOREST[edge] else ".")
			grid.append(row)
		for i in randi_range(1, 2):
			var middle := Vector2i(randi_range(SHORE + 2, PLOT.x - SHORE - 3), randi_range(SHORE + 2, PLOT.y - SHORE - 3))
			_grow(grid, "~", middle, randi_range(POND_SIZE.x, POND_SIZE.y), SHORE)
		var trees := int(PLOT.x * PLOT.y * PLOT_TREES)
		while trees > 0:
			var clump := mini(trees, randi_range(3, 10))
			_grow(grid, "T", Vector2i(randi_range(0, PLOT.x - 1), randi_range(0, PLOT.y - 1)), clump, 0)
			trees -= clump
		var rocks := PLOT_ROCKS
		while rocks > 0:
			var clump := mini(rocks, randi_range(2, 4))
			_grow(grid, "R", _open_spot(grid), clump, 1)
			rocks -= clump
		_grow(grid, "I", _open_spot(grid), PLOT_ORE, 1)
		if _all_connected(grid):
			break
	if not _all_connected(grid):
		# Practically never happens: then the plot gets no ponds.
		for row in grid:
			for x in row.size():
				if row[x] == "~":
					row[x] = "."
	var rows := []
	for row in grid:
		rows.append("".join(row))
	return rows


## Tiles from `at` (in plot `p`) to the nearest side of the plot that's the
## edge of your land, or 99 if none of its sides is.
static func _edge_distance(p: Vector2i, at: Vector2i) -> int:
	var d := 99
	if p.x == -1:
		d = mini(d, at.x)
	if p.x == 1:
		d = mini(d, PLOT.x - 1 - at.x)
	if p.y == -1:
		d = mini(d, at.y)
	if p.y == 1:
		d = mini(d, PLOT.y - 1 - at.y)
	return d


## A random tile of open ground, not on the plot's sides: where a clump of
## rocks or a vein of ore starts, so each one gets at least one.
static func _open_spot(grid: Array) -> Vector2i:
	var open := []
	for y in range(1, PLOT.y - 1):
		for x in range(1, PLOT.x - 1):
			if grid[y][x] == ".":
				open.append(Vector2i(x, y))
	return open.pick_random() if not open.is_empty() else PLOT / 2


## Puts `count` of `ch` on open ground, wandering from `start`, and staying
## `margin` tiles from the plot's sides.
static func _grow(grid: Array, ch: String, start: Vector2i, count: int, margin: int) -> void:
	var lo := Vector2i(margin, margin)
	var hi := PLOT - Vector2i(margin + 1, margin + 1)
	var c := start.clamp(lo, hi)
	for step in count * 8:
		if grid[c.y][c.x] == ".":
			grid[c.y][c.x] = ch
			count -= 1
			if count == 0:
				return
		c = (c + [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].pick_random()).clamp(lo, hi)


## True if every tile that isn't water can be reached from every other one.
static func _all_connected(grid: Array) -> bool:
	var dry := []
	for y in PLOT.y:
		for x in PLOT.x:
			if grid[y][x] != "~":
				dry.append(Vector2i(x, y))
	var reached := {dry[0]: true}
	var todo := [dry[0]]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if Rect2i(Vector2i.ZERO, PLOT).has_point(n) and not reached.has(n) and grid[n.y][n.x] != "~":
				reached[n] = true
				todo.append(n)
	return reached.size() == dry.size()


## The part of plot `p` at least SHORE tiles from its sides, where its
## enemies start out, and where they're put back when the base loads.
static func inner_rect(p: Vector2i) -> Rect2i:
	return plot_rect(p).grow(-SHORE)


## Up to `count` cells (counted from the plot's corner) for a new plot's
## enemies: on open ground, away from the plot's sides and from each other.
static func plot_spawns(rows: Array, count: int) -> Array:
	var cells := []
	for y in range(SHORE, PLOT.y - SHORE):
		for x in range(SHORE, PLOT.x - SHORE):
			if rows[y][x] == ".":
				cells.append(Vector2i(x, y))
	cells.shuffle()
	var picked := []
	for c in cells:
		if picked.size() == count:
			break
		if picked.all(func(o): return maxi(absi(o.x - c.x), absi(o.y - c.y)) >= 3):
			picked.append(c)
	return picked


## What the player changed, as saved at `path`:
## - chopped: the trees, rocks and ore they cleared
## - removed: the LAYOUT walls they took down
## - filled: the water they turned into ground with soil
## - built: cell -> {kind, tier} for what they built (see builds.gd; tier is
##   "" for a campfire). Walls from saves made before there were tiers
##   ("placed") load as wooden walls.
## - spawn, portal: where they moved the spot they appear on and the portal,
##   or null if they're where LAYOUT has them
## - wood, and materials: {stone, steel, obsidian}
## - plots: the land they bought (plot -> rows, see make_plot)
## - enemies: the ones still on it, {kind, depth, elite, hp, cell, plot},
##   where plot is the one it came with
## - planted: cell -> {seed, grown} for what they planted (see farm.gd), and
##   trees: the cells of the trees their saplings grew into
## - seeds, crops and food: how many of each they have (see farm.gd). Food
##   is only in the save while it's at home: they take it into the dungeon
## - farmer: the farmer's cell while he's visiting, or null
## - away: true from when they go down the portal until they're home again
## - met_farmer: true once the farmer has given them his seeds
## All empty, and no materials, when there's no save yet. Anything odd in
## the file is skipped.
static func load_changes(path: String) -> Dictionary:
	var changes := {chopped = [], removed = [], filled = [], built = {}, spawn = null, portal = null,
		wood = 0, materials = Builds.no_materials(), plots = {}, enemies = [], planted = {}, trees = [],
		seeds = Farm.none(Farm.SEEDS), crops = Farm.none(Farm.CROPS), food = Farm.none(Farm.FOODS),
		farmer = null, away = false, met_farmer = false}
	if not FileAccess.file_exists(path):
		return changes
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return changes
	for key in ["chopped", "removed", "filled", "trees"]:
		changes[key] = _cells(data.get(key))
	for c in _cells(data.get("placed")):
		changes.built[c] = {kind = "wall", tier = "wood"}
	var built = data.get("built", [])
	if typeof(built) == TYPE_ARRAY:
		for v in built:
			if typeof(v) != TYPE_DICTIONARY or not _is_cell(v.get("cell")) or typeof(v.get("kind")) != TYPE_STRING:
				continue
			var kind: String = v.kind
			if not Builds.KINDS.has(kind) or not Builds.stands(kind):
				continue
			var tier := str(v.get("tier", "")) if Builds.KINDS[kind].tiered else ""
			if Builds.KINDS[kind].tiered and tier not in Builds.TIERS:
				continue
			changes.built[Vector2i(int(v.cell[0]), int(v.cell[1]))] = {kind = kind, tier = tier}
	for key in ["spawn", "portal", "farmer"]:
		if _is_cell(data.get(key)):
			changes[key] = Vector2i(int(data[key][0]), int(data[key][1]))
	changes.wood = _count(data.get("wood"))
	var materials = data.get("materials")
	if typeof(materials) == TYPE_DICTIONARY:
		for m in Builds.MATERIALS:
			changes.materials[m] = _count(materials.get(m))
	for key in ["seeds", "crops", "food"]:
		var pile = data.get(key)
		if typeof(pile) == TYPE_DICTIONARY:
			for id in changes[key]:
				changes[key][id] = _count(pile.get(id))
	var planted = data.get("planted", [])
	if typeof(planted) == TYPE_ARRAY:
		for v in planted:
			if typeof(v) == TYPE_DICTIONARY and _is_cell(v.get("cell")) and Farm.SEEDS.has(v.get("seed")):
				changes.planted[Vector2i(int(v.cell[0]), int(v.cell[1]))] = {seed = v.seed, grown = mini(_count(v.get("grown")), Farm.GROW)}
	changes.away = _flag(data.get("away"))
	changes.met_farmer = _flag(data.get("met_farmer"))
	var plots = data.get("plots", {})
	if typeof(plots) == TYPE_DICTIONARY:
		for key in plots:
			var p := _plot_from_key(str(key))
			if PLOT_NAMES.has(p) and _is_plot(plots[key]):
				changes.plots[p] = Array(plots[key])
	var enemies = data.get("enemies", [])
	if typeof(enemies) == TYPE_ARRAY:
		for v in enemies:
			if typeof(v) != TYPE_DICTIONARY or typeof(v.get("kind")) != TYPE_STRING or not _is_cell(v.get("cell")):
				continue
			if typeof(v.get("depth")) not in [TYPE_INT, TYPE_FLOAT] or typeof(v.get("hp")) not in [TYPE_INT, TYPE_FLOAT]:
				continue
			var cell := Vector2i(int(v.cell[0]), int(v.cell[1]))
			var came_from := Vector2i(int(v.plot[0]), int(v.plot[1])) if _is_cell(v.get("plot")) else plot_of(cell)  # saves from before "plot" was kept
			changes.enemies.append({kind = v.kind, depth = maxi(1, int(v.depth)), elite = v.get("elite") == true,
				hp = maxi(1, int(v.hp)), cell = cell, plot = came_from})
	return changes


## The cells in `v` (saved as [x, y] pairs), skipping anything that isn't one.
static func _cells(v) -> Array:
	var cells := []
	if typeof(v) == TYPE_ARRAY:
		for c in v:
			if _is_cell(c):
				cells.append(Vector2i(int(c[0]), int(c[1])))
	return cells


## A saved yes or no: false unless it's true.
static func _flag(v) -> bool:
	return typeof(v) == TYPE_BOOL and v


## A saved amount: a whole number, 0 or more.
static func _count(v) -> int:
	return maxi(0, int(v)) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0


static func _is_cell(v) -> bool:
	return typeof(v) == TYPE_ARRAY and v.size() == 2 and v.all(func(n): return typeof(n) in [TYPE_INT, TYPE_FLOAT])


## "-1,0" -> Vector2i(-1, 0), the way plots are saved. Not a plot if it's odd.
static func _plot_from_key(key: String) -> Vector2i:
	var parts := key.split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return HOME
	return Vector2i(parts[0].to_int(), parts[1].to_int())


## True for a plot's rows as make_plot makes them.
static func _is_plot(rows) -> bool:
	if typeof(rows) != TYPE_ARRAY or rows.size() != PLOT.y:
		return false
	for row in rows:
		if typeof(row) != TYPE_STRING or row.length() != PLOT.x:
			return false
		for ch in row:
			if ch not in [".", "T", "~", "R", "I"]:
				return false
	return true


## Saves how `base` differs from LAYOUT and the bought plots' rows (see
## load_changes). `base` has the land, floor_cells, props (the trees, rocks,
## ore, water and campfires standing now), built, spawn and portal (cells),
## wood, materials, enemies (already in the saved form), planted, seeds,
## crops, food, farmer (a cell or null), away and met_farmer. Returns false
## if the file can't be written.
static func save_changes(path: String, base: Dictionary) -> bool:
	var land: Dictionary = base.land
	var chopped := []
	var removed := []
	var filled := []
	var trees := []
	for p in owned(land):
		var r := plot_rect(p)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				var ch := tile(c, land)
				var prop: String = base.props.get(c, "")
				# What's there now can be something else: a campfire built where
				# a rock was, or a tree grown from a sapling.
				if ch in ["T", "R", "I"] and prop != PROPS[ch]:
					chopped.append([x, y])
				elif ch == "~" and prop != "water":
					filled.append([x, y])
				elif ch == "#" and (base.floor_cells.has(c) or prop != ""):
					removed.append([x, y])
				if prop == "tree" and ch != "T":
					trees.append([x, y])
	var built := []
	for c in base.built:
		built.append({cell = [c.x, c.y], kind = base.built[c].kind, tier = base.built[c].tier})
	var plots := {}
	for p in land:
		plots["%d,%d" % [p.x, p.y]] = land[p]
	var planted := []
	for c in base.planted:
		planted.append({cell = [c.x, c.y], seed = base.planted[c].seed, grown = base.planted[c].grown})
	var data := {chopped = chopped, removed = removed, filled = filled, built = built, wood = base.wood,
		materials = base.materials, plots = plots, enemies = base.enemies, planted = planted, trees = trees,
		seeds = base.seeds, crops = base.crops, food = base.food, away = base.away, met_farmer = base.met_farmer}
	if base.spawn != layout_cell("@"):
		data.spawn = [base.spawn.x, base.spawn.y]
	if base.portal != layout_cell("O"):
		data.portal = [base.portal.x, base.portal.y]
	if base.farmer != null:
		data.farmer = [base.farmer.x, base.farmer.y]
	return _write(path, data)


## One more floor down in the dungeon: everything planted in the base saved
## at `path` grows one stage, up to Farm.GROW. False if nothing grew (or the
## file can't be written).
static func grow(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("planted")) != TYPE_ARRAY:
		return false
	var grew := false
	for v in data.planted:
		if typeof(v) == TYPE_DICTIONARY and _count(v.get("grown")) < Farm.GROW:
			v.grown = _count(v.get("grown")) + 1
			grew = true
	return grew and _write(path, data)


## Where `ch` is in LAYOUT: "@" for the spot you appear on, "O" for the portal.
static func layout_cell(ch: String) -> Vector2i:
	for y in LAYOUT.size():
		var x := LAYOUT[y].find(ch)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i.ZERO


## Puts the saved base back to LAYOUT with no wood, no other materials, no
## land around it and nothing planted, as on your first run. Writes an empty
## save rather than deleting the file: the browser build keeps a file once
## it's written, but can miss a delete. False if it can't be written.
static func reset_save(path: String) -> bool:
	return _write(path, {chopped = [], removed = [], filled = [], built = [], wood = 0, materials = Builds.no_materials(), plots = {}, enemies = [],
		planted = [], trees = [], seeds = Farm.none(Farm.SEEDS), crops = Farm.none(Farm.CROPS), food = Farm.none(Farm.FOODS)})


static func _write(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	data.version = 4
	f.store_string(JSON.stringify(data))
	f.close()
	return true
