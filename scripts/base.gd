extends RefCounted
## Your base: where every run starts. No fog, and you can build. The only
## enemies come with land you buy (see below).
## LAYOUT is the starting map (drawn by Rihards), one character per tile:
##   .  floor              #  wall (players can take it down)
##   T  tree (walk into it to chop it down for wood)
##   ~  water              f  campfire
##   O  the portal down to depth 1
##   @  where you appear
## Players chop trees, and add and remove walls with the mouse. Only those
## changes (and the wood) are saved, so LAYOUT can still be edited later
## without wiping anyone's base.
##
## The land: LAYOUT is the middle plot of a 3 x 3 grid of plots, each the size
## of LAYOUT. The 8 around it are bought with wood at the campfire
## (PLOT_PRICES), each next to land you already own. A bought plot gets random
## trees and water (make_plot), which are saved, and PLOT_ENEMIES enemies.
## They can follow you anywhere on your land, but each one belongs to the plot
## it came with, and is back inside it (inner_rect) when the base loads.
## Cells count from LAYOUT's top-left corner, so the plots to the west and
## north have negative cells.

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
const PROPS := {"T": "tree", "~": "water", "f": "campfire"}
## Every itch.io browser game shares one storage, so the name has to be unique.
const SAVE_PATH := "user://dungeons_to_the_bottom_base.json"
const WOOD_PER_TREE := 2  # wood you get for chopping down one tree
const WALL_COST := 1  # wood a wall costs to build; taking a wall down gives it back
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
## plot `p`: open ground with 1 or 2 ponds, clumps of trees, and forest along
## the sides that are the edge of your land. Water never cuts any ground off,
## since trees can be chopped down but water can't.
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


## What the player changed, as saved at `path`: the trees they chopped down
## ("chopped"), the walls they built ("placed", on open ground or where a tree
## was), the LAYOUT walls they took down ("removed"), their wood, the plots
## they bought ("plots": plot -> rows, see make_plot) and the enemies still on
## them ("enemies": {kind, depth, elite, hp, cell, plot}, where plot is the
## one it came with). All empty, and 0 wood, when there's no save yet.
## Anything odd in the file is skipped.
static func load_changes(path: String) -> Dictionary:
	var changes := {chopped = [], placed = [], removed = [], wood = 0, plots = {}, enemies = []}
	if not FileAccess.file_exists(path):
		return changes
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return changes
	for key in ["chopped", "placed", "removed"]:
		var cells = data.get(key, [])
		if typeof(cells) != TYPE_ARRAY:
			continue
		for v in cells:
			if _is_cell(v):
				changes[key].append(Vector2i(int(v[0]), int(v[1])))
	var wood = data.get("wood", 0)
	if typeof(wood) in [TYPE_INT, TYPE_FLOAT]:
		changes.wood = maxi(0, int(wood))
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
			if ch not in [".", "T", "~"]:
				return false
	return true


## Saves how the base differs from LAYOUT and the bought plots' rows (see
## load_changes), with the wood, the plots and `enemies` (already in the
## saved form). `props` holds the trees, water and campfire still standing.
## Returns false if the file can't be written.
static func save_changes(path: String, land: Dictionary, floor_cells: Dictionary, props: Dictionary, wood: int, enemies := []) -> bool:
	var chopped := []
	var placed := []
	var removed := []
	for p in owned(land):
		var r := plot_rect(p)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				var ch := tile(c, land)
				if ch == "T" and not props.has(c):
					chopped.append([x, y])
				if ch in [".", "T"] and not floor_cells.has(c) and not props.has(c):
					placed.append([x, y])
				elif ch == "#" and floor_cells.has(c):
					removed.append([x, y])
	var plots := {}
	for p in land:
		plots["%d,%d" % [p.x, p.y]] = land[p]
	return _write(path, {chopped = chopped, placed = placed, removed = removed, wood = wood, plots = plots, enemies = enemies})


## Puts the saved base back to LAYOUT with no wood and no land around it, as
## on your first run. Writes an empty save rather than deleting the file: the
## browser build keeps a file once it's written, but can miss a delete. False
## if it can't be written.
static func reset_save(path: String) -> bool:
	return _write(path, {chopped = [], placed = [], removed = [], wood = 0, plots = {}, enemies = []})


static func _write(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	data.version = 2
	f.store_string(JSON.stringify(data))
	f.close()
	return true
