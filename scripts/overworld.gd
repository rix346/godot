extends RefCounted
## The overworld: the wild land outside your base. Walk off the outer edge of
## a plot you bought (see base.gd) and you're out in it. It's part of your run,
## like the dungeon: XP, level-ups and coins count, what you gather or find
## you carry home (and lose if you die first), and dying out there ends the
## run.
##
## It comes in regions, each made at random when you get there (generate):
## grass, dirt paths, ponds, trees, rocks and ore (walk into them for wood,
## stone and steel), packs of enemies roaming the open, a few chests lying
## about, and structures (SITES): ruined towers, bandit camps, crypts and
## overgrown farms, each with guards inside and a chest at its heart (see
## chest_loot). The way home is a portal. Some regions have an arena where the
## Cow waits, and the portal opens in the middle of it once the Cow is beaten.
## The others have a portal standing somewhere in the open.
## Walk off any edge of the map and you travel on to a new region, made from
## scratch: the old one is gone for good, and the new one's enemies are
## REGION_STEP depths stronger.
## main.gd keeps the region on the map; this script makes it, reads it back
## from a saved run, and rolls what's in the chests.

const Farm := preload("res://scripts/farm.gd")
const Builds := preload("res://scripts/builds.gd")

const SIZE := Vector2i(120, 72)  # a region: 4 x 4 screens, the camera follows you
const REGION_STEP := 1  # each new region's enemies are as strong as one depth deeper
const ARENA_CHANCE := 0.5  # chance a region has an arena with the Cow, instead of a portal in the open
const SITE_COUNT := Vector2i(6, 8)  # structures in a region, not counting the arena
const EDGE := 3  # structures stay this many tiles from the edges of the map
const GAP := 3  # and this many from each other
const SITE_FROM := 14  # they're at least this many steps from where you arrive
const ARENA_FROM := 30  # the arena even further
const PORTAL_FROM := 40  # and a portal in the open further still, if there's room
const CLEAR := 3  # open ground all round where you arrive
const PACKS := 9  # packs of enemies roaming the open
const PACK_SIZE := Vector2i(2, 4)
const PACK_FROM := 16  # no pack starts closer to where you arrive than this
const PACK_APART := 10  # or to another pack
const WILD_CHESTS := 3  # chests lying in the open, besides the ones in structures
const CHEST_FROM := 12
const PONDS := Vector2i(3, 6)
const POND_SIZE := Vector2i(12, 40)  # tiles of water in a pond
const FOREST := 0.16  # share of a region in clumps of trees
const CLUMP := Vector2i(6, 24)  # trees in a clump
const ROCKS := 36  # rocks in a region, in clumps of 2 to 4
const ORE_VEINS := 4  # veins of ore in a region
const ORE_VEIN := 4  # ore in a vein
const TRIES := 30  # goes at making a region before it's made without ponds
const NOWHERE := Vector2i(-100000, -100000)  # main.gd's "no tile"
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## A region is rows of characters, one per tile, like base.gd's LAYOUT.
## Ground you can walk on, and its art (art/<name>.png):
const GROUND := {".": "ow_grass", ":": "ow_path", ",": "ruin_floor", "_": "arena_floor", "=": "field"}
## Walls, and their art:
const WALLS := {"#": "ruin_wall", "%": "crypt_wall", "|": "base_wall", "+": "fence", "A": "arena_wall"}
## Things standing on the ground that you can't walk through. Trees, rocks
## and ore you can clear for materials, like in your base.
const PROPS := {"T": "tree", "R": "rock", "I": "ore", "~": "water", "^": "tent", "g": "grave"}
const CHEST := "C"
## Every tile on the minimap (and drawn without art, if there's none).
const COLORS := {
	".": Color(0.2, 0.45, 0.36), ":": Color(0.6, 0.48, 0.32), ",": Color(0.47, 0.41, 0.34),
	"_": Color(0.78, 0.68, 0.5), "=": Color(0.44, 0.27, 0.2),
	"#": Color(0.38, 0.4, 0.46), "%": Color(0.27, 0.21, 0.34), "|": Color(0.62, 0.4, 0.22),
	"+": Color(0.66, 0.46, 0.26), "A": Color(0.9, 0.82, 0.62),
	"T": Color(0.1, 0.3, 0.17), "R": Color(0.56, 0.56, 0.58), "I": Color(0.33, 0.36, 0.43),
	"~": Color(0.17, 0.4, 0.75), "^": Color(0.8, 0.72, 0.52), "g": Color(0.6, 0.62, 0.68),
	"C": Color(1.0, 0.84, 0.3),
}

## The structures. Each is drawn below with its door at the bottom, and turned
## and flipped at random when it's put on the map:
##   .  ground left as it is (grass)    #  the structure's wall
##   ,  the structure's floor           D  a door (floor, and where paths lead)
##   C  a chest                         e  a guard, E an elite guard
##   B  the boss (the Cow)              ^  a tent     g  a grave
## `ruin` is the share of its walls that have fallen down. `guards` are the
## enemies (enemy.gd KINDS) its guards are picked from.
const SITES := {
	tower = {name = "ruined tower", wall = "#", floor = ",", ruin = 0.2, guards = ["Wraith", "Bat"], rows = [
		"....###....",
		"..##,,,##..",
		".#,,,,,,,#.",
		".#,,,e,,,#.",
		"#,,,,,,,,,#",
		"#,,e,C,e,,#",
		"#,,,,,,,,,#",
		".#,,,,,,,#.",
		".#,,,e,,,#.",
		"..##,,,##..",
		"....#D#....",
	]},
	camp = {name = "bandit camp", wall = "|", floor = ":", guards = ["Archer", "Orc", "Goblin"], rows = [
		".|||||||||||.",
		"||^,,,,,,,^||",
		"|,,,,e,,,,,,|",
		"|,,,,,,,,e,,|",
		"D,,e,,C,,,,,D",
		"|,,,,,,,e,,,|",
		"|,,,,,,,,,,,|",
		"||^,,,,,,,^||",
		".|||||D|||||.",
	]},
	crypt = {name = "crypt", wall = "%", floor = ",", guards = ["Spider", "Wraith"], rows = [
		"g.g.....g.g",
		"...........",
		"g.%%%%%%%.g",
		"..%,,,,,%..",
		"g.%,E,e,%.g",
		"..%,,C,,%..",
		"g.%,e,,,%.g",
		"..%,,,,,%..",
		"g.%%%D%%%.g",
		"...........",
		"g.g.....g.g",
	]},
	farm = {name = "overgrown farm", wall = "+", floor = "=", guards = ["Rat", "Goblin"], rows = [
		"++++++D++++++",
		"+===========+",
		"+==e========+",
		"+=====C=====+",
		"+========e==+",
		"+===e=======+",
		"+===========+",
		"++++++++++D++",
	]},
	arena = {name = "arena", wall = "A", floor = "_", guards = [], rows = [
		"....AAAAAAAAA....",
		"..AA_________AA..",
		".A_____________A.",
		".A_____________A.",
		"A_______________A",
		"A_______________A",
		"D_______B_______D",
		"A_______________A",
		"A_______________A",
		".A_____________A.",
		".A_____________A.",
		"..AA_________AA..",
		"....AAAADAAAA....",
	]},
}
const KINDS := ["tower", "camp", "crypt", "farm"]  # the structures with chests (the arena has none)


## A new region, for when you arrive at `arrive` (on its edge). With
## `with_arena` it has an arena with the Cow in it, if there's room. Returns:
## - rows: the map (see GROUND, WALLS and PROPS)
## - sites: [{kind, rect}] for each structure
## - chests: cell -> {kind (the structure's, or "wild"), open = false}
## - guards: [{cell, kind, elite}] for the structures' guards
## - packs: [[cells]] for the packs of enemies in the open
## - boss: the Cow's cell in the arena, or NOWHERE
## - arena: the arena's tiles, or an empty Rect2i
## - portal: the portal home's cell when there's no arena, else NOWHERE
## No water ever cuts any ground off (trees, rocks and ore can be cleared).
static func generate(arrive: Vector2i, with_arena: bool) -> Dictionary:
	var world := {}
	for attempt in TRIES:
		world = _make(arrive, with_arena, attempt < TRIES - 1)
		if _all_connected(world.grid, arrive):
			break
	var rows: Array[String] = []
	for row in world.grid:
		rows.append("".join(row))
	world.rows = rows
	world.erase("grid")
	return world


## One go at a region (see generate): structures first, then the paths
## between their doors, then ponds, trees, rocks and ore around them, then
## the chests in the open, the portal and the packs of enemies.
static func _make(arrive: Vector2i, with_arena: bool, ponds: bool) -> Dictionary:
	var grid := []
	for y in SIZE.y:
		var row := []
		row.resize(SIZE.x)
		row.fill(".")
		grid.append(row)
	var w := {grid = grid, sites = [], chests = {}, guards = [], packs = [], boss = NOWHERE, arena = Rect2i(), portal = NOWHERE}
	var kinds := []
	var count := randi_range(SITE_COUNT.x, SITE_COUNT.y)
	while kinds.size() < count:  # a bit of everything, in a random order
		var more := KINDS.duplicate()
		more.shuffle()
		kinds.append_array(more)
	kinds = kinds.slice(0, count)
	if with_arena:
		kinds.push_front("arena")  # first, while there's the most room for it
	var doors := []
	for kind in kinds:
		_place_site(w, kind, arrive, doors)
	_lay_paths(w, doors, arrive)
	# Nothing grows on the structures or right round them, or where you arrive.
	var taken := {}
	for site in w.sites:
		var r: Rect2i = site.rect.grow(1)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				taken[Vector2i(x, y)] = true
	for y in range(-CLEAR, CLEAR + 1):
		for x in range(-CLEAR, CLEAR + 1):
			taken[arrive + Vector2i(x, y)] = true
	if ponds:
		for i in randi_range(PONDS.x, PONDS.y):
			_grow(grid, taken, "~", _spot(grid, taken, arrive, CLEAR + 4, 3), randi_range(POND_SIZE.x, POND_SIZE.y), 2)
	var trees := int(SIZE.x * SIZE.y * FOREST)
	while trees > 0:
		var clump := mini(trees, randi_range(CLUMP.x, CLUMP.y))
		_grow(grid, taken, "T", _spot(grid, taken, arrive, 0, 0), clump, 0)
		trees -= clump
	var rocks := ROCKS
	while rocks > 0:
		var clump := mini(rocks, randi_range(2, 4))
		_grow(grid, taken, "R", _spot(grid, taken, arrive, 0, 1), clump, 1)
		rocks -= clump
	for i in ORE_VEINS:
		_grow(grid, taken, "I", _spot(grid, taken, arrive, 0, 1), ORE_VEIN, 1)
	# Chests in the open, away from the others.
	var wild := 0
	for attempt in 100:
		if wild == WILD_CHESTS:
			break
		var c := _spot(grid, taken, arrive, CHEST_FROM, 2)
		if c == NOWHERE:
			break
		if w.chests.keys().any(func(o): return _dist(o, c) < CHEST_FROM):
			continue
		grid[c.y][c.x] = CHEST
		w.chests[c] = {kind = "wild", open = false}
		taken[c] = true
		wild += 1
	if not w.arena.has_area():  # with an arena, the portal opens in it once the Cow is beaten
		w.portal = _spot(grid, taken, arrive, PORTAL_FROM, 2)
		if w.portal == NOWHERE:
			w.portal = _farthest(grid, taken, arrive)
		taken[w.portal] = true
	# Packs of enemies in the open, away from you and from each other.
	var centres := []
	for i in PACKS:
		var c := NOWHERE
		for attempt in 30:
			var spot := _spot(grid, taken, arrive, PACK_FROM, 2)
			if spot != NOWHERE and centres.all(func(o): return _dist(o, spot) >= PACK_APART):
				c = spot
				break
		if c == NOWHERE:
			continue
		centres.append(c)
		var pack := [c]
		var around := []
		for y in range(-1, 2):
			for x in range(-1, 2):
				around.append(c + Vector2i(x, y))
		around.shuffle()
		var size := randi_range(PACK_SIZE.x, PACK_SIZE.y)
		for n in around:
			if pack.size() >= size:
				break
			if n != c and _inside(n) and grid[n.y][n.x] == "." and not taken.has(n):
				pack.append(n)
		w.packs.append(pack)
	return w


## Puts a structure of `kind` (see SITES) somewhere it fits: inside the map,
## not near another one, and not near where you arrive. Turned and flipped at
## random. Skipped if there's no room left.
static func _place_site(w: Dictionary, kind: String, arrive: Vector2i, doors: Array) -> void:
	var rows: Array = SITES[kind].rows
	for i in randi() % 4:
		rows = _turned(rows)
	if randf() < 0.5:
		rows = rows.map(func(r): return r.reverse())
	var size := Vector2i(rows[0].length(), rows.size())
	var far := ARENA_FROM if kind == "arena" else SITE_FROM
	for attempt in 80:
		var at := Vector2i(randi_range(EDGE, SIZE.x - size.x - EDGE), randi_range(EDGE, SIZE.y - size.y - EDGE))
		var rect := Rect2i(at, size)
		if w.sites.any(func(s): return s.rect.grow(GAP).intersects(rect)):
			continue
		if _dist(arrive, arrive.clamp(rect.position, rect.end - Vector2i.ONE)) < far:
			continue
		_stamp(w, kind, rows, rect, doors)
		return


## Draws structure `kind` from `rows` onto the map at `rect` (see SITES), and
## notes its chest, guards, boss and doors.
static func _stamp(w: Dictionary, kind: String, rows: Array, rect: Rect2i, doors: Array) -> void:
	var info: Dictionary = SITES[kind]
	w.sites.append({kind = kind, rect = rect})
	if kind == "arena":
		w.arena = rect
	for y in rect.size.y:
		for x in rect.size.x:
			var ch: String = rows[y][x]
			var c := rect.position + Vector2i(x, y)
			if ch == ".":
				continue
			var put := ch
			if ch == "#":
				put = info.floor if randf() < info.get("ruin", 0.0) else info.wall
			elif ch in [",", "e", "E", "B", "D"]:
				put = info.floor
			w.grid[c.y][c.x] = put
			if ch == "C":
				w.chests[c] = {kind = kind, open = false}
			elif ch == "e" or ch == "E":
				w.guards.append({cell = c, kind = kind, elite = ch == "E"})
			elif ch == "B":
				w.boss = c
			elif ch == "D":
				for d in DIRS:
					if not rect.has_point(c + d):
						doors.append(c + d)


## `rows` turned a quarter round, clockwise.
static func _turned(rows: Array) -> Array:
	var out := []
	for x in rows[0].length():
		var row := ""
		for y in range(rows.size() - 1, -1, -1):
			row += rows[y][x]
		out.append(row)
	return out


## Dirt paths joining the structures' doors, west to east, and one from where
## you arrive to the nearest door, so there's a trail to follow. They go round
## the structures' insides, never through.
static func _lay_paths(w: Dictionary, doors: Array, arrive: Vector2i) -> void:
	if doors.is_empty():
		return
	var stops := doors.duplicate()
	stops.sort_custom(func(a, b): return a.x < b.x)
	for i in range(1, stops.size()):
		_path(w, stops[i - 1], stops[i])
	var nearest: Vector2i = stops[0]
	for s in stops:
		if _dist(s, arrive) < _dist(nearest, arrive):
			nearest = s
	_path(w, arrive, nearest)


## An L-shaped dirt path from a to b, over grass only.
static func _path(w: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var corner := Vector2i(b.x, a.y) if randf() < 0.5 else Vector2i(a.x, b.y)
	for leg in [[a, corner], [corner, b]]:
		var c: Vector2i = leg[0]
		var step: Vector2i = (leg[1] - c).sign()
		while true:
			if _inside(c) and w.grid[c.y][c.x] == "." and not w.sites.any(func(s): return s.rect.has_point(c)):
				w.grid[c.y][c.x] = ":"
			if c == leg[1]:
				break
			c += step


## Puts `count` of `ch` on open grass, wandering from `start`, staying
## `margin` tiles from the edges and off the `taken` tiles.
static func _grow(grid: Array, taken: Dictionary, ch: String, start: Vector2i, count: int, margin: int) -> void:
	if start == NOWHERE:
		return
	var lo := Vector2i(margin, margin)
	var hi := SIZE - Vector2i(margin + 1, margin + 1)
	var c := start.clamp(lo, hi)
	for step in count * 8:
		if grid[c.y][c.x] == "." and not taken.has(c):
			grid[c.y][c.x] = ch
			count -= 1
			if count == 0:
				return
		c = (c + DIRS.pick_random()).clamp(lo, hi)


## A random tile of open grass, at least `far` steps from `arrive` and
## `margin` tiles from the edges, not on a `taken` tile. NOWHERE if none turns up.
static func _spot(grid: Array, taken: Dictionary, arrive: Vector2i, far: int, margin: int) -> Vector2i:
	for attempt in 300:
		var c := Vector2i(randi_range(margin, SIZE.x - 1 - margin), randi_range(margin, SIZE.y - 1 - margin))
		if grid[c.y][c.x] == "." and not taken.has(c) and _dist(c, arrive) >= far:
			return c
	return NOWHERE


## The tile of open grass furthest from `arrive` (where the portal goes when
## nowhere is far enough).
static func _farthest(grid: Array, taken: Dictionary, arrive: Vector2i) -> Vector2i:
	var best := arrive
	for y in SIZE.y:
		for x in SIZE.x:
			var c := Vector2i(x, y)
			if grid[y][x] == "." and not taken.has(c) and _dist(c, arrive) > _dist(best, arrive):
				best = c
	return best


## True if you can reach every tile you can stand on from `arrive`, going
## through trees, rocks and ore (you can clear them) but not walls, water,
## tents, graves or chests.
static func _all_connected(grid: Array, arrive: Vector2i) -> bool:
	var total := 0
	for row in grid:
		for ch in row:
			if _passable(ch):
				total += 1
	if not _passable(grid[arrive.y][arrive.x]):
		return false
	var reached := {arrive: true}
	var todo := [arrive]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in DIRS:
			var n: Vector2i = c + d
			if _inside(n) and not reached.has(n) and _passable(grid[n.y][n.x]):
				reached[n] = true
				todo.append(n)
	return reached.size() == total


static func _passable(ch: String) -> bool:
	return GROUND.has(ch) or ch in ["T", "R", "I"]


static func _inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE.x and c.y < SIZE.y


static func _dist(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## The region in `rows` (from generate, or a saved run) the way main.gd keeps
## it: {floor = the tiles you can walk on (cell -> true), ground = cell -> its
## GROUND character where it isn't grass (under trees, tents and chests too:
## the ground most of their neighbours have), walls = cell -> its WALLS
## character, props = cell -> "tree", "rock"... (PROPS), chests = the cells
## with a chest}. {} if the rows aren't a SIZE map of tiles.
static func read(rows) -> Dictionary:
	if typeof(rows) != TYPE_ARRAY or rows.size() != SIZE.y:
		return {}
	var out := {floor = {}, ground = {}, walls = {}, props = {}, chests = []}
	var under := []
	for y in SIZE.y:
		if typeof(rows[y]) != TYPE_STRING or rows[y].length() != SIZE.x:
			return {}
		var row: String = rows[y]
		for x in SIZE.x:
			var ch := row[x]
			var c := Vector2i(x, y)
			if GROUND.has(ch):
				out.floor[c] = true
				if ch != ".":
					out.ground[c] = ch
			elif WALLS.has(ch):
				out.walls[c] = ch
			elif PROPS.has(ch):
				out.props[c] = PROPS[ch]
				under.append(c)
			elif ch == CHEST:
				out.chests.append(c)
				under.append(c)
			else:
				return {}
	for c in under:
		var g := ground_around(c, out.floor, out.ground)
		if g != ".":
			out.ground[c] = g
	return out


## The ground most of the tiles next to `c` have ("." for grass): what's
## under a tree, a tent or a chest, or a wall that was broken.
static func ground_around(c: Vector2i, floor: Dictionary, ground: Dictionary) -> String:
	var votes := {}
	for d in DIRS:
		if floor.has(c + d):
			var g: String = ground.get(c + d, ".")
			votes[g] = votes.get(g, 0) + 1
	var best := "."
	for g in votes:
		if votes[g] > votes.get(best, 0):
			best = g
	return best


## Where you arrive when you walk off the map at `from` going `dir`, out of
## `area` (all your land, or the region you're leaving): on the far side of
## the new region, as far along its edge as you were along `area`'s.
static func arrival(from: Vector2i, dir: Vector2i, area: Rect2i) -> Vector2i:
	var span := Vector2(maxi(1, area.size.x - 1), maxi(1, area.size.y - 1))
	var along := Vector2(from - area.position) / span
	var at := Vector2i((along * Vector2(SIZE - Vector2i.ONE)).round()).clamp(Vector2i.ZERO, SIZE - Vector2i.ONE)
	if dir == Vector2i.RIGHT:
		at.x = 0
	elif dir == Vector2i.LEFT:
		at.x = SIZE.x - 1
	elif dir == Vector2i.DOWN:
		at.y = 0
	elif dir == Vector2i.UP:
		at.y = SIZE.y - 1
	return at


## What's in a chest, by where it stands (`kind`: a SITES key, or "wild" for
## one lying in the open), in a region whose enemies are as strong as on
## depth `strength`: {coins, materials (wood, stone, steel, obsidian), seeds
## and food (see farm.gd), and card: true for a free card to pick}.
## - ruined tower: coins and a card
## - bandit camp: coins, steel and stone
## - crypt: coins and obsidian
## - overgrown farm: a few coins, seeds and food
## - in the open: coins, wood and maybe stone, steel or obsidian (whatever
##   enemies drop on that depth, see builds.gd)
static func chest_loot(kind: String, strength: int) -> Dictionary:
	var loot := {coins = 0, materials = {}, seeds = {}, food = {}, card = false}
	match kind:
		"tower":
			loot.coins = 4 + strength
			loot.card = true
		"camp":
			loot.coins = 3 + strength / 2
			loot.materials = {steel = 2 + strength / 4, stone = randi_range(2, 4)}
		"crypt":
			loot.coins = 3 + strength / 2
			loot.materials = {obsidian = 1 + strength / 6}
		"farm":
			loot.coins = randi_range(1, 3)
			var kinds := Farm.SEEDS.keys()
			kinds.shuffle()
			for s in kinds.slice(0, 2):
				loot.seeds[s] = randi_range(2, 3)
			loot.food[Farm.FOODS.keys().pick_random()] = randi_range(1, 2)
		_:
			loot.coins = randi_range(2, 4) + strength / 3
			loot.materials = {wood = randi_range(3, 6)}
			var m := Builds.roll_material(strength)
			if m != "":
				loot.materials[m] = randi_range(1, 2)
	return loot


## "the chest in the ruined tower", "a chest lying in the open": a chest of
## `kind`, for the log.
static func chest_place(kind: String) -> String:
	return "the chest in the " + SITES[kind].name if SITES.has(kind) else "a chest lying in the open"
