extends Node2D
## Game controller: builds the base and the dungeon, runs the turn loop, owns the HUD.
##
## Turn order: the player acts (move, bump-attack, wait, or skill), then every
## enemy acts once in list order. Level-ups are resolved after the round.
## Depth 0 is your base (see base.gd): every run starts there, and a light
## hook can take you back up to it in the middle of a run. You build there
## with the build bar (see builds.gd), and a totem you build calls a raid on
## it (see raids.gd). You farm there too: plant seeds, cook what you harvest
## at a crafting table, and eat it in the dungeon (see farm.gd).
## Walk off the outer edge of land you bought and you're out in the
## overworld (see overworld.gd and the Overworld part below): wild regions
## with structures to raid, and a portal somewhere to get home.
## Your run is saved as you play, so Play carries on where you left off
## (see run_save.gd and the Saving your run part below).

const Base := preload("res://scripts/base.gd")
const Unit := preload("res://scripts/unit.gd")
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Cow := preload("res://scripts/cow.gd")
const Cards := preload("res://scripts/cards.gd")
const LevelUpUI := preload("res://scripts/level_up_ui.gd")
const ShopUI := preload("res://scripts/shop_ui.gd")
const CardPickerUI := preload("res://scripts/card_picker_ui.gd")
const Wishes := preload("res://scripts/wishes.gd")
const WellUI := preload("res://scripts/well_ui.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const Stats := preload("res://scripts/stats.gd")
const CampfireUI := preload("res://scripts/campfire_ui.gd")
const Builds := preload("res://scripts/builds.gd")
const BuildBar := preload("res://scripts/build_bar.gd")
const Raids := preload("res://scripts/raids.gd")
const Farm := preload("res://scripts/farm.gd")
const CraftingUI := preload("res://scripts/crafting_ui.gd")
const FarmerUI := preload("res://scripts/farmer_ui.gd")
const RunSave := preload("res://scripts/run_save.gd")
const Overworld := preload("res://scripts/overworld.gd")

const W := 30  # the screen is W x H tiles, and so are most floors
const H := 18
const TILE := Unit.TILE
const HUD_H := 720 - H * TILE  # the bar at the bottom of the screen (in your base the build bar sits on top of it)
const MAX_ROOMS := 9  # on a W x H floor; big floors get more
const EXTRA_CORRIDORS := 2  # extra links between random rooms, so maps have loops
const MAX_ENEMIES := 20  # 3 + 2 per depth reaches this on depth 9; deeper floors get tougher, not fuller
const BIG_FLOOR_SIZE := Vector2i(60, 36)  # 4 screens: the camera follows you around it
const BIG_FLOOR_CHANCE := 0.3  # chance a normal floor is big, from BIG_FLOOR_FIRST_DEPTH on
const BIG_FLOOR_FIRST_DEPTH := 2
const BIG_FLOOR_ENEMIES := 2  # a big floor has this many times the enemies (and the cap)
const MINIMAP_TILE := 3  # pixels per tile on the minimap
const BASE_MINIMAP_TILE := 2  # in your base, which can be 3 x 3 screens
const OVERWORLD_MINIMAP_TILE := 2  # and in the overworld, which is bigger still
const DRAW_MARGIN := 6  # tiles drawn around the screen, so the camera can glide a bit before the map is redrawn
const BOSS_EVERY := 5  # every 5th depth is a cave with a boss and no other enemies
const CAVE_FILL := 0.42  # share of a boss cave that is floor
const BOSS_SPAWN_DIST := 8  # the boss starts at least this many steps from you
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const SIGHT := 7
const FIREBALL_RANGE := 6
const CHAIN_JUMP_RANGE := 3
const DASH_RANGE := 3  # Dash jumps up to this many tiles
const TRAP_TURNS := 3  # turns an enemy is stuck in a Bear Trap
const DESCEND_HEAL := 0.3  # part of max HP you get back on every trip down the stairs
const MELEE_MULT := 2  # walking into an enemy hits for 2x your attack, unless you hold a ranged weapon
const SHOP_CHANCE := 0.4  # chance a cleared floor gets a shopkeeper (from depth 2)
const SHOP_FIRST_DEPTH := 2
const WELL_CHANCE := 0.25  # chance a cleared floor gets a wishing well (from depth 2)
const WELL_FIRST_DEPTH := 2
const HOOK_CHANCE := 0.2  # chance a cleared floor gets a light hook (from depth 2); a cleared boss floor always does
const HOOK_FIRST_DEPTH := 2
const COIN_SIZE := 16  # coins on the ground are drawn at half a tile
const GOLD := Color(1.0, 0.84, 0.3)  # coins, the shop sign, and the Break Wall and building outlines
const WOOD_COLOR := Color(0.85, 0.62, 0.36)  # the "+2 wood" you see when a tree comes down
const DIRT := Color(0.42, 0.3, 0.18)  # bits flying when you fill water with soil
## "No tile": where the stairs, shopkeeper, well and light hook are before
## they show up. Not (-1, -1), which is a real tile in your base once you
## own the land to the north-west.
const NOWHERE := Vector2i(-100000, -100000)
## Your base without its art, and on the minimap and the campfire's map of your land.
const LAND_COLORS := {
	floor = Color(0.3, 0.46, 0.26), wall = Color(0.45, 0.34, 0.23), tree = Color(0.11, 0.32, 0.14),
	water = Color(0.17, 0.4, 0.75), campfire = Color(1, 0.55, 0.15), portal = Color(0.65, 0.45, 1),
	enemy = Color(1, 0.3, 0.25), rock = Color(0.56, 0.56, 0.58), ore = Color(0.33, 0.36, 0.43),
	field = Color(0.47, 0.33, 0.18),
}

enum State { PLAYER_TURN, LEVEL_UP, DEAD, SHOP, PICKER, WELL, CAMPFIRE, CRAFTING, FARMER }
## What a saved run keeps of the variables below (see _run_save()): the run's,
const RUN_VARS := ["depth", "region", "turn", "return_depth", "wishes", "carried", "carried_seeds", "free_picks",
	"eat_wait", "run_kills", "run_depth", "run_regions", "floors_without_shop", "raid_heat", "raids_called",
	"_hurt_by", "_carry_hint", "_plant_hint", "log_lines"]
## what's lying on the ground, in the dungeon and in your base,
const GROUND_VARS := ["coins", "loot", "traps"]
## the dungeon floor you're on (its tiles, the places you've seen and its
## enemies are saved on their own),
const FLOOR_VARS := ["map_w", "map_h", "map_origin", "rooms", "stairs", "shop", "shop_stock", "shop_free_reroll",
	"well", "well_used", "hook"]
## a region of the overworld you're in (its tiles, the places you've seen and
## its enemies are saved on their own),
const OVERWORLD_VARS := ["map_w", "map_h", "map_origin", "stairs", "chests", "arena", "ow_strength"]
## and a raid on your base that's on (its raiders are saved on their own).
const RAID_VARS := ["raid_wave", "raid_strength", "raid_break", "_break_from", "wall_damage"]
const _SEQ := [51, 59, 41, 49, 60, 53, 40, 50, 63, 54, 42, 97]

var state := State.PLAYER_TURN
var depth := 0  # 0 is your base, 1 and up the dungeon
var region := 0  # in the overworld: which region of it this trip (1, 2...); 0 everywhere else (depth stays 0)
var turn := 1
var map_w := W  # this floor's size in tiles: W x H, or BIG_FLOOR_SIZE on a big floor, or all the land you own in your base
var map_h := H
var map_origin := Vector2i.ZERO  # this floor's top-left tile: (0, 0), except in a base with land to the west or north
var big_floor_chance := BIG_FLOOR_CHANCE  # the tests set 0 or 1 to choose
var floor_cells := {}  # Vector2i -> true
var rooms: Array[Rect2i] = []
var visible_cells := {}  # in the player's line of sight right now
var _aim = null  # enemy picked with the mouse for a ranged weapon
var _reticle: Line2D
var seen_cells := {}  # explored on this floor; drawn dimmed when not visible
var stairs := NOWHERE
var coins := {}  # Vector2i -> coins lying on that tile
var loot := {}  # Vector2i -> the materials lying on that tile, {material: count}
var shop := NOWHERE  # the shopkeeper's tile, NOWHERE if this floor has none
var shop_stock: Array = []  # [{card, sold}] for sale on this floor
var shop_free_reroll := false  # Lucky Coin: the shop's next reroll costs nothing
var floors_without_shop := 0
var well := NOWHERE  # the wishing well's tile, NOWHERE if this floor has none
var well_used := false  # one wish per well
var well_chance := WELL_CHANCE  # the tests set 0 or 1 to choose
var wishes := {}  # wish id -> times made this run (see wishes.gd)
var hook := NOWHERE  # the light hook's tile, NOWHERE if this floor has none
var hook_chance := HOOK_CHANCE  # the tests set 0 or 1 to choose
var return_depth := 0  # in the base during a run: the depth the portal takes you back to (0 when a new run starts)
var breaking := false  # Break Wall is waiting for a direction
var dashing := false  # Dash is waiting for a direction
var traps := {}  # Vector2i -> true for each Bear Trap set on this floor
var last_step := Vector2i.ZERO  # your move this turn (zero if you didn't move); the Cow aims its charge with it
var base_props := {}  # in the base: Vector2i -> "tree", "rock", "ore", "water" or "campfire"
var base_save_path := Base.SAVE_PATH  # where the base is saved (the tests use their own file)
var wood := 0  # from chopping trees in the base and burning cards; building costs it. Saved with the base.
var materials := Builds.no_materials()  # stone, steel and obsidian in your base, for building. Saved with it.
var carried := {}  # materials picked up in the dungeon (and wood in the overworld) this run: yours once you're home, lost if you die first
var carried_seeds := {}  # seeds found in the overworld: yours once the portal takes you home, lost if you die first
var free_picks := 0  # cards to pick from chests you opened, after any level-ups
var built := {}  # in the base: Vector2i -> {kind, tier} for what you built there (see builds.gd)
var spawn_point := NOWHERE  # in the base: where you appear
var land := {}  # in the base: the plots you bought -> their rows (see base.gd)
var stats := {}  # your stats over every run, for Stories at the campfire (see stats.gd)
var run_kills := 0  # enemies killed this run
var run_depth := 0  # the deepest depth this run, 0 before you've gone down
var run_regions := 0  # regions of the overworld you've been to this run
var _hurt_by := ""  # what hit you last, so a death can say what killed you
var astar := AStarGrid2D.new()
var player: Player
var enemies: Array = []
var log_lines: Array[String] = []

var _hud: Label
var _level_ui: LevelUpUI
var _floor_tex: Texture2D
var _wall_tex: Texture2D
var _stairs_tex: Texture2D
var _coin_tex: Texture2D
var _shop_tex: Texture2D
var _well_tex: Texture2D
var _hook_tex: Texture2D
var _trap_tex: Texture2D
var _hud_layer: CanvasLayer
var _purse: TextureRect  # HUD coin icon; Coin Magnet coins fly here
var _purse_label: Label
var _shop_ui: ShopUI
var _well_ui: WellUI
var _picker: CardPickerUI
var _campfire_ui: CampfireUI
var _seq_pos := 0
var _seq_last := 0
var _overlay: Node2D  # frames drawn above the units: boss attack tiles, and in the base the tile a click builds on
var _drawn := Rect2i()  # the tiles _draw drew last time
var _camera: Camera2D  # follows you on big floors; on W x H floors it can't move
var _minimap: Control  # top-right corner, on big floors only
var _prop_tex := {}  # "tree" -> art/tree.png and so on, null where there's no file yet
var _build_hover := NOWHERE  # in the base: the tile under the mouse
var _land_tex: ImageTexture  # the minimap's picture of your land, one pixel per tile
var _build_bar: BuildBar  # in the base: what a click builds
var _loot_tex := {}  # "stone" -> art/stone.png and so on, null where there's no file yet
var _built_tex := {}  # "wall_stone" -> art/wall_stone.png and so on, loaded the first time one is drawn
var _spawn_tex: Texture2D
var _carry_hint := false  # said that materials only come home with a light hook
var raid_wave := 0  # in the base: the raid's wave, the one on now or the last one beaten (see raids.gd); 0 with no raid
var raid_strength := 1  # the depth raiders are as strong as: your level when the raid started
var raid_heat := 0  # how much harder the raid is (see raids.gd): Bad Omens and earlier raids this run
var raids_called := 0  # raids you called this run: each one makes the next one hotter
var raid_break := 0  # turns until the next wave comes, between waves
var wall_damage := {}  # in a raid: Vector2i -> the damage done to what you built there (or one of LAYOUT's walls)
var _raid_ring := {}  # in a raid: the tiles just outside your land, where raiders come in (Vector2i -> true)
var _raid_astar := AStarGrid2D.new()  # in a raid: raiders' paths, through walls when that's quicker
var _break_from := 0  # the turn the last wave was beaten: the break starts counting after it
var _totem_asked := false  # you walked into a totem: walking into it again calls a raid
var planted := {}  # in the base: Vector2i -> {seed, grown} for what you planted (see farm.gd)
var seeds := Farm.none(Farm.SEEDS)  # seeds you have, kept in your base. Saved with it.
var crops := Farm.none(Farm.CROPS)  # crops you harvested, kept in your base. Saved with it.
var food := Farm.none(Farm.FOODS)  # food you cooked: it goes with you into the dungeon, and is lost if you die there
var eat_wait := 0  # turns until you can eat again
var farmer := NOWHERE  # in the base: the farmer's tile, NOWHERE when he isn't visiting
var farmer_chance := Farm.FARMER_CHANCE  # the tests set 0 or 1 to choose
var met_farmer := false  # the farmer has given you his seeds (Farm.FARMER_GIFT)
var _crafting_ui: CraftingUI
var _farmer_ui: FarmerUI
var _farmer_tex: Texture2D
var _plant_tex := {}  # "wheat_2" -> art/plant_wheat_2.png (or a lower stage's), null where there's none
var _plant_hint := false  # said how what you plant grows
var _save_due := false  # save the run when this turn ends: you just took the stairs or a light hook
var _idle_save: Timer  # saves the run once you stop for a moment
var chests := {}  # in the overworld: Vector2i -> {kind, open} (see overworld.gd)
var ow_ground := {}  # in the overworld: Vector2i -> its ground (Overworld.GROUND) where it isn't grass
var ow_walls := {}  # in the overworld: Vector2i -> the wall there (Overworld.WALLS)
var arena := Rect2i()  # in the overworld: the arena's tiles, empty when this region has none
var ow_strength := 1  # in the overworld: the depth this region's enemies are as strong as
var arena_chance := Overworld.ARENA_CHANCE  # the tests set 0 or 1 to choose
var _edge_asked := Vector2i.ZERO  # the way you last tried to walk off the map (once more and you go)
var _ow_tex := {}  # Overworld ground and wall characters -> their art, null where there's none
var _chest_tex: Texture2D
var _chest_open_tex: Texture2D
var _ow_map: Image  # the minimap's picture of this region: what you've seen of it, one pixel per tile
var _ow_map_tex: ImageTexture
var _lit_all := false  # Night Vision has lit this whole overworld region already


func _ready() -> void:
	randomize()
	Keybinds.setup()  # the keys from Options (the title screen sets them up too)
	stats = Stats.load_saved()
	_coin_tex = _load_art("coin")
	_shop_tex = _load_art("shopkeeper")
	_well_tex = _load_art("well")
	_hook_tex = _load_art("light_hook")
	_trap_tex = _load_art("bear_trap")
	_spawn_tex = _load_art("spawn_point")
	_farmer_tex = _load_art("farmer")
	for prop in Base.PROPS.values() + Overworld.PROPS.values():
		_prop_tex[prop] = _load_art(prop)
	for ch in Overworld.GROUND:
		_ow_tex[ch] = _load_art(Overworld.GROUND[ch])
	for ch in Overworld.WALLS:
		_ow_tex[ch] = _load_art(Overworld.WALLS[ch])
	_chest_tex = _load_art("chest")
	_chest_open_tex = _load_art("chest_open")
	for m in Builds.MATERIALS:
		_loot_tex[m] = _load_art(m)
	_build_hud()
	_overlay = Node2D.new()
	_overlay.z_index = 4
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	_camera.limit_left = 0
	_camera.limit_top = 0
	add_child(_camera)
	_camera.make_current()
	player = Player.new()
	player.died.connect(_on_player_died)
	add_child(player)
	_idle_save = Timer.new()
	_idle_save.one_shot = true
	_idle_save.wait_time = RunSave.IDLE_SAVE
	_idle_save.timeout.connect(_save_run)
	add_child(_idle_save)
	var run := RunSave.load_saved()
	if not run.is_empty():
		_resume(run)
	else:
		_new_floor()
		_log(Keybinds.hint())
		if in_base():
			_log("This is your base. Walk into trees for wood. Pick something on the build bar at the bottom, then click the map to build it.")
			_log("Walk into the campfire to sit by it, and into the portal to go down to depth 1.")
			_tell_farmer()
	_refresh_hud()


## Leaving the game (back to the title, a new run, or quitting) saves your
## stats and your run. In your base it also saves where the enemies on your
## land are, and how hurt.
func _exit_tree() -> void:
	if not stats.is_empty():
		_save_stats()
	if in_base() and not enemies.is_empty():
		_save_base()
	_save_run()


## The game lost focus: you clicked away from it, maybe to close it. Your
## run is saved, just in case.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and player != null:
		_save_run()


# --- Dungeon -----------------------------------------------------------------

## The floor at `depth`: your base, a boss cave, or a dungeon floor made at
## random. In the overworld it's a new region, made round where you stand
## (only when a saved run's region couldn't be loaded).
func _new_floor() -> void:
	if in_overworld():
		_new_region(player.grid_pos.clamp(Vector2i.ZERO, Overworld.SIZE - Vector2i.ONE))
		return
	_clear_floor()
	# From depth 2 some normal floors are big. The base never is, and boss
	# caves only with the Boss Madness wish.
	var big := depth >= BIG_FLOOR_FIRST_DEPTH and randf() < big_floor_chance
	if is_boss_floor():
		big = _wish("boss_madness") > 0
	map_origin = Vector2i.ZERO
	map_w = BIG_FLOOR_SIZE.x if big else W
	map_h = BIG_FLOOR_SIZE.y if big else H
	_floor_art()
	if in_base():
		_build_base()  # its map is all the land you own
	elif is_boss_floor():
		_carve_cave()
		player.place(Vector2i(map_w / 2, map_h / 2))
		for i in 1 + _wish("boss_madness"):
			_spawn_boss()
	else:
		_carve_map()
		player.place(rooms[0].get_center())
		_spawn_enemies(mini(3 + depth * 2, MAX_ENEMIES) * (BIG_FLOOR_ENEMIES if big else 1))
		for i in _madness_bosses():
			_spawn_boss()
	_show_floor()


## Everything from the last floor gone: its enemies, coins, stairs, shop and
## so on, before the next one is made (or loaded from a saved run).
func _clear_floor() -> void:
	for e in enemies:
		e.queue_free()
	enemies.clear()
	stairs = NOWHERE
	coins.clear()
	loot.clear()
	built.clear()
	_build_hover = NOWHERE
	raid_wave = 0
	raid_break = 0
	wall_damage.clear()
	_raid_ring.clear()
	_totem_asked = false
	shop = NOWHERE
	shop_stock = []
	shop_free_reroll = false
	well = NOWHERE
	well_used = false
	hook = NOWHERE
	breaking = false
	dashing = false
	traps.clear()
	seen_cells.clear()
	base_props.clear()
	planted.clear()
	farmer = NOWHERE
	chests.clear()
	ow_ground.clear()
	ow_walls.clear()
	arena = Rect2i()
	_edge_asked = Vector2i.ZERO
	_lit_all = false
	_ow_map = null
	_ow_map_tex = null


## The tiles for this depth: your base's, or the dungeon's (boss caves always
## use the depth 1 tiles).
func _floor_art() -> void:
	if in_base():
		_floor_tex = _load_art("base_floor")
		_wall_tex = _load_art("base_wall")
		_stairs_tex = _load_art("portal")
	elif in_overworld():  # its tiles come from _ow_tex; the way home is a portal
		_floor_tex = _ow_tex["."]
		_wall_tex = _ow_tex["#"]
		_stairs_tex = _load_art("portal")
	else:
		var art_depth := 1 if is_boss_floor() else depth
		_floor_tex = _depth_art("floor", art_depth)
		_wall_tex = _depth_art("wall", art_depth)
		_stairs_tex = _depth_art("stairs", art_depth)


## A new (or loaded) floor on the screen: the build bar in your base, the
## camera and minimap fitted to it, and what you can see from where you are.
func _show_floor() -> void:
	_build_bar.visible = in_base()
	_fit_view()
	_aim_camera(true)
	_refresh_land_map()
	_update_fov()


## This floor's tiles: map_w x map_h of them from map_origin.
func map_rect() -> Rect2i:
	return Rect2i(map_origin, Vector2i(map_w, map_h))


## Sets the camera's limits to this floor's edges, and shows the minimap on
## a floor bigger than the screen.
func _fit_view() -> void:
	var area := map_rect()
	_camera.limit_left = area.position.x * TILE
	_camera.limit_top = area.position.y * TILE
	_camera.limit_right = area.end.x * TILE
	_camera.limit_bottom = area.end.y * TILE + _bottom_bars()  # so the bottom row isn't hidden under the bars
	_minimap.visible = map_w > W or map_h > H
	_minimap.size = Vector2(area.size) * _minimap_tile()
	_minimap.position = Vector2(W * TILE - _minimap.size.x - 10, 10)
	_minimap.queue_redraw()


func _minimap_tile() -> int:
	if in_overworld():
		return OVERWORLD_MINIMAP_TILE
	return BASE_MINIMAP_TILE if in_base() else MINIMAP_TILE


## How much the bars cover of the bottom of the screen: the HUD, and in
## your base the build bar on top of it.
func _bottom_bars() -> int:
	return HUD_H + (BuildBar.HEIGHT if in_base() else 0)


## The top of the bars, on the screen: the map shows above it.
func _map_bottom() -> int:
	return 720 - _bottom_bars()


func is_boss_floor() -> bool:
	return depth > 0 and depth % BOSS_EVERY == 0


func in_base() -> bool:
	return depth == 0 and region == 0


## Out in the overworld (see overworld.gd), not in your base or the dungeon.
func in_overworld() -> bool:
	return region > 0


## True once this run has begun: you've gone down the portal, or out into
## the overworld.
func run_started() -> bool:
	return run_depth > 0 or run_regions > 0


## A dungeon floor bigger than the screen, so the camera follows you and
## there's a minimap. (Your base can be too, once you buy land.)
func is_big_floor() -> bool:
	return not in_base() and (map_w > W or map_h > H)


func _process(_delta: float) -> void:
	_aim_camera()
	if not _drawn.encloses(_view_tiles(1)):
		queue_redraw()  # the camera glided past what _draw drew
	if _minimap.visible:
		# Fade the minimap while you're walking behind it.
		var on_screen := get_global_transform_with_canvas() * Vector2(player.grid_pos * TILE + Vector2i(TILE, TILE) / 2)
		_minimap.modulate.a = 0.25 if _minimap.get_rect().grow(TILE).has_point(on_screen) else 1.0


## Points the camera at you, a little below you so you're in the middle of
## the map above the bars. It glides after you, and on a new floor it jumps
## (`snap`). It stops at the map's edges, so on a W x H floor it never moves
## (in your base it can move a little, so the build bar doesn't hide the
## bottom row).
func _aim_camera(snap := false) -> void:
	_camera.position = Vector2(player.grid_pos * TILE) + Vector2(TILE / 2, TILE / 2 + _bottom_bars() / 2)
	if snap:
		_camera.reset_smoothing()
		_camera.force_update_scroll()


## The base: Base.LAYOUT and the land you bought around it, plus the trees,
## rocks and ore you've cleared, the water you've filled with soil, the
## walls you've taken down and everything you've built there, what you
## planted, your wood, materials, seeds, crops and food, and the enemies
## still on your land. When you're back from the dungeon, the farmer may be
## visiting (Farm.FARMER_CHANCE).
## The portal is this floor's stairs, so stepping on it takes you to depth 1.
func _build_base() -> void:
	floor_cells.clear()
	rooms.clear()
	var changes := Base.load_changes(base_save_path)
	land = changes.plots
	_fit_land()
	for p in Base.owned(land):
		_lay_plot(p)
	for c in changes.chopped:
		if Base.tile(c, land) in ["T", "R", "I"]:
			base_props.erase(c)
			floor_cells[c] = true
	for c in changes.filled:
		if Base.tile(c, land) == "~":
			base_props.erase(c)
			floor_cells[c] = true
	for c in changes.removed:
		if Base.tile(c, land) == "#":
			floor_cells[c] = true
	for c in changes.built:  # last: a wall can stand where a tree or one of LAYOUT's walls was
		if Base.tile(c, land) != "" and not base_props.has(c):
			_place(c, changes.built[c].kind, changes.built[c].tier)
	wood = changes.wood
	materials = changes.materials
	spawn_point = Base.layout_cell("@")  # unless you moved them, and it's still bare ground there
	if changes.spawn != null and _bare(changes.spawn):
		spawn_point = changes.spawn
	stairs = Base.layout_cell("O")
	if changes.portal != null and _bare(changes.portal) and changes.portal != spawn_point:
		stairs = changes.portal
	for c in [spawn_point, stairs]:
		if built.has(c):  # only if LAYOUT was changed under something built: nothing stands there
			built.erase(c)
			base_props.erase(c)
			floor_cells[c] = true
	for c in changes.trees:  # the trees your saplings grew into
		if _open_ground(c):
			_grow_tree(c)
	for c in changes.planted:
		if _open_ground(c):
			if changes.planted[c].seed == "sapling" and changes.planted[c].grown >= Farm.GROW:
				_grow_tree(c)
			else:
				planted[c] = changes.planted[c]
	seeds = changes.seeds
	crops = changes.crops
	food = changes.food  # at home; a light hook brings back what you carry (see _hook_up)
	met_farmer = changes.met_farmer
	if changes.away:  # you're back from the dungeon: the farmer may be here
		farmer = _farmer_spot() if randf() < farmer_chance else NOWHERE
	elif changes.farmer != null and _farmer_can_stand(changes.farmer):
		farmer = changes.farmer  # still visiting
	player.place(spawn_point)
	_build_astar()
	_light_land()
	var wandered := []
	for saved in changes.enemies:
		if _can_stay(saved.plot, saved.cell):
			_restore_enemy(saved)
		else:
			wandered.append(saved)
	for saved in wandered:  # after the others, so they don't take anyone's spot
		_restore_enemy(saved)
	if changes.away:
		_save_base()  # you're home, and so is the farmer, if he came


## The base's map covers all the land you own, so it grows as you buy plots.
func _fit_land() -> void:
	var area := Base.plot_rect(Base.HOME)
	for p in land:
		area = area.merge(Base.plot_rect(p))
	map_origin = area.position
	map_w = area.size.x
	map_h = area.size.y


## Puts plot `p` on the map: its floor, walls, trees, rocks, ore, water and
## the campfire. (_build_base puts the portal and you on it.)
func _lay_plot(p: Vector2i) -> void:
	var area := Base.plot_rect(p)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			var ch := Base.tile(c, land)
			if Base.PROPS.has(ch):
				base_props[c] = Base.PROPS[ch]
			elif ch != "#":
				floor_cells[c] = true


## No fog at home: all the land you own is lit.
func _light_land() -> void:
	visible_cells.clear()
	for p in Base.owned(land):
		var area := Base.plot_rect(p)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				visible_cells[Vector2i(x, y)] = true
	seen_cells.merge(visible_cells)


## An enemy on your land from the base save, as hurt as it was. It's where
## it was if it can stay there (_can_stay); one that wandered off, chasing
## you, has gone back into the plot it came with, so none wait where you
## appear. Skipped if its plot isn't land you own.
func _restore_enemy(saved: Dictionary) -> void:
	var kind := Enemy.kind_named(saved.kind)
	var p: Vector2i = saved.plot
	if kind.is_empty() or p == Base.HOME or not land.has(p):
		return
	var cell: Vector2i = saved.cell
	if not _can_stay(p, cell) or not floor_cells.has(cell) or astar.is_point_solid(cell) or _enemy_at(cell) != null:
		var spots := _free_spots(Base.inner_rect(p))
		if spots.is_empty():
			return
		var far := spots.filter(func(c): return _dist(c, spawn_point) > aggro_range())
		cell = (far if not far.is_empty() else spots).pick_random()
	var e := Enemy.new()
	e.setup(kind, saved.depth)
	if saved.elite:
		e.make_elite()
	e.hp = mini(saved.hp, e.max_hp)
	e.plot = p
	_add_enemy(e, cell)


## True if an enemy that came with plot `p` can be at `cell` when the base
## loads: inside its land (Base.inner_rect), and too far from where you
## appear to notice you.
func _can_stay(p: Vector2i, cell: Vector2i) -> bool:
	return Base.inner_rect(p).has_point(cell) and _dist(cell, spawn_point) > aggro_range()


## Open ground in `area` that enemies can stand on (not a gate), with nobody
## standing on it.
func _free_spots(area: Rect2i) -> Array:
	var taken := {player.grid_pos: true}
	for e in enemies:
		taken[e.grid_pos] = true
	var spots := []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if floor_cells.has(c) and not _blocks_enemies(c) and not taken.has(c):
				spots.append(c)
	return spots


## The enemies on your land, the way the base save keeps them.
func _enemy_saves() -> Array:
	var saves := []
	for e in enemies:
		if e.is_alive() and e.kind_name != "" and not e.raider:
			saves.append({kind = e.kind_name, depth = e.stat_depth, elite = e.elite, hp = e.hp, cell = [e.grid_pos.x, e.grid_pos.y], plot = [e.plot.x, e.plot.y]})
	return saves


## Non-overlapping rectangular rooms, chained left to right by L-shaped
## corridors (plus a few extra links), so every floor tile is reachable.
## A big floor gets as many rooms and links for its size as a normal one.
func _carve_map() -> void:
	floor_cells.clear()
	rooms.clear()
	var screens := map_w * map_h / (W * H)  # 1, or 4 on a big floor
	for attempt in 100 * screens:
		if rooms.size() >= MAX_ROOMS * screens:
			break
		var size := Vector2i(randi_range(4, 8), randi_range(3, 6))
		var room := Rect2i(Vector2i(randi_range(1, map_w - size.x - 1), randi_range(1, map_h - size.y - 1)), size)
		if not rooms.any(func(other): return other.grow(1).intersects(room)):
			rooms.append(room)
	rooms.sort_custom(func(a, b): return a.position.x < b.position.x)
	for i in rooms.size():
		for x in range(rooms[i].position.x, rooms[i].end.x):
			for y in range(rooms[i].position.y, rooms[i].end.y):
				floor_cells[Vector2i(x, y)] = true
		if i > 0:
			_carve_corridor(rooms[i - 1].get_center(), rooms[i].get_center())
	for i in EXTRA_CORRIDORS * screens:
		_carve_corridor(rooms.pick_random().get_center(), rooms.pick_random().get_center())
	_build_astar()


## Boss floors are one big cave, carved like the very first version of the
## game: a random walk from the centre until CAVE_FILL of the map is floor,
## so every tile can be reached. Caves have no rooms.
func _carve_cave() -> void:
	floor_cells.clear()
	rooms.clear()
	var pos := Vector2i(map_w / 2, map_h / 2)
	while floor_cells.size() < int(map_w * map_h * CAVE_FILL):
		floor_cells[pos] = true
		pos = (pos + DIRS.pick_random()).clamp(Vector2i(1, 1), Vector2i(map_w - 2, map_h - 2))
	_build_astar()


## Pathfinding grid for enemies: walls are solid, and so are gates.
func _build_astar() -> void:
	var area := map_rect()
	astar.region = area
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			astar.set_point_solid(Vector2i(x, y), _blocks_enemies(Vector2i(x, y)))


## True where enemies can't walk: anything that isn't floor, gates you
## built (you can walk through those), and the farmer.
func _blocks_enemies(c: Vector2i) -> bool:
	return not floor_cells.has(c) or (built.has(c) and built[c].kind == "gate") or c == farmer


## True where you can see and shoot through: floor (gates and spikes too),
## and barricades, which arrows fly over. In the overworld, water, graves
## and chests too.
func _see_through(c: Vector2i) -> bool:
	if floor_cells.has(c) or (built.has(c) and built[c].kind == "barricade"):
		return true
	return region > 0 and (chests.has(c) or base_props.get(c, "") in ["water", "grave"])


func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	var corner := Vector2i(b.x, a.y) if randf() < 0.5 else Vector2i(a.x, b.y)
	for leg in [[a, corner], [corner, b]]:
		var c: Vector2i = leg[0]
		var step: Vector2i = (leg[1] - c).sign()
		floor_cells[c] = true
		while c != leg[1]:
			c += step
			floor_cells[c] = true


## Recomputes what the player can see and hides enemies outside it.
func _update_fov() -> void:
	var p := player.grid_pos
	if in_base():
		pass  # no fog at home: all your land stays lit (see _light_land)
	elif player.night_vision:
		# Night Vision: every floor tile and the walls around it are lit (in the
		# overworld, everything). A region is big, so it's lit only once.
		if not _lit_all:
			visible_cells.clear()
			if in_overworld():
				for x in map_w:
					for y in map_h:
						visible_cells[Vector2i(x, y)] = true
			else:
				for c in floor_cells:
					for x in range(c.x - 1, c.x + 2):
						for y in range(c.y - 1, c.y + 2):
							visible_cells[Vector2i(x, y)] = true
			for c in visible_cells:
				_see(c)
			_lit_all = in_overworld()
	else:
		visible_cells.clear()
		_lit_all = false
		for x in range(maxi(0, p.x - SIGHT), mini(map_w, p.x + SIGHT + 1)):
			for y in range(maxi(0, p.y - SIGHT), mini(map_h, p.y + SIGHT + 1)):
				var c := Vector2i(x, y)
				if (c - p).length_squared() <= SIGHT * SIGHT and _line_of_sight(p, c):
					visible_cells[c] = true
					_see(c)
	if _ow_map_tex:
		_ow_map_tex.update(_ow_map)  # what you just saw, on the minimap
	for e in enemies:
		e.visible = visible_cells.has(e.grid_pos) or e.raider  # raiders show on dark land you don't own too
	queue_redraw()
	_minimap.queue_redraw()


## You've seen `c` now: it stays on the map, dimmed, once it's out of sight.
## In the overworld it goes on the minimap, and so do the trees (or walls)
## right behind it that can't be seen from anywhere, deep in a forest, so
## there are no holes in it.
func _see(c: Vector2i) -> void:
	if seen_cells.has(c):
		return
	seen_cells[c] = true
	if not _ow_map or not map_rect().has_point(c):
		return
	_ow_map.set_pixelv(c, _ow_color(c))
	if _see_through(c):
		return
	for n in _around(c):
		if not seen_cells.has(n) and map_rect().has_point(n) and not _around(n).any(_see_through):
			_see(n)


## The 8 tiles round `c`.
func _around(c: Vector2i) -> Array:
	var tiles := []
	for y in range(-1, 2):
		for x in range(-1, 2):
			if x != 0 or y != 0:
				tiles.append(c + Vector2i(x, y))
	return tiles


## True if nothing but floor (or a barricade, see _see_through) lies
## strictly between a and b (walls at b are themselves visible).
func _line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var d := b - a
	var n := maxi(absi(d.x), absi(d.y))
	for i in range(1, n):
		var t := float(i) / n
		if not _see_through(Vector2i(roundi(a.x + d.x * t), roundi(a.y + d.y * t))):
			return false
	return true


## Deeper floors get a tougher mix (Enemy.random_kind) and more elites.
func _spawn_enemies(count: int) -> void:
	var cells := floor_cells.keys().filter(func(c): return _dist(c, player.grid_pos) >= 6)
	cells.shuffle()
	for i in min(count, cells.size()):
		var e := Enemy.new()
		e.setup(Enemy.random_kind(depth), depth)
		if randf() < Enemy.elite_chance(depth):
			e.make_elite()
		_empower(e)
		_add_enemy(e, cells[i])


## The Cow, away from you, on a tile no other enemy is on.
func _spawn_boss() -> void:
	var free := floor_cells.keys().filter(func(c): return c != player.grid_pos and _enemy_at(c) == null)
	var cells := free.filter(func(c): return _dist(c, player.grid_pos) >= BOSS_SPAWN_DIST)
	if cells.is_empty():
		cells = free
	if cells.is_empty():
		return
	var boss := Cow.new()
	boss.setup_boss(depth)
	_empower(boss)
	_add_enemy(boss, cells.pick_random())


## How many bosses a normal floor gets from Boss Madness: every wish adds a
## Wishes.BOSS_CHANCE chance of one, so 4 wishes bring one to every floor,
## and 5 sometimes bring a second.
func _madness_bosses() -> int:
	var odds := Wishes.BOSS_CHANCE * _wish("boss_madness")
	return int(odds) + (1 if randf() < odds - int(odds) else 0)


## Challenge wishes make every new enemy tougher, and Boss Madness wishes make
## bosses tougher on top of that.
func _empower(e) -> void:
	var wished := _wish("challenge") + (_wish("boss_madness") if e.has_method("boss_turn") else 0)
	if wished == 0:
		return
	var mult := 1.0 + Wishes.STRENGTH * wished
	e.max_hp = ceili(e.max_hp * mult)
	e.hp = e.max_hp
	e.attack = ceili(e.attack * mult)


func _add_enemy(e, cell: Vector2i) -> void:
	e.place(cell)
	e.died.connect(_on_enemy_died)
	add_child(e)
	enemies.append(e)


## The boss of this floor, or null.
func _boss():
	for e in enemies:
		if e.has_method("boss_turn"):
			return e
	return null


## The tiles on screen, plus `margin` tiles around it, on this floor.
func _view_tiles(margin: int) -> Rect2i:
	var screen := get_viewport_rect().size
	var corner := Vector2i(((_camera.get_screen_center_position() - screen / 2) / TILE).floor())
	var size := Vector2i((screen / TILE).ceil()) + Vector2i.ONE
	return Rect2i(corner, size).grow(margin).intersection(map_rect())


func _draw() -> void:
	var whole := map_rect()
	draw_rect(Rect2(Vector2(whole.position * TILE), Vector2(whole.size * TILE)), Color.BLACK)
	# Only what's on screen and a little around it, so big maps stay fast
	# (_process redraws when the camera gets past it).
	var area := _view_tiles(DRAW_MARGIN)
	_drawn = area
	# All the floor first, then all the walls: tiles that share a texture are
	# drawn together, which keeps big floors fast.
	var outside := in_overworld()
	for walls in [false, true]:
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				var c := Vector2i(x, y)
				if not seen_cells.has(c):
					continue
				# Trees, the campfire, chests and what you built stand on the
				# ground, except wooden walls, which are the base's walls.
				var is_floor := floor_cells.has(c) or base_props.has(c) or chests.has(c) or (built.has(c) and not _is_wooden_wall(c))
				if is_floor == walls:
					continue
				var tex := _floor_tex if is_floor else _wall_tex
				var ch := ""  # in the overworld: its ground or its wall (see Overworld.GROUND and WALLS)
				if outside:
					ch = ow_ground.get(c, ".") if is_floor else ow_walls.get(c, "#")
					tex = _ow_tex[ch]
				if tex:
					draw_texture_rect(tex, Rect2(Vector2(c * TILE), Vector2(TILE, TILE)), false)
				else:
					var col: Color
					if outside:
						col = Overworld.COLORS[ch]
					elif in_base():
						col = LAND_COLORS.floor if is_floor else LAND_COLORS.wall
					else:
						col = Color(0.16, 0.16, 0.2) if is_floor else Color(0.05, 0.05, 0.07)
					draw_rect(Rect2(Vector2(c * TILE), Vector2(TILE - 1, TILE - 1)), col)
	for c in planted:
		if area.has_point(c):
			_draw_plant(c)
	for c in base_props:
		if area.has_point(c) and seen_cells.has(c):
			_draw_prop(base_props[c], c)
	for c in chests:
		if area.has_point(c) and seen_cells.has(c):
			_draw_chest(c)
	for c in built:
		if area.has_point(c):
			_draw_built(c)
	for c in wall_damage:
		if area.has_point(c):
			_draw_wall_hp(c)
	if in_base():
		_draw_spawn()
		_draw_land_for_sale(area)
	if well != NOWHERE and seen_cells.has(well):
		_draw_well()
	if hook != NOWHERE and seen_cells.has(hook):
		_draw_hook()
	if stairs != NOWHERE and seen_cells.has(stairs):
		if _stairs_tex:
			draw_texture_rect(_stairs_tex, Rect2(Vector2(stairs * TILE), Vector2(TILE, TILE)), false)
		elif in_base():
			# The portal, until art/portal.png exists.
			var mid := Vector2(stairs * TILE) + Vector2(TILE, TILE) / 2
			draw_circle(mid, 12, Color(0.28, 0.13, 0.55))
			draw_arc(mid, 12, 0, TAU, 32, Color(0.75, 0.6, 1), 3)
			draw_circle(mid, 4, Color(0.88, 0.8, 1))
		else:
			draw_rect(Rect2(Vector2(stairs * TILE) + Vector2(4, 4), Vector2(TILE - 8, TILE - 8)), Color(0.95, 0.8, 0.2))
			draw_string(ThemeDB.fallback_font, Vector2(stairs * TILE) + Vector2(4, 22), ">", HORIZONTAL_ALIGNMENT_CENTER, TILE - 8, 16, Color.BLACK)
	if shop != NOWHERE and seen_cells.has(shop):
		if _shop_tex:
			draw_texture_rect(_shop_tex, Rect2(Vector2(shop * TILE), Vector2(TILE, TILE)), false)
		else:
			draw_rect(Rect2(Vector2(shop * TILE) + Vector2(3, 3), Vector2(TILE - 6, TILE - 6)), Color(0.55, 0.35, 0.8))
			draw_string(ThemeDB.fallback_font, Vector2(shop * TILE) + Vector2(3, 22), "$", HORIZONTAL_ALIGNMENT_CENTER, TILE - 6, 16, GOLD)
	if farmer != NOWHERE:
		_draw_farmer()
	for c in coins:
		if seen_cells.has(c):
			# One coin centred on the tile; a pile shows up to 3, stacked.
			var corner := Vector2(c * TILE) + Vector2(TILE - COIN_SIZE, TILE - COIN_SIZE) / 2
			for i in mini(coins[c], 3):
				var r := Rect2(corner + Vector2(i * 3, -i * 3), Vector2(COIN_SIZE, COIN_SIZE))
				if _coin_tex:
					draw_texture_rect(_coin_tex, r, false)
				else:
					draw_circle(r.get_center(), COIN_SIZE / 2.0, GOLD)
	for c in loot:
		if seen_cells.has(c):
			_draw_loot(c)
	for c in traps:
		if seen_cells.has(c):
			_draw_trap(c)
	# Explored but out of sight: dimmed.
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var c := Vector2i(x, y)
			if seen_cells.has(c) and not visible_cells.has(c):
				draw_rect(Rect2(Vector2(c * TILE), Vector2(TILE, TILE)), Color(0, 0, 0, 0.6))
	# A boss attack that's winding up: the tiles it will hit next.
	for e in enemies:
		for c in e.danger:
			if seen_cells.has(c):
				draw_rect(Rect2(Vector2(c * TILE), Vector2(TILE, TILE)), Color(e.danger_color, 0.35))
	_overlay.queue_redraw()
	if breaking:
		# Break Wall: outline the walls next to you that can be smashed.
		for dir in DIRS:
			var c: Vector2i = player.grid_pos + dir
			if not floor_cells.has(c) and _can_break(c):
				draw_rect(Rect2(Vector2(c * TILE) + Vector2(1, 1), Vector2(TILE - 2, TILE - 2)), GOLD, false, 2)
	if dashing:
		# Dash: outline where each direction would land you.
		for dir in DIRS:
			var c := _dash_target(dir)
			if c != NOWHERE:
				draw_rect(Rect2(Vector2(c * TILE) + Vector2(1, 1), Vector2(TILE - 2, TILE - 2)), GOLD, false, 2)


## The wishing well: art/well.png if it exists (darker once you've made your
## wish), else a ring of stones around water, or around darkness once it's dry.
func _draw_well() -> void:
	var rect := Rect2(Vector2(well * TILE), Vector2(TILE, TILE))
	if _well_tex:
		draw_texture_rect(_well_tex, rect, false, Color(0.45, 0.45, 0.5) if well_used else Color.WHITE)
		return
	var mid := rect.get_center()
	draw_circle(mid, 13, Color(0.52, 0.52, 0.56))
	draw_arc(mid, 13, 0, TAU, 24, Color(0.3, 0.3, 0.34), 2)
	draw_circle(mid, 8, Color(0.06, 0.06, 0.08) if well_used else Color(0.2, 0.45, 0.9))
	if not well_used:
		draw_arc(mid + Vector2(-1, -1), 4, PI, PI * 1.5, 8, Color(0.75, 0.88, 1), 2)  # a glint on the water


## The light hook: art/light_hook.png if it exists, else a rope of light
## coming down from above, with a glowing hook at the end.
func _draw_hook() -> void:
	var rect := Rect2(Vector2(hook * TILE), Vector2(TILE, TILE))
	if _hook_tex:
		draw_texture_rect(_hook_tex, rect, false)
		return
	var mid := rect.get_center() + Vector2(3, 0)
	draw_circle(mid + Vector2(-5, 6), 12, Color(1, 1, 0.7, 0.3))  # its glow
	# A dark outline first, then the light on top: the rope, the hook's curve and its point.
	for pass_color in [[Color(0.3, 0.2, 0.05), 6], [Color(1, 0.97, 0.72), 3]]:
		var col: Color = pass_color[0]
		var width: float = pass_color[1]
		draw_line(Vector2(mid.x, rect.position.y), mid + Vector2(0, 6), col, width)
		draw_arc(mid + Vector2(-5, 6), 5, 0, PI, 12, col, width)
		draw_line(mid + Vector2(-10, 6), mid + Vector2(-10, 1), col, width)


## Land you don't own yet that's inside your base's map (when your land
## makes an L): dark ground, saying it's for sale. The sign is on each
## quarter of the plot, so some of it shows from wherever you stand.
func _draw_land_for_sale(area: Rect2i) -> void:
	var price := Base.price(land)
	var ink := Color(0.8, 0.8, 0.75, 0.6)
	for p in Base.PLOT_NAMES:
		var plot := Base.plot_rect(p)
		if land.has(p) or not map_rect().encloses(plot) or not plot.intersects(area):
			continue
		draw_rect(Rect2(Vector2(plot.position * TILE), Vector2(plot.size * TILE)), Color(0.04, 0.06, 0.04))
		if not Base.can_buy(p, land):
			continue
		var half := plot.size / 2
		for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var quarter := Rect2i(plot.position + corner * half, half)
			var left := Vector2(quarter.position.x, quarter.get_center().y) * TILE
			draw_string(ThemeDB.fallback_font, left + Vector2(0, -4), "Land for sale", HORIZONTAL_ALIGNMENT_CENTER, quarter.size.x * TILE, 20, ink)
			draw_string(ThemeDB.fallback_font, left + Vector2(0, 18), "%d wood, at the campfire" % price, HORIZONTAL_ALIGNMENT_CENTER, quarter.size.x * TILE, 14, ink)


## Trees, rocks, ore, water and campfires in the base: their art if it
## exists, else simple shapes on the grass.
func _draw_prop(prop: String, c: Vector2i) -> void:
	var tex: Texture2D = _prop_tex.get(prop)
	if tex:
		draw_texture_rect(tex, Rect2(Vector2(c * TILE), Vector2(TILE, TILE)), false)
		return
	var mid := Vector2(c * TILE) + Vector2(TILE, TILE) / 2
	match prop:
		"tree":
			draw_rect(Rect2(mid + Vector2(-3, 3), Vector2(6, 11)), Color(0.36, 0.24, 0.13))
			draw_circle(mid + Vector2(0, -3), 11, LAND_COLORS.tree)
		"water":
			draw_rect(Rect2(Vector2(c * TILE), Vector2(TILE - 1, TILE - 1)), LAND_COLORS.water)
			draw_line(mid + Vector2(-9, -4), mid + Vector2(-2, -4), Color(0.55, 0.75, 1), 2)
			draw_line(mid + Vector2(2, 5), mid + Vector2(9, 5), Color(0.55, 0.75, 1), 2)
		"campfire":
			draw_line(mid + Vector2(-10, 10), mid + Vector2(10, 5), Color(0.4, 0.26, 0.14), 4)
			draw_line(mid + Vector2(-10, 5), mid + Vector2(10, 10), Color(0.4, 0.26, 0.14), 4)
			draw_circle(mid + Vector2(0, -1), 8, Color(1, 0.5, 0.12))
			draw_circle(mid + Vector2(0, 1), 4, Color(1, 0.86, 0.32))
		"rock", "ore":
			var col: Color = LAND_COLORS[prop]
			draw_circle(mid + Vector2(0, 3), 12, col.darkened(0.35))  # its shadow side
			draw_circle(mid + Vector2(-1, 1), 11, col)
			draw_circle(mid + Vector2(-4, -3), 4, col.lightened(0.25))
			if prop == "ore":  # veins of steel in it
				for at in [Vector2(3, -4), Vector2(-5, 4), Vector2(5, 5)]:
					draw_rect(Rect2(mid + at - Vector2(2, 2), Vector2(4, 4)), Builds.COLORS.steel)
		"tent":  # canvas over a pole, its flap open
			var canvas: Color = Overworld.COLORS["^"]
			draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -13), mid + Vector2(13, 12), mid + Vector2(-13, 12)]), canvas)
			draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -3), mid + Vector2(5, 12), mid + Vector2(-5, 12)]), canvas.darkened(0.7))
		"grave":  # a rounded stone with a cross on it
			var stone: Color = Overworld.COLORS["g"]
			draw_rect(Rect2(mid + Vector2(-7, -6), Vector2(14, 18)), stone)
			draw_circle(mid + Vector2(0, -6), 7, stone)
			draw_line(mid + Vector2(0, -9), mid + Vector2(0, 5), stone.darkened(0.5), 2)
			draw_line(mid + Vector2(-4, -5), mid + Vector2(4, -5), stone.darkened(0.5), 2)


## A chest in the overworld: art/chest.png (art/chest_open.png once it's
## been opened) if it exists, else a wooden box with a gold lock, or an open
## one that's dark inside.
func _draw_chest(c: Vector2i) -> void:
	var rect := Rect2(Vector2(c * TILE), Vector2(TILE, TILE))
	var open: bool = chests[c].open
	var tex := _chest_open_tex if open else _chest_tex
	if tex:
		draw_texture_rect(tex, rect, false)
		return
	var box := Rect2(rect.position + Vector2(5, 10), Vector2(TILE - 10, TILE - 15))
	draw_rect(box, WOOD_COLOR)
	draw_rect(box, WOOD_COLOR.darkened(0.6), false, 2)
	if open:
		draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(box.size.x - 4, 5)), Color(0.1, 0.07, 0.05))
	else:
		draw_line(box.position + Vector2(0, 6), box.position + Vector2(box.size.x, 6), WOOD_COLOR.darkened(0.6), 2)
		draw_rect(Rect2(box.get_center() - Vector2(3, 4), Vector2(6, 7)), GOLD)


## True for a wooden wall you built: it looks like the base's own walls.
func _is_wooden_wall(c: Vector2i) -> bool:
	return built[c].kind == "wall" and built[c].tier == "wood"


## Something you built, on the ground: art/<kind>_<tier>.png if it exists
## (wall_stone.png, gate_wood.png...), else simple shapes in its material's
## colour. Wooden walls are drawn like the base's walls, and campfires you
## built like the first one.
func _draw_built(c: Vector2i) -> void:
	var b: Dictionary = built[c]
	if b.kind == "campfire" or _is_wooden_wall(c):
		return
	var art_name: String = "%s_%s" % [b.kind, b.tier] if Builds.KINDS[b.kind].tiered else b.kind
	if not _built_tex.has(art_name):
		_built_tex[art_name] = _load_art(art_name)
	var at := Vector2(c * TILE)
	if _built_tex[art_name]:
		draw_texture_rect(_built_tex[art_name], Rect2(at, Vector2(TILE, TILE)), false)
		return
	var col: Color = Builds.COLORS[Builds.material(b.kind, b.tier)]
	var dark := col.darkened(0.5)
	match b.kind:
		"totem":  # a carved post with wings and a face, its eyes red in a raid
			draw_rect(Rect2(at + Vector2(11, 4), Vector2(10, TILE - 6)), col)
			draw_rect(Rect2(at + Vector2(11, 4), Vector2(10, TILE - 6)), dark, false, 1)
			draw_rect(Rect2(at + Vector2(3, 9), Vector2(TILE - 6, 4)), dark)
			var eyes := Color(1, 0.25, 0.15) if raid_wave > 0 else Color(0.15, 0.1, 0.05)
			for x in [13, 17]:
				draw_rect(Rect2(at + Vector2(x, 15), Vector2(2, 2)), eyes)
			draw_line(at + Vector2(13, 21), at + Vector2(19, 21), dark, 2)
		"wall":  # bricks
			draw_rect(Rect2(at, Vector2(TILE - 1, TILE - 1)), col)
			for y in [10, 21]:
				draw_line(at + Vector2(0, y), at + Vector2(TILE - 1, y), dark, 2)
			for joint in [[16, 0, 10], [8, 10, 21], [24, 10, 21], [16, 21, 31]]:
				draw_line(at + Vector2(joint[0], joint[1]), at + Vector2(joint[0], joint[2]), dark, 2)
		"gate":  # posts with bars between them
			for x in [3, TILE - 8]:
				draw_rect(Rect2(at + Vector2(x, 2), Vector2(5, TILE - 4)), col)
				draw_rect(Rect2(at + Vector2(x, 2), Vector2(5, TILE - 4)), dark, false, 1)
			for x in [12, 16, 20]:
				draw_line(at + Vector2(x, 5), at + Vector2(x, TILE - 5), col, 2)
			for y in [9, TILE - 9]:
				draw_line(at + Vector2(5, y), at + Vector2(TILE - 5, y), col, 2)
		"spikes":  # four spikes sticking up
			for base in [Vector2(9, 15), Vector2(23, 15), Vector2(9, 29), Vector2(23, 29)]:
				var spike := PackedVector2Array([at + base + Vector2(-6, 0), at + base + Vector2(0, -12), at + base + Vector2(6, 0)])
				draw_colored_polygon(spike, col)
				draw_polyline(spike, dark, 1)
		"barricade":  # crossed planks on a beam
			draw_line(at + Vector2(4, 5), at + Vector2(TILE - 4, TILE - 5), dark, 7)
			draw_line(at + Vector2(TILE - 4, 5), at + Vector2(4, TILE - 5), dark, 7)
			draw_line(at + Vector2(4, 5), at + Vector2(TILE - 4, TILE - 5), col, 5)
			draw_line(at + Vector2(TILE - 4, 5), at + Vector2(4, TILE - 5), col, 5)
			draw_line(at + Vector2(1, TILE / 2), at + Vector2(TILE - 1, TILE / 2), dark, 4)
		"crafting_table":  # a workbench on four legs, with a pot and a knife on it
			for x in [4, 8, TILE - 12, TILE - 8]:
				draw_rect(Rect2(at + Vector2(x, 15), Vector2(4, 14)), dark)
			draw_rect(Rect2(at + Vector2(2, 9), Vector2(TILE - 4, 8)), col)
			draw_rect(Rect2(at + Vector2(2, 9), Vector2(TILE - 4, 8)), dark, false, 1)
			draw_line(at + Vector2(3, 13), at + Vector2(TILE - 3, 13), dark, 1)
			draw_circle(at + Vector2(11, 7), 5, Color(0.25, 0.25, 0.28))  # the pot
			draw_rect(Rect2(at + Vector2(6, 2), Vector2(10, 2)), Color(0.25, 0.25, 0.28))
			draw_line(at + Vector2(19, 8), at + Vector2(28, 3), Color(0.85, 0.87, 0.9), 2)  # the knife
			draw_line(at + Vector2(17, 9), at + Vector2(20, 7), Color(0.3, 0.2, 0.1), 3)


## How much is left of something raiders are hitting: a bar along the
## bottom, like the units' HP.
func _draw_wall_hp(c: Vector2i) -> void:
	var at := Vector2(c * TILE)
	var frac := float(_wall_hp(c)) / _wall_max_hp(c)
	draw_rect(Rect2(at + Vector2(3, TILE - 5), Vector2(TILE - 6, 3)), Color(0.25, 0, 0))
	draw_rect(Rect2(at + Vector2(3, TILE - 5), Vector2((TILE - 6) * frac, 3)), Color(1, 0.75, 0.2))


## Where you appear in your base: art/spawn_point.png if it exists, else a
## faint ring on the ground.
func _draw_spawn() -> void:
	var rect := Rect2(Vector2(spawn_point * TILE), Vector2(TILE, TILE))
	if _spawn_tex:
		draw_texture_rect(_spawn_tex, rect, false)
	else:
		draw_arc(rect.get_center(), 12, 0, TAU, 32, Color(1, 1, 0.85, 0.45), 2)


## A Bear Trap you set: art/bear_trap.png if it exists, else open steel jaws.
func _draw_trap(c: Vector2i) -> void:
	var rect := Rect2(Vector2(c * TILE), Vector2(TILE, TILE))
	if _trap_tex:
		draw_texture_rect(_trap_tex, rect, false)
		return
	var mid := rect.get_center()
	var dark := Color(0.1, 0.1, 0.12)
	var steel := Color(0.8, 0.82, 0.86)
	for i in 10:  # teeth pointing in
		var out := Vector2.from_angle(TAU * i / 10.0)
		draw_line(mid + out * 12, mid + out * 5, dark, 4)
		draw_line(mid + out * 12, mid + out * 6, steel, 2)
	draw_arc(mid, 12, 0, TAU, 32, dark, 4)
	draw_arc(mid, 12, 0, TAU, 32, steel, 2)
	draw_circle(mid, 3, Color(0.55, 0.4, 0.25))  # the plate in the middle


## Something you planted: art/plant_<seed>_<stage>.png if it exists (or the
## nearest earlier stage's), else a patch of dug-up soil with seeds in it,
## then sprouts, then leaves, and at last the ripe crop. The stage is how many
## floors down it has grown, and Farm.GROW is ripe. A sapling grows taller
## instead, until it's a tree.
func _draw_plant(c: Vector2i) -> void:
	var seed_id: String = planted[c].seed
	var stage: int = mini(planted[c].grown, Farm.GROW)
	var key := "%s_%d" % [seed_id, stage]
	if not _plant_tex.has(key):
		_plant_tex[key] = null
		for n in range(stage, -1, -1):
			var tex := _load_art("plant_%s_%d" % [seed_id, n])
			if tex:
				_plant_tex[key] = tex
				break
	var at := Vector2(c * TILE)
	if _plant_tex[key]:
		draw_texture_rect(_plant_tex[key], Rect2(at, Vector2(TILE, TILE)), false)
		return
	if seed_id == "sapling":  # a twig with two leaves, then a little tree that grows
		draw_rect(Rect2(at + Vector2(9, 25), Vector2(14, 4)), Farm.SOIL)
		var foot := at + Vector2(16, 26)
		var top := foot - Vector2(0, 7 + stage * 3)
		draw_line(foot, top, Color(0.4, 0.27, 0.14), 2 + stage / 2)
		if stage == 0:
			draw_line(top, top + Vector2(-4, -2), Farm.LEAF, 2)
			draw_line(top, top + Vector2(4, -2), Farm.LEAF, 2)
		else:
			draw_circle(top, 2 + stage * 3, Farm.LEAF.darkened(0.2 * stage))
		return
	draw_rect(Rect2(at + Vector2(3, 6), Vector2(TILE - 6, TILE - 9)), Farm.SOIL)
	for y in [14, 23]:  # the rows it's planted in
		draw_line(at + Vector2(5, y), at + Vector2(TILE - 5, y), Farm.SOIL.darkened(0.35), 2)
	var crop: String = Farm.SEEDS[seed_id].crop
	for spot in [Vector2(10, 14), Vector2(22, 14), Vector2(10, 23), Vector2(22, 23)]:
		var foot: Vector2 = at + spot
		match stage:
			0:  # seeds
				draw_circle(foot + Vector2(0, -1), 1.5, Color(0.88, 0.78, 0.52))
			1:  # sprouts
				draw_line(foot, foot + Vector2(-2, -4), Farm.LEAF, 2)
				draw_line(foot, foot + Vector2(2, -4), Farm.LEAF, 2)
			2:  # leaves
				for tip in [Vector2(-3, -7), Vector2(0, -8), Vector2(3, -7)]:
					draw_line(foot, foot + tip, Farm.LEAF, 2)
			_:
				_draw_ripe(crop, foot)


## One ripe plant standing at `foot`: golden wheat, carrot tops, or a potato
## plant in flower with potatoes peeking out.
func _draw_ripe(crop: String, foot: Vector2) -> void:
	var col: Color = Farm.CROP_COLORS[crop]
	match crop:
		"wheat":
			for dx in [-2, 2]:
				draw_line(foot + Vector2(dx, 0), foot + Vector2(dx, -8), col.darkened(0.25), 1)
				draw_rect(Rect2(foot + Vector2(dx - 1.5, -13), Vector2(3, 6)), col)
		"carrot":
			for tip in [Vector2(-4, -7), Vector2(0, -9), Vector2(4, -7)]:
				draw_line(foot, foot + tip, Farm.LEAF.lightened(0.15), 2)
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-3, -1), foot + Vector2(3, -1), foot + Vector2(0, 4)]), col)
		"potato":
			draw_circle(foot + Vector2(-3, 1), 2.5, col)
			draw_circle(foot + Vector2(0, -4), 4.5, Farm.LEAF.darkened(0.15))
			draw_circle(foot + Vector2(1, -6), 1.5, Color(0.95, 0.95, 0.9))


## The farmer: art/farmer.png if it exists, else a man in a straw hat and
## blue overalls, holding a pitchfork.
func _draw_farmer() -> void:
	var at := Vector2(farmer * TILE)
	if _farmer_tex:
		draw_texture_rect(_farmer_tex, Rect2(at, Vector2(TILE, TILE)), false)
		return
	var straw := Color(0.95, 0.82, 0.4)
	var shirt := Color(0.8, 0.3, 0.25)
	var denim := Color(0.25, 0.4, 0.75)
	var steel := Color(0.75, 0.77, 0.8)
	draw_line(at + Vector2(26, 7), at + Vector2(26, 31), Color(0.45, 0.3, 0.15), 2)  # the pitchfork
	draw_line(at + Vector2(23, 7), at + Vector2(29, 7), steel, 2)
	for x in [23, 26, 29]:
		draw_line(at + Vector2(x, 7), at + Vector2(x, 1), steel, 1)
	for x in [10, 16]:  # legs
		draw_rect(Rect2(at + Vector2(x, 26), Vector2(4, 5)), denim.darkened(0.3))
	draw_rect(Rect2(at + Vector2(8, 15), Vector2(14, 12)), shirt)
	draw_rect(Rect2(at + Vector2(10, 18), Vector2(10, 9)), denim)
	draw_line(at + Vector2(21, 18), at + Vector2(26, 19), shirt, 3)  # the arm holding the fork
	draw_circle(at + Vector2(15, 11), 5, Color(0.96, 0.8, 0.62))
	draw_rect(Rect2(at + Vector2(5, 6), Vector2(20, 3)), straw)  # the hat's brim
	draw_rect(Rect2(at + Vector2(10, 1), Vector2(10, 6)), straw)
	draw_line(at + Vector2(10, 5), at + Vector2(20, 5), Color(0.7, 0.3, 0.2), 1)


## Materials lying on the ground: art/<material>.png at half a tile if it
## exists, else a small gem in its colour. Each material on the tile shows,
## side by side along its bottom.
func _draw_loot(c: Vector2i) -> void:
	var i := 0
	for m in Builds.MATERIALS:
		if loot[c].get(m, 0) == 0:
			continue
		var r := Rect2(Vector2(c * TILE) + Vector2(1 + i * 10, TILE - COIN_SIZE - 1), Vector2(COIN_SIZE, COIN_SIZE))
		if _loot_tex[m]:
			draw_texture_rect(_loot_tex[m], r, false)
		else:
			var mid := r.get_center()
			var gem := PackedVector2Array([mid + Vector2(0, -7), mid + Vector2(6, 0), mid + Vector2(0, 7), mid + Vector2(-6, 0)])
			draw_colored_polygon(gem, Builds.COLORS[m])
			gem.append(gem[0])
			draw_polyline(gem, Color(0, 0, 0, 0.7), 1)
		i += 1


## Frames around the boss attack tiles, drawn over the units, so you can see
## when you're standing in one. In the base, the tile a click would build on
## or take down, in red when you don't have the materials to build there.
func _draw_overlay() -> void:
	for e in enemies:
		for c in e.danger:
			if seen_cells.has(c):
				_overlay.draw_rect(Rect2(Vector2(c * TILE) + Vector2(1, 1), Vector2(TILE - 2, TILE - 2)), Color(e.danger_color, 0.9), false, 2)
	var action := _build_action(_build_hover)
	if action != "":
		var short := action == "build" and not _can_afford()
		_overlay.draw_rect(Rect2(Vector2(_build_hover * TILE) + Vector2(1, 1), Vector2(TILE - 2, TILE - 2)), Color(0.9, 0.3, 0.25) if short else GOLD, false, 2)


## The minimap on big floors: the floor you've explored, the stairs, the
## shopkeeper, the wishing well and the light hook once they're on your map
## (see _floor_cleared), and you. In a base bigger than the screen: your land
## (see _refresh_land_map), the enemies on it, and you.
func _draw_minimap() -> void:
	var px := _minimap_tile()
	_minimap.draw_rect(Rect2(Vector2.ZERO, _minimap.size), Color(0, 0, 0, 0.6))
	if in_base():
		if _land_tex:
			_minimap.draw_texture_rect(_land_tex, Rect2(Vector2.ZERO, _minimap.size), false)
		for e in enemies:  # raiders still outside your land show at its edge
			var at: Vector2i = (e.grid_pos - map_origin).clamp(Vector2i.ZERO, Vector2i(map_w - 1, map_h - 1))
			_minimap.draw_rect(Rect2(Vector2(at * px), Vector2(px, px)), LAND_COLORS.enemy)
	elif in_overworld():
		if _ow_map_tex:  # what you've seen of this region (see _see)
			_minimap.draw_texture_rect(_ow_map_tex, Rect2(Vector2.ZERO, _minimap.size), false)
		if stairs != NOWHERE and seen_cells.has(stairs):
			_minimap.draw_rect(Rect2(Vector2(stairs * px) - Vector2(px, px), Vector2(px, px) * 3), LAND_COLORS.portal)
	else:
		for c in seen_cells:
			if floor_cells.has(c):
				_minimap.draw_rect(Rect2(Vector2(c * px), Vector2(px, px)), Color(0.6, 0.6, 0.68))
		for mark in [[stairs, Color(0.95, 0.8, 0.2)], [shop, Color(0.75, 0.5, 1)], [well, Color(0.3, 0.8, 1)], [hook, Color(0.5, 1, 0.55)]]:
			var c: Vector2i = mark[0]
			if c != NOWHERE and seen_cells.has(c):
				_minimap.draw_rect(Rect2(Vector2(c * px) - Vector2(px, px) / 2, Vector2(px, px) * 2), mark[1])
	_minimap.draw_circle(Vector2((player.grid_pos - map_origin) * px) + Vector2(px, px) / 2, px, Color.WHITE)
	_minimap.draw_rect(Rect2(Vector2.ZERO, _minimap.size), Color(1, 1, 1, 0.4), false, 1)


## The minimap's picture of your base (when it's bigger than the screen).
## Redrawn when the land changes: a tree chopped, a wall built or broken, or
## a plot bought.
func _refresh_land_map() -> void:
	_land_tex = ImageTexture.create_from_image(_land_image(map_rect())) if in_base() and _minimap.visible else null
	_minimap.queue_redraw()


## A picture of `area` of your base, one pixel per tile, for the minimap and
## the campfire. Land you don't own is see-through. With `units`, the
## enemies on it are red and you're white.
func _land_image(area: Rect2i, units := false) -> Image:
	var img := Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	for y in area.size.y:
		for x in area.size.x:
			img.set_pixel(x, y, _land_color(area.position + Vector2i(x, y)))
	if units:
		for e in enemies:
			if area.has_point(e.grid_pos):
				img.set_pixelv(e.grid_pos - area.position, LAND_COLORS.enemy)
		if area.has_point(player.grid_pos):
			img.set_pixelv(player.grid_pos - area.position, Color.WHITE)
	return img


func _land_color(c: Vector2i) -> Color:
	if Base.tile(c, land) == "":
		return Color.TRANSPARENT
	if c == stairs:
		return LAND_COLORS.portal
	if base_props.has(c):
		return LAND_COLORS[base_props[c]]
	if built.has(c) and not _is_wooden_wall(c):
		return Builds.COLORS[Builds.material(built[c].kind, built[c].tier)]
	if planted.has(c):
		return LAND_COLORS.field
	return LAND_COLORS.floor if floor_cells.has(c) else LAND_COLORS.wall


## Tile art for depth `d`: <name>_<d>.png, else the nearest shallower
## <name>_<n>.png, else <name>.png. So floor_1 and floor_4 make depths 1-3
## and 4+ look different.
func _depth_art(art_name: String, d: int) -> Texture2D:
	for n in range(d, 0, -1):
		var tex := _load_art("%s_%d" % [art_name, n])
		if tex:
			return tex
	return _load_art(art_name)


## res://art/<art_name>.png, or null so the caller falls back to plain colours.
func _load_art(art_name: String) -> Texture2D:
	var path := "res://art/%s.png" % art_name
	return load(path) if ResourceLoader.exists(path) else null


# --- Input & turn loop -------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.position.y >= _map_bottom():
		_off_map()
		return  # the bars at the bottom cover the map there
	if event is InputEventMouseMotion and in_base():
		var cell := _mouse_cell()
		if cell != _build_hover:
			_build_hover = cell
			_overlay.queue_redraw()  # just the outline, not the whole map
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if in_base():
			_build_at(_mouse_cell())
		else:
			_aim_at(_mouse_cell())
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if in_base():
			_take_down_at(_mouse_cell())
		return
	if not (event is InputEventKey and event.pressed):
		return
	if event.keycode == KEY_ESCAPE and breaking:
		_aim_break_wall(KEY_ESCAPE)
		return
	if event.keycode == KEY_ESCAPE and dashing:
		_aim_dash(KEY_ESCAPE)
		return
	if event.keycode == KEY_ESCAPE and state not in [State.LEVEL_UP, State.SHOP, State.PICKER, State.WELL, State.CAMPFIRE, State.CRAFTING, State.FARMER]:
		get_tree().change_scene_to_file("res://scenes/title.tscn")
		return
	if state == State.DEAD:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		return
	if state != State.PLAYER_TURN:
		return
	if not event.echo and _follow_keys(event):
		get_viewport().set_input_as_handled()
		return

	var acted := false
	last_step = Vector2i.ZERO
	var action := Keybinds.action_of(event.keycode)  # the keys can be changed in Options
	if breaking:
		if event.echo:
			return  # a held skill key shouldn't cancel its own aim
		acted = _aim_break_wall(event.keycode)
	elif dashing:
		if event.echo:
			return
		acted = _aim_dash(event.keycode)
	elif Keybinds.MOVES.has(action):
		acted = _player_step(Keybinds.MOVES[action])
	elif action == "wait":
		acted = true
		_shoot()
	elif action in Keybinds.SKILLS:
		acted = _use_skill(Keybinds.SKILLS.find(action))
	elif action == "eat":
		acted = _eat()
	if acted:
		get_viewport().set_input_as_handled()
		_end_player_turn()


## Move, or attack if an enemy is in the way, or chop down a tree (or break
## a rock, or mine ore) in the base, where walking onto a ripe crop harvests
## it. Returns false if nothing happened.
func _player_step(dir: Vector2i) -> bool:
	var target := player.grid_pos + dir
	if target == shop:
		_open_shop()  # browsing is free: no turn passes
		return false
	if target == well:
		_use_well()  # no turn passes here either
		return false
	if base_props.get(target, "") == "campfire":
		if raid_wave > 0:
			_log("No time to sit by the fire: it's a raid!")
			_refresh_hud()
		else:
			_open_campfire()  # or here
		return false
	if built.has(target) and built[target].kind == "totem":
		_use_totem()  # or here
		return false
	if built.has(target) and built[target].kind == "crafting_table":
		_open_crafting()  # or here
		return false
	if target == farmer:
		_open_farmer()  # or here
		return false
	var enemy = _enemy_at(target)
	if enemy:
		_player_attack(enemy, dir)
		return true
	if chests.has(target):
		return _open_chest(target, dir)
	if target == stairs and in_base() and raid_wave > 0:
		_log("The portal won't open during a raid.")
		_refresh_hud()
		return false
	if Base.YIELDS.has(base_props.get(target, "")):
		_gather(target, dir)
		return true
	if (in_base() and not Base.all_land().has_point(target)) or (in_overworld() and not map_rect().has_point(target)):
		return _walk_off(dir)
	if not floor_cells.has(target):
		return false
	if player.weapon.get("reach", 1) >= 2:
		var far = _enemy_at(target + dir)
		if far and far.visible:
			_player_attack(far, dir)
			return true
	player.move_to(target)
	last_step = dir
	_pick_up_coins(target)
	_pick_up_loot(target)
	_harvest(target)
	if target == stairs:
		_descend()
	elif target == hook:
		_hook_up()
	else:
		_shoot()
	return true


## Next floor, and you get DESCEND_HEAL of your max HP back on the way down.
## From the base, the portal leads to depth 1, or back to your run if a
## light hook brought you up. Your food goes with you, and the farmer goes
## home. Everything you planted grows a stage on every floor you reach.
## Your run is saved on the new floor once this step's turn is over.
func _descend() -> void:
	if in_overworld():
		_portal_home()  # the overworld's portal leads home
		return
	var from_base := in_base()
	if from_base:
		_save_base(true)  # where the enemies on your land are, and how hurt, and that you're away
	if from_base and return_depth > 0:
		depth = return_depth
	else:
		depth += 1
		if from_base and not run_started():
			turn = 0  # a new run: this step ends turn 0, so the dungeon starts on turn 1
			stats.runs += 1
	return_depth = 0
	run_depth = maxi(run_depth, depth)
	stats.best_depth = maxi(stats.best_depth, depth)
	_save_stats()
	Base.grow(base_save_path)
	_new_floor()
	var before := player.hp
	player.heal(ceili(player.max_hp * descend_heal()))
	var healed := player.hp - before
	last_step = Vector2i.ZERO
	if from_base:
		_log("You step through the portal to depth %d." % depth)
	else:
		_log("You descend to depth %d%s." % [depth, " and recover %d HP" % healed if healed > 0 else ""])
	var bosses := enemies.filter(func(e): return e.has_method("boss_turn"))
	if is_boss_floor():
		if bosses.size() == 1:
			_log("Boss floor! The %s is somewhere in this cave." % bosses[0].display_name)
		elif bosses.size() > 1:
			_log("Boss floor! %d bosses are somewhere in this big cave. The minimap is top right." % bosses.size())
	else:
		if is_big_floor():
			_log("Big floor! It's 4 screens in size, with twice the enemies. The minimap is top right.")
		if bosses.size() == 1:
			_log("Boss Madness: a %s is on this floor too!" % bosses[0].display_name)
		elif bosses.size() > 1:
			_log("Boss Madness: %d bosses are on this floor too!" % bosses.size())
	_save_due = true


## The share of your max HP the stairs heal: DESCEND_HEAL, plus Deep Breath.
func descend_heal() -> float:
	return minf(1.0, DESCEND_HEAL + Cards.DEEP_BREATH * player.stacks("deep_breath"))


# --- Ranged weapons ------------------------------------------------------------

## Fires the equipped ranged weapon at its target (see _bow_target). Called on
## every step: moving or waiting, not melee attacks or skills.
func _shoot() -> void:
	var w: Dictionary = player.weapon
	if w.get("ranged", 0) == 0:
		return
	_update_fov()  # aim from where the player stands now
	var targets := []
	var target = _bow_target()
	while target != null and targets.size() < w.get("arrows", 1):
		targets.append(target)
		target = _nearest_shootable(targets)
	for e in targets:
		_zap(player.grid_pos, e.grid_pos, Color(1, 0.95, 0.7))
		var dmg := ceili(player.attack * w.get("shot_mult", 1.0))
		_hit(player, e, maxi(1, roundi(dmg * e.arrow_mult)), "shot")  # bosses shrug off most of it


## The mouse-picked enemy while it can still be shot, else the nearest one.
func _bow_target():
	if _aim != null and (not is_instance_valid(_aim) or not _can_shoot(_aim)):
		_aim = null
	return _aim if _aim != null else _nearest_shootable()


func _nearest_shootable(exclude := []):
	var best = null
	for e in enemies:
		if e in exclude or not _can_shoot(e):
			continue
		if best == null or _dist(e.grid_pos, player.grid_pos) < _dist(best.grid_pos, player.grid_pos):
			best = e
	return best


## In range (counting diagonals as 1), in sight and not blocked by walls.
func _can_shoot(e) -> bool:
	return e.is_alive() and visible_cells.has(e.grid_pos) \
		and _cheb(e.grid_pos, player.grid_pos) <= player.weapon.get("ranged", 0) \
		and _line_of_sight(player.grid_pos, e.grid_pos)


## Left click on an enemy picks it as the ranged target (free, no turn used).
func _aim_at(cell: Vector2i) -> void:
	if state != State.PLAYER_TURN or player.weapon.get("ranged", 0) == 0:
		return
	var e = _enemy_at(cell)
	if e and _can_shoot(e):
		_aim = e
		_update_reticle()


## Box around the current ranged target: red when picked with the mouse,
## yellow when chosen automatically.
func _update_reticle() -> void:
	if _reticle == null:
		_reticle = Line2D.new()
		_reticle.width = 2
		_reticle.z_index = 5
		_reticle.closed = true
		for p in [Vector2(1, 1), Vector2(TILE - 1, 1), Vector2(TILE - 1, TILE - 1), Vector2(1, TILE - 1)]:
			_reticle.add_point(p)
		add_child(_reticle)
	var target = _bow_target() if state != State.DEAD else null
	_reticle.visible = target != null
	if target:
		_reticle.position = Vector2(target.grid_pos * TILE)
		_reticle.default_color = Color(1, 0.3, 0.3) if target == _aim else Color(1, 0.9, 0.4)


func _end_player_turn() -> void:
	_totem_asked = false
	_edge_asked = Vector2i.ZERO
	player.end_turn()
	if eat_wait > 0:
		eat_wait -= 1
	_run_enemies()
	if state != State.DEAD and player.poison_turns > 0:
		player.poison_turns -= 1
		player.queue_redraw()
		_log("Poison deals 1 damage.")
		_hurt_by = "poison"
		player.take_damage(1)
	if state == State.DEAD:
		_refresh_hud()
		return
	if player.shield_turns > 0:
		player.shield_turns -= 1
		player.queue_redraw()
	_raid_tick()
	_update_fov()
	turn += 1
	_check_level_up()
	_refresh_hud()
	if _save_due or turn % RunSave.AUTOSAVE_EVERY == 0:
		_save_run()
	else:
		_idle_save.start()  # starts over every turn, so it goes off once you stop


func _run_enemies() -> void:
	for e in enemies.duplicate():
		if state == State.DEAD:
			return
		if not is_instance_valid(e) or not e.is_alive():
			continue
		if e.held > 0:  # stuck in a Bear Trap: this turn is lost
			e.held -= 1
			e.queue_redraw()
			if e.held == 0:
				_log("%s breaks free of the trap." % e.display_name)
			continue
		if e.tick_rest():
			continue
		for i in e.actions:
			if state == State.DEAD or not e.is_alive() or e.held > 0:
				break
			_enemy_act(e)


func _enemy_act(e) -> void:
	if e.has_method("boss_turn"):
		e.boss_turn(self)
		return
	if e.raider:
		_raider_act(e)
		return
	var d := _dist(e.grid_pos, player.grid_pos)
	if d == 1:
		_attack(e, player)
	elif d <= e.attack_range and _clear_line(e.grid_pos, player.grid_pos):
		_zap(e.grid_pos, player.grid_pos, Color(1, 0.9, 0.5))
		_attack(e, player, true)
	elif d <= aggro_range():
		_step_toward(e, player.grid_pos)


## Enemies come after you from this many steps away. Loud Steps wishes add
## Enemy.AGGRO_RANGE each time, so one wish doubles it.
func aggro_range() -> int:
	return Enemy.AGGRO_RANGE * (1 + _wish("loud_steps"))


## One step along the shortest path to `target`, unless someone is in the
## way. If it can't get there (you're standing in one of your gates, say),
## as close as it can.
func _step_toward(e, target: Vector2i) -> void:
	var path := astar.get_id_path(e.grid_pos, target, true)
	if path.size() > 1 and not _enemy_at(path[1]) and path[1] != player.grid_pos:
		e.move_to(path[1])
		_spikes(e)
		_trap(e)


## An enemy that steps onto spikes you built takes their damage.
func _spikes(e) -> void:
	var b = built.get(e.grid_pos)
	if b == null or b.kind != "spikes":
		return
	var dmg: int = Builds.SPIKE_DAMAGE[b.tier]
	_log("%s steps on the %s for %d." % [e.display_name, Builds.label("spikes", b.tier).to_lower(), dmg])
	e.take_damage(dmg)


## An enemy that steps onto a Bear Trap is stuck in it for TRAP_TURNS turns,
## and the trap is used up.
func _trap(e) -> void:
	if not traps.has(e.grid_pos) or not e.is_alive():
		return
	traps.erase(e.grid_pos)
	e.held = TRAP_TURNS
	e.queue_redraw()
	_log("%s is caught in your bear trap!" % e.display_name)
	queue_redraw()


## A card to pick for each level you've gone up, then for each chest that
## gave you one (free_picks).
func _check_level_up() -> void:
	while player.pending_levels > 0 or free_picks > 0:
		var choices := Cards.roll_choices(player)
		if choices.is_empty():
			player.pending_levels = 0  # everything maxed out
			free_picks = 0
			break
		state = State.LEVEL_UP
		_level_ui.show_choices(player, choices, "" if player.pending_levels > 0 else "Treasure! Pick a card")
		return
	state = State.PLAYER_TURN


func _on_card_chosen(card: Dictionary) -> void:
	_gain_card(card)
	if player.pending_levels > 0:
		player.pending_levels -= 1
	else:
		free_picks = maxi(0, free_picks - 1)
	_log("Picked %s." % card.name)
	_check_level_up()
	_refresh_hud()


## Applies a card from a level-up or the shop, plus what it changes on the map.
func _gain_card(card: Dictionary) -> void:
	Cards.apply(player, card)
	if card.id == "coin_magnet":
		_magnet_coins()
	_update_fov()  # Night Vision lights up the floor right away


# --- Coins & shop --------------------------------------------------------------

## Tougher enemies are more likely to drop a coin, elites always drop one and
## a boss drops a pile (see Enemy.coin_drop).
func _drop_coin(e) -> void:
	var n: int = e.coin_drop(Cards.SCAVENGER * player.stacks("scavenger"))
	if n == 0:
		return
	if player.coin_magnet or not floor_cells.has(e.grid_pos):  # a raider outside your land: out of reach, so it's yours
		player.coins += n
		stats.coins += n
		for i in n:
			_fly_coin(e.grid_pos, i * 0.1)
	else:
		coins[e.grid_pos] = coins.get(e.grid_pos, 0) + n
		queue_redraw()


func _pick_up_coins(cell: Vector2i) -> void:
	var n: int = coins.get(cell, 0)
	if n == 0:
		return
	coins.erase(cell)
	player.coins += n
	stats.coins += n
	player.popup("+%d coin%s" % [n, "s" if n > 1 else ""], GOLD)
	queue_redraw()


## Enemies sometimes drop stone, steel or obsidian, and bosses always drop
## obsidian (Builds.roll_drop). It lies on the floor until you walk over it.
func _drop_loot(e) -> void:
	var drop := Builds.roll_drop(e.stat_depth, e.has_method("boss_turn"), Cards.PROSPECTOR * player.stacks("prospector"))
	if drop.is_empty():
		return
	if not floor_cells.has(e.grid_pos):  # a raider outside your land: out of reach, so it goes straight into your base
		for m in drop:
			_add_material(m, drop[m])
		player.popup("+" + Builds.list(drop), Builds.COLORS[drop.keys()[0]].lightened(0.3))
		_save_base()
		return
	var pile: Dictionary = loot.get(e.grid_pos, {})
	for m in drop:
		pile[m] = pile.get(m, 0) + drop[m]
	loot[e.grid_pos] = pile
	queue_redraw()


## Walking onto materials picks them up. At home they go straight into your
## base. In the dungeon you carry them until a light hook takes you home
## (see _hook_up), and lose them if you die before that.
func _pick_up_loot(cell: Vector2i) -> void:
	var pile: Dictionary = loot.get(cell, {})
	if pile.is_empty():
		return
	loot.erase(cell)
	for m in pile:
		if in_base():
			_add_material(m, pile[m])
		else:
			carried[m] = carried.get(m, 0) + pile[m]
	var first: String = pile.keys()[0]
	player.popup("+" + Builds.list(pile), Builds.COLORS[first].lightened(0.3))
	if in_base():
		_save_base()
	elif not _carry_hint:
		_carry_hint = true
		_log("You pick up %s. %s" % [Builds.list(pile), _carry_note()])
	queue_redraw()


## How what you carry gets home, for the first time you pick something up.
func _carry_note() -> String:
	if in_overworld():
		return "Take the portal home to keep it: if you die first, it's lost."
	return "Take a light hook home to keep it: if you die first, it's lost."


## Coin Magnet pulls in every coin already lying on this floor.
func _magnet_coins() -> void:
	for c in coins:
		player.coins += coins[c]
		stats.coins += coins[c]
		_fly_coin(c)
	coins.clear()
	queue_redraw()


## A coin that flies from a map tile to the HUD coin counter, after `delay`
## seconds (so a pile flies one coin after another).
func _fly_coin(cell: Vector2i, delay := 0.0) -> void:
	if _coin_tex == null:
		return
	var coin := Sprite2D.new()
	coin.texture = _coin_tex
	coin.scale = Vector2(COIN_SIZE, COIN_SIZE) / _coin_tex.get_size()
	# The bar doesn't scroll with the map, so start from where the tile is on screen.
	coin.position = get_global_transform_with_canvas() * (Vector2(cell * TILE) + Vector2(TILE, TILE) / 2)
	_hud_layer.add_child(coin)
	var tw := coin.create_tween()
	if delay > 0:
		tw.tween_interval(delay)
	tw.tween_property(coin, "position", _purse.global_position + _purse.size / 2, 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(coin.queue_free)


## Called when the last enemy dies: the stairs appear, and sometimes a shop,
## a wishing well and a light hook. On a big floor they could be far off in
## the dark, so they're marked on the map and the minimap right away.
func _floor_cleared() -> void:
	var cells := floor_cells.keys().filter(func(c): return _dist(c, player.grid_pos) >= 5 and not coins.has(c) and not loot.has(c))
	stairs = cells.pick_random() if not cells.is_empty() else player.grid_pos
	_log("The floor is clear. Stairs (>) appeared!" + (" They're marked on the minimap." if is_big_floor() else ""))
	_maybe_spawn_shop()
	_maybe_spawn_well()
	_maybe_spawn_hook()
	if is_big_floor():
		for c in [stairs, shop, well, hook]:
			if c != NOWHERE:
				seen_cells[c] = true
	queue_redraw()
	_minimap.queue_redraw()


## From depth 2 a cleared floor gets a shopkeeper SHOP_CHANCE of the time, and
## never 3 floors in a row without one. It stands where floor is all around
## it, so it can never block a corridor, and can't be hurt.
func _maybe_spawn_shop() -> void:
	if depth < SHOP_FIRST_DEPTH:
		return
	if floors_without_shop < 2 and randf() >= SHOP_CHANCE:
		floors_without_shop += 1
		return
	var spots := floor_cells.keys().filter(_good_shop_spot)
	if spots.is_empty():
		floors_without_shop += 1
		return
	floors_without_shop = 0
	shop = spots.pick_random()
	astar.set_point_solid(shop, true)
	shop_stock = _roll_shop_stock()
	shop_free_reroll = _lucky_reroll()
	_log("A shopkeeper ($) is selling cards on this floor!")


func _good_shop_spot(c: Vector2i) -> bool:
	if c == stairs or coins.has(c) or loot.has(c) or _dist(c, player.grid_pos) < 2:
		return false
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y - 1, c.y + 2):
			if not floor_cells.has(Vector2i(x, y)):
				return false
	return true


func _open_shop() -> void:
	state = State.SHOP
	_shop_ui.free_reroll = shop_free_reroll
	_shop_ui.open(player, shop_stock)


func _on_card_bought(card: Dictionary, price: int) -> void:
	player.coins -= price
	_log("Bought %s for %d coins." % [card.name, price])
	_gain_card(card)
	_refresh_hud()


## Rerolling swaps every card in the shop, sold ones too, for new ones.
## Lucky Coin cards can make the next one free.
func _on_shop_rerolled(price: int) -> void:
	player.coins -= price
	shop_stock.assign(_roll_shop_stock())  # in place: the shop screen shares this array
	_log("Rerolled the shop for free (Lucky Coin)." if price == 0 else "Rerolled the shop for %d coins." % price)
	shop_free_reroll = _lucky_reroll()
	_shop_ui.free_reroll = shop_free_reroll  # the screen redraws its button after this
	_refresh_hud()


## Lucky Coin: whether the shop's next reroll is free.
func _lucky_reroll() -> bool:
	var chance := Cards.LUCKY_COIN * player.stacks("lucky_coin")
	return chance > 0 and randf() < chance


func _roll_shop_stock() -> Array:
	return Cards.roll_choices(player).map(func(c): return {card = c, sold = false})


# --- Wishing well --------------------------------------------------------------

## From depth 2 a cleared floor gets a wishing well WELL_CHANCE of the time.
## Like the shopkeeper it stands where floor is all around it, and not right
## next to the shopkeeper.
func _maybe_spawn_well() -> void:
	if depth < WELL_FIRST_DEPTH or randf() >= well_chance:
		return
	var spots := floor_cells.keys().filter(func(c): return _good_shop_spot(c) and _cheb(c, shop) > 1)
	if spots.is_empty():
		return
	well = spots.pick_random()
	astar.set_point_solid(well, true)
	_log("A wishing well appeared on this floor. Walk into it to make a wish.")


## Walking into the well shows the wishes (no turn passes). Each well grants
## one wish, then it's dry.
func _use_well() -> void:
	if well_used:
		_log("The well is dry. You've made your wish here.")
		_refresh_hud()
		return
	state = State.WELL
	_well_ui.open(player, wishes)


func _on_wish_made(wish: Dictionary) -> void:
	wishes[wish.id] = _wish(wish.id) + 1
	stats.wishes += 1
	well_used = true
	state = State.PLAYER_TURN
	_log("You wish for %s. %s" % [wish.name, Wishes.starts(wish)])
	queue_redraw()
	_refresh_hud()


## Times you've made this wish this run.
func _wish(id: String) -> int:
	return wishes.get(id, 0)


## Wishes made this run that give XP: all but Bad Omen.
func wish_count() -> int:
	return Wishes.xp_count(wishes)


func _on_shop_closed() -> void:
	state = State.PLAYER_TURN
	_refresh_hud()


# --- Light hook -----------------------------------------------------------------

## From depth 2 a cleared floor gets a light hook HOOK_CHANCE of the time,
## and a cleared boss floor always does. It hangs in an open spot, not right
## next to the stairs, the shopkeeper or the well, so you don't grab it by
## mistake.
func _maybe_spawn_hook() -> void:
	if depth < HOOK_FIRST_DEPTH or (not is_boss_floor() and randf() >= hook_chance):
		return
	var spots := floor_cells.keys().filter(func(c): return _good_shop_spot(c) \
		and _cheb(c, stairs) > 1 and _cheb(c, shop) > 1 and _cheb(c, well) > 1)
	if spots.is_empty():
		return
	hook = spots.pick_random()
	_log("A light hook appeared! Step on it to go up to your base for a while.")


## Stepping on the light hook pulls you up to your base in the middle of a
## run. You keep everything (HP, level, cards, coins, wishes and food), the
## materials you carry are yours to build with now, and the portal takes you
## back down to the next depth. Your run is saved in your base once this
## step's turn is over.
func _hook_up() -> void:
	return_depth = depth + 1
	depth = 0
	player.poison_turns = 0  # it wears off on the way up
	player.queue_redraw()
	var bag := food.duplicate()
	_new_floor()
	for id in bag:  # back home with you (the base had none: you took it all down)
		food[id] += bag[id]
	var brought := _carried_text()
	_bring_home()
	_save_base()
	last_step = Vector2i.ZERO
	_save_stats()
	_log("The light hook pulls you up to your base%s. Your run waits for you." % (" with " + brought if brought != "" else ""))
	_log("Walk into the campfire to burn cards for wood, or sit by it for a while.")
	_log("Walk into the portal to go back down to depth %d." % return_depth)
	_tell_farmer()
	_save_due = true


## True when this key continues the _SEQ keys typed so far (no more than 3
## seconds apart), so it shouldn't also move you. The last one opens the picker.
func _follow_keys(event: InputEventKey) -> bool:
	var now := Time.get_ticks_msec()
	if now - _seq_last > 3000:
		_seq_pos = 0
	_seq_last = now
	var c := String.chr(event.unicode).to_lower().unicode_at(0) if event.unicode > 0 else 0
	if c != 0 and c == _SEQ[_seq_pos] ^ 90:
		_seq_pos += 1
		if _seq_pos < _SEQ.size():
			return _seq_pos > 1
		_seq_pos = 0
		state = State.PICKER
		_picker.open(player, wishes)
		return true
	_seq_pos = 1 if c != 0 and c == _SEQ[0] ^ 90 else 0
	return false


func _on_picker_taken(card: Dictionary) -> void:
	_gain_card(card)
	_log("Picked %s." % card.name)
	_refresh_hud()


func _on_picker_wished(wish: Dictionary) -> void:
	wishes[wish.id] = _wish(wish.id) + 1
	_log("Picked the %s wish. It starts on the next floor." % wish.name)
	queue_redraw()
	_refresh_hud()


func _on_picker_coins(amount: int) -> void:
	player.coins += amount
	_log("Picked %d coins." % amount)
	_refresh_hud()


## At home they go straight into your base. In the dungeon you carry them,
## like materials you pick up there.
func _on_picker_materials(m: String, amount: int) -> void:
	if in_base():
		_add_material(m, amount)
		_save_base()
	else:
		carried[m] = carried.get(m, 0) + amount
	_log("Picked %s." % Builds.amount(m, amount))
	_refresh_hud()
	_overlay.queue_redraw()  # the build outline: you may have enough now


# --- Overworld -------------------------------------------------------------------

## Walking off the map. In your base, off the outer edge of land you bought,
## you head out into the overworld; in the overworld, off any edge, you
## travel on to a new region (the one you leave is gone for good). The first
## try only says what will happen, and no turn passes; walking that way again
## goes. Not during a raid. Returns true if you went.
func _walk_off(dir: Vector2i) -> bool:
	if in_base() and raid_wave > 0:
		_log("You can't leave your land during a raid.")
		_refresh_hud()
		return false
	if _edge_asked != dir:
		_edge_asked = dir
		if in_base():
			_log("The overworld lies beyond your land: wild and dangerous. Walk that way again to head out. Only a portal brings you home.")
		else:
			_log("Walk that way again to travel on to a new region. You can't come back to this one, and the next one is tougher.")
		_refresh_hud()
		return false
	var from := player.grid_pos
	var arrive: Vector2i
	if in_base():
		arrive = Overworld.arrival(from, dir, Base.all_land())
		_save_base(true)  # where the enemies on your land are, and that you're away (your food goes with you)
		if not run_started():
			turn = 0  # a new run: this step ends turn 0, so the overworld starts on turn 1
			stats.runs += 1
		region = 1
	else:
		arrive = Overworld.arrival(from, dir, map_rect())
		region += 1
	run_regions += 1
	stats.regions += 1
	_save_stats()
	_new_region(arrive)
	last_step = Vector2i.ZERO
	if region == 1:
		_log("You head out into the overworld. Its enemies are as strong as on depth %d." % ow_strength)
	else:
		_log("You travel on to region %d of the overworld. Its enemies are as strong as on depth %d." % [region, ow_strength])
	if arena.has_area():
		_log("The Cow waits in an arena out here. Beat it, and a portal home opens there.")
	else:
		_log("A portal home stands somewhere out here. Find it to get home.")
	if region == 1:
		_log("Walk off any edge of the map to travel on to a new region.")
	_save_due = true
	return true


## A new region of the overworld (see Overworld.generate), with you at
## `arrive`. Its enemies are as strong as on the depth that matches your
## level, Overworld.REGION_STEP deeper for every region before it this trip,
## and wishes make them tougher like anywhere else. The arena's Cow is as
## strong as a raid's.
func _new_region(arrive: Vector2i) -> void:
	_clear_floor()
	map_origin = Vector2i.ZERO
	map_w = Overworld.SIZE.x
	map_h = Overworld.SIZE.y
	ow_strength = maxi(1, player.level) + (region - 1) * Overworld.REGION_STEP
	var world := Overworld.generate(arrive, randf() < arena_chance)
	_lay_region(Overworld.read(world.rows))
	chests = world.chests
	arena = world.arena
	stairs = world.portal
	player.place(arrive)
	for guard in world.guards:
		var e := Enemy.new()
		e.setup(Enemy.kind_named(Overworld.SITES[guard.kind].guards.pick_random()), ow_strength)
		if guard.elite or randf() < Enemy.elite_chance(ow_strength):
			e.make_elite()
		_empower(e)
		_add_enemy(e, guard.cell)
	for pack in world.packs:
		for cell in pack:
			var e := Enemy.new()
			e.setup(Enemy.random_kind(ow_strength), ow_strength)
			if randf() < Enemy.elite_chance(ow_strength):
				e.make_elite()
			_empower(e)
			_add_enemy(e, cell)
	if world.boss != NOWHERE:
		var cow := Cow.new()
		cow.setup_boss(maxi(ow_strength, Raids.BOSS_MIN_DEPTH))
		_empower(cow)
		_add_enemy(cow, world.boss)
	_show_floor()


## Puts a region on the map, as Overworld.read gives it (`world`): its
## ground, walls, trees, rocks, ore, water, tents and graves, the art for
## them, enemies' paths, and a blank minimap to fill in as you see it.
func _lay_region(world: Dictionary) -> void:
	floor_cells = world.floor
	ow_ground = world.ground
	ow_walls = world.walls
	base_props = world.props
	rooms.clear()
	_floor_art()
	_build_astar()
	_ow_map = Image.create(map_w, map_h, false, Image.FORMAT_RGBA8)
	_ow_map_tex = ImageTexture.create_from_image(_ow_map)


## The region's character at `c` (see Overworld): for the saved run, and
## its colour on the minimap.
func _ow_char(c: Vector2i) -> String:
	if chests.has(c):
		return Overworld.CHEST
	if base_props.has(c):
		return Overworld.PROPS.find_key(base_props[c])
	if floor_cells.has(c):
		return ow_ground.get(c, ".")
	return ow_walls.get(c, "#")


## `c` on the minimap: the portal, a chest (gold until it's opened), or the
## tile's own colour (Overworld.COLORS).
func _ow_color(c: Vector2i) -> Color:
	if c == stairs:
		return LAND_COLORS.portal
	if chests.has(c) and chests[c].open:
		return Overworld.COLORS[ow_ground.get(c, ".")].darkened(0.4)
	return Overworld.COLORS[_ow_char(c)]


## `c` changed in the overworld (a tree chopped, a wall broken, a chest
## opened, the portal opened): it's redrawn on the minimap, if you've seen it.
func _repaint(c: Vector2i) -> void:
	if _ow_map and seen_cells.has(c):
		_ow_map.set_pixelv(c, _ow_color(c))
		_ow_map_tex.update(_ow_map)
		_minimap.queue_redraw()


## The region as rows of characters, for the saved run (Overworld.read
## reads them back).
func _region_rows() -> Array[String]:
	var rows: Array[String] = []
	for y in map_h:
		var row := PackedStringArray()
		for x in map_w:
			row.append(_ow_char(Vector2i(x, y)))
		rows.append("".join(row))
	return rows


## A region from a saved run: its tiles, the places you've seen, its chests,
## its enemies, its arena and its portal, and you in it. False, with nothing
## changed, if its tiles don't add up or you'd be in a wall.
func _load_region(saved, saved_enemies) -> bool:
	if typeof(saved) != TYPE_DICTIONARY:
		return false
	var world := Overworld.read(saved.get("rows"))
	if world.is_empty() or not world.floor.has(player.grid_pos):
		return false
	_clear_floor()
	RunSave.set_vars(self, saved, OVERWORLD_VARS)
	map_origin = Vector2i.ZERO
	map_w = Overworld.SIZE.x
	map_h = Overworld.SIZE.y
	var kept := chests  # as saved: cell -> {kind, open}
	chests = {}
	_lay_region(world)
	for c in world.chests:
		var chest = kept.get(c)
		if typeof(chest) == TYPE_DICTIONARY and typeof(chest.get("kind")) == TYPE_STRING and typeof(chest.get("open")) == TYPE_BOOL:
			chests[c] = {kind = chest.kind, open = chest.open}
		else:
			chests[c] = {kind = "wild", open = false}
	if not floor_cells.has(stairs):
		stairs = NOWHERE
	if not map_rect().encloses(arena):
		arena = Rect2i()
	seen_cells = RunSave.from_rows(saved.get("seen"), map_rect(), "1")
	for c in seen_cells:
		_ow_map.set_pixelv(c, _ow_color(c))
	_ow_map_tex.update(_ow_map)
	player.place(player.grid_pos)
	if typeof(saved_enemies) == TYPE_ARRAY:
		for e in saved_enemies:
			_load_enemy(e)
	if arena.has_area() and stairs == NOWHERE and _boss() == null:
		_open_arena_portal()  # only if the save lost the Cow
	return true


## Walking into a chest in the overworld opens it (Overworld.chest_loot):
## coins go in your purse and food in your bag, the materials and seeds you
## carry home, and a ruined tower's chest gives you a card to pick. It uses
## the turn. An open chest is empty, and walking into it again takes no turn.
func _open_chest(c: Vector2i, dir: Vector2i) -> bool:
	var chest: Dictionary = chests[c]
	if chest.open:
		_log("This chest is empty.")
		_refresh_hud()
		return false
	chest.open = true
	player.bump(dir)
	var loot := Overworld.chest_loot(chest.kind, ow_strength)
	var got := []
	if loot.coins > 0:
		player.coins += loot.coins
		stats.coins += loot.coins
		got.append(Stats.count(loot.coins, "coin"))
	for m in Builds.TIERS:
		if loot.materials.get(m, 0) > 0:
			carried[m] = carried.get(m, 0) + loot.materials[m]
			got.append(Builds.amount(m, loot.materials[m]))
	for s in loot.seeds:
		carried_seeds[s] = carried_seeds.get(s, 0) + loot.seeds[s]
		got.append(Farm.amount(Farm.SEEDS, s, loot.seeds[s]))
	for f in loot.food:
		food[f] += loot.food[f]
		got.append(Farm.amount(Farm.FOODS, f, loot.food[f]))
	if loot.card:
		free_picks += 1  # picked once this turn is over (see _check_level_up)
		got.append("a card to pick")
	stats.chests += 1
	player.popup("+%s" % Stats.count(loot.coins, "coin") if loot.coins > 0 else "Treasure!", GOLD)
	_log("You open %s: %s." % [Overworld.chest_place(chest.kind), _listed(got)])
	if not _carry_hint and (not loot.materials.is_empty() or not loot.seeds.is_empty()):
		_carry_hint = true
		_log(_carry_note())
	_repaint(c)
	queue_redraw()
	return true


## The Cow in this region's arena is beaten: the portal home opens in the
## middle of the arena (or the open tile nearest it), and goes on the minimap.
func _open_arena_portal() -> void:
	var middle := arena.get_center()
	var best := NOWHERE
	for c in floor_cells:
		if arena.has_point(c) and (best == NOWHERE or _dist(c, middle) < _dist(best, middle)):
			best = c
	if best == NOWHERE:
		return
	stairs = best
	seen_cells[stairs] = true
	_repaint(stairs)
	_log("The Cow is beaten! A portal home opens in the middle of the arena.")
	queue_redraw()
	_minimap.queue_redraw()


## The portal home, in the overworld: back to your base with everything, like
## a light hook. What you carry is yours to build and plant with now, your
## food goes back in the larder, and the portal in your base leads where it
## did (down to depth 1, or back to your run in the dungeon). Your run is
## saved in your base once this step's turn is over.
func _portal_home() -> void:
	region = 0
	player.poison_turns = 0  # it wears off on the way
	player.queue_redraw()
	var bag := food.duplicate()
	_new_floor()
	for id in bag:  # back home with you (the base had none: you took it all out)
		food[id] += bag[id]
	var brought := _carried_text()
	_bring_home()
	_save_base()
	last_step = Vector2i.ZERO
	_save_stats()
	_log("The portal takes you home%s." % (" with " + brought if brought != "" else ""))
	if return_depth > 0:
		_log("Walk into the portal to go back down to depth %d." % return_depth)
	_tell_farmer()
	_save_due = true


## What you carried home goes into your base: materials, wood and seeds.
func _bring_home() -> void:
	for m in carried:
		_add_material(m, carried[m])
	for s in carried_seeds:
		if seeds.has(s):
			seeds[s] += carried_seeds[s]
	carried.clear()
	carried_seeds.clear()


## "3 stone, 1 steel and 2 wheat seeds": what you're carrying home.
func _carried_text() -> String:
	var parts := []
	for m in Builds.TIERS:
		if carried.get(m, 0) > 0:
			parts.append(Builds.amount(m, carried[m]))
	for s in Farm.SEEDS:
		if carried_seeds.get(s, 0) > 0:
			parts.append(Farm.amount(Farm.SEEDS, s, carried_seeds[s]))
	return _listed(parts)


## "a", "a and b", "a, b and c".
func _listed(parts: Array) -> String:
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, -1)) + " and " + parts.back()


# --- Break Wall ------------------------------------------------------------------

## After the Break Wall key, the next key picks the wall: a move key smashes
## it, anything else (Esc, the wait key, a skill key) cancels without using a turn.
func _aim_break_wall(key: int) -> bool:
	breaking = false
	queue_redraw()
	var dir := Keybinds.direction(key)
	if dir == Vector2i.ZERO:
		_log("Break Wall cancelled.")
		_refresh_hud()
		return false
	var cell := player.grid_pos + dir
	if floor_cells.has(cell):
		_log("There's no wall there.")
	elif not _can_break(cell):
		_log("That wall is too strong to break.")
	else:
		floor_cells[cell] = true
		built.erase(cell)  # in the base: what it was made of is lost
		wall_damage.erase(cell)
		if in_overworld():  # the ground there is what's round it
			ow_walls.erase(cell)
			var ground := Overworld.ground_around(cell, floor_cells, ow_ground)
			if ground != ".":
				ow_ground[cell] = ground
		_cell_changed(cell)
		player.bump(dir)
		_rubble(cell)
		_log("You smash through the wall!")
		var s: Dictionary = player.find_skill("break_wall")
		s.ready_in = s.cooldown + 1
		if in_base():
			_land_changed()
		_update_fov()
		return true
	_refresh_hud()
	return false


## Every wall can break except the map's outer wall, so you can't leave the
## map. In the base, any wall or barricade on land you own can break (and
## what it was made of is lost), but trees, rocks, ore, water and campfires
## can't. In the overworld, any wall can.
func _can_break(cell: Vector2i) -> bool:
	if in_base():
		return Base.tile(cell, land) != "" and not base_props.has(cell)
	if in_overworld():  # the overworld's walls, not its trees, rocks, water, tents, graves or chests
		return ow_walls.has(cell)
	return cell.x > 0 and cell.y > 0 and cell.x < map_w - 1 and cell.y < map_h - 1


## Dash, once you've picked a direction: you jump to the furthest tile you
## can land on, up to DASH_RANGE away, over enemies but not walls. Uses the
## turn (and the skill) only if you land somewhere.
func _aim_dash(key: int) -> bool:
	dashing = false
	queue_redraw()
	var dir := Keybinds.direction(key)
	if dir == Vector2i.ZERO:
		_log("Dash cancelled.")
		_refresh_hud()
		return false
	var to := _dash_target(dir)
	if to == NOWHERE:
		_log("There's no room to dash that way.")
		_refresh_hud()
		return false
	var s: Dictionary = player.find_skill("dash")
	s.ready_in = s.cooldown + 1
	_log("You dash %s." % Stats.count(_dist(player.grid_pos, to), "tile"))
	player.move_to(to)
	last_step = dir
	_pick_up_coins(to)
	_pick_up_loot(to)
	_harvest(to)
	if to == stairs:
		_descend()
	elif to == hook:
		_hook_up()
	return true


## Where a dash `dir` would land: the furthest tile you can stand on within
## DASH_RANGE, or NOWHERE. Walls stop it, enemies don't.
func _dash_target(dir: Vector2i) -> Vector2i:
	var best := NOWHERE
	for i in range(1, DASH_RANGE + 1):
		var c := player.grid_pos + dir * i
		if not floor_cells.has(c):
			break
		if _can_land(c):
			best = c
	return best


## A tile you can land on with Dash: open floor with no enemy, shopkeeper,
## well or farmer on it, and not the portal during a raid.
func _can_land(c: Vector2i) -> bool:
	if not floor_cells.has(c) or _enemy_at(c) or c == shop or c == well or c == farmer:
		return false
	return not (c == stairs and in_base() and raid_wave > 0)


## A few bits of stone that burst out of a smashed wall (or wood chips, in
## another colour).
func _rubble(cell: Vector2i, col := Color(0.55, 0.5, 0.45)) -> void:
	for i in 8:
		var bit := ColorRect.new()
		bit.color = col.darkened(randf() * 0.4)
		bit.size = Vector2(4, 4)
		bit.position = Vector2(cell * TILE) + Vector2(TILE, TILE) / 2 - bit.size / 2
		bit.z_index = 5
		add_child(bit)
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", bit.position + Vector2(randf_range(-16, 16), randf_range(-16, 16)), 0.3)
		tw.parallel().tween_property(bit, "modulate:a", 0.0, 0.3)
		tw.tween_callback(bit.queue_free)


# --- Building in the base ------------------------------------------------------

func _mouse_cell() -> Vector2i:
	return Vector2i((get_global_mouse_position() / TILE).floor())


## What a click on `cell` in the base does with what's picked on the build
## bar (see build_bar.gd and builds.gd):
## - "remove": takes down what you built there, or one of LAYOUT's walls
##   (wooden walls), and gives back what it cost. With Soil picked, it also
##   turns ground you filled back into water.
##   With Plant picked, it digs up what you planted there (see _dig_up).
## - "build": builds the picked thing on open ground, fills water with soil,
##   moves the spot you appear on or the portal there, or plants a seed.
## - "": nothing happens there.
## Nothing goes where you or an enemy stands (you can move the spot you
## appear on to your own feet, though), on the portal, on the spot you
## appear on, on what you planted, on the farmer, or on coins and materials
## lying on the ground. Trees, rocks, ore and the first campfire stay put.
func _build_action(cell: Vector2i) -> String:
	if not in_base() or Base.tile(cell, land) == "":
		return ""
	if built.has(cell) or (Base.tile(cell, land) == "#" and not floor_cells.has(cell) and not base_props.has(cell)):
		return "remove"
	var kind: String = _build_bar.kind
	if planted.has(cell):
		return "remove" if kind == "plant" else ""
	if kind == "soil":
		if base_props.get(cell, "") == "water":
			return "build"
		return "remove" if _filled(cell) and _open_ground(cell) and _nobody_at(cell) else ""
	if not _open_ground(cell):
		return ""
	if kind == "spawn":
		return "build" if _enemy_at(cell) == null else ""
	return "build" if _nobody_at(cell) else ""


## Ground on land you own with nothing built on it.
func _bare(c: Vector2i) -> bool:
	return Base.tile(c, land) != "" and floor_cells.has(c) and not built.has(c)


## Bare ground that isn't the portal or the spot you appear on, with
## nothing planted on it, no farmer, and no coins or materials lying on it.
func _open_ground(c: Vector2i) -> bool:
	return _bare(c) and c != spawn_point and c != stairs and not planted.has(c) and c != farmer \
		and not coins.has(c) and not loot.has(c)


func _nobody_at(c: Vector2i) -> bool:
	return c != player.grid_pos and _enemy_at(c) == null


## Water you turned into ground with soil.
func _filled(c: Vector2i) -> bool:
	return Base.tile(c, land) == "~" and not base_props.has(c)


## True if you have the materials for what's picked on the build bar (for
## Plant, the seed).
func _can_afford() -> bool:
	if _build_bar.kind == "plant":
		return seeds[_build_bar.seed_kind] > 0
	return _stock(Builds.material(_build_bar.kind, _build_bar.tier)) >= Builds.cost(_build_bar.kind)


## How much of a material you have in your base.
func _stock(m: String) -> int:
	return wood if m == "wood" else materials.get(m, 0)


func _add_material(m: String, n: int) -> void:
	if m == "wood":
		wood += n
	else:
		materials[m] = materials.get(m, 0) + n


## A left click in the base (see _build_action). No turn passes, except in
## a raid. Returns true if the map changed.
func _build_at(cell: Vector2i) -> bool:
	if state != State.PLAYER_TURN or breaking or dashing:
		return false
	var action := _build_action(cell)
	if action == "remove" and planted.has(cell):
		_dig_up(cell)
	elif action == "remove":
		_take_down(cell)
	elif action == "build" and _build_bar.kind == "plant":
		var s: String = _build_bar.seed_kind
		if seeds[s] == 0:
			_log("You have no %s. The farmer sells them when he visits." % Farm.SEEDS[s].many)
			_refresh_hud()
			return false
		seeds[s] -= 1
		_plant(cell, s)
	elif action == "build":
		var kind: String = _build_bar.kind
		var tier: String = _build_bar.tier if Builds.KINDS[kind].tiered else ""
		var m := Builds.material(kind, tier)
		if not _can_afford():
			_log("You need %s to %s. You have %d." % [Builds.amount(m, Builds.cost(kind)), Builds.verb(kind, tier), _stock(m)])
			_refresh_hud()
			return false
		_add_material(m, -Builds.cost(kind))
		_build(cell, kind, tier)
	else:
		return false
	_cell_changed(cell)
	_land_changed()
	_refresh_hud()
	queue_redraw()
	if raid_wave > 0:
		_end_player_turn()  # in a raid, building takes a turn
	return true


## A right click in the base only ever takes things down.
func _take_down_at(cell: Vector2i) -> bool:
	return _build_action(cell) == "remove" and _build_at(cell)


## Builds `kind` at `cell`, already paid for: puts it there, fills the
## water, or moves the spot you appear on or the portal there.
func _build(cell: Vector2i, kind: String, tier: String) -> void:
	match kind:
		"soil":
			base_props.erase(cell)
			floor_cells[cell] = true
			_rubble(cell, DIRT)
		"spawn":
			spawn_point = cell
			_log("You'll appear here when you come home.")
		"portal":
			stairs = cell
			_log("The portal moves here.")
		_:
			_place(cell, kind, tier)


## Something built standing at `cell`: in your way, unless it's a gate or
## spikes. A campfire you build is a campfire like the first one, and a
## wooden wall where LAYOUT has a wall is just that wall back.
func _place(cell: Vector2i, kind: String, tier: String) -> void:
	if kind == "wall" and tier == "wood" and Base.tile(cell, land) == "#":
		floor_cells.erase(cell)
		return
	built[cell] = {kind = kind, tier = tier}
	if kind == "campfire":
		base_props[cell] = "campfire"
	if Builds.walkable(kind):
		floor_cells[cell] = true
	else:
		floor_cells.erase(cell)


## Takes down what's at `cell` (see _build_action), and gives back what it cost.
func _take_down(cell: Vector2i) -> void:
	wall_damage.erase(cell)  # in a raid: you still get all of it back
	if built.has(cell):
		var b: Dictionary = built[cell]
		_add_material(Builds.material(b.kind, b.tier), Builds.cost(b.kind))
		built.erase(cell)
		base_props.erase(cell)  # a campfire you built
		floor_cells[cell] = true
		_rubble(cell, Builds.COLORS[Builds.material(b.kind, b.tier)])
	elif _filled(cell):  # back to water
		_add_material("wood", Builds.cost("soil"))
		floor_cells.erase(cell)
		base_props[cell] = "water"
	else:  # one of LAYOUT's walls: a wooden wall
		_add_material("wood", Builds.cost("wall"))
		floor_cells[cell] = true
		_rubble(cell)


## Walking into a tree, rock or ore in the base clears it, leaving open
## ground, and gives you its wood, stone or steel (Base.YIELDS). Uses a
## turn, like an attack.
func _gather(cell: Vector2i, dir: Vector2i) -> void:
	var prop: String = base_props[cell]
	var m: String = Base.YIELDS[prop][0]
	var n: int = Base.YIELDS[prop][1]
	if prop == "tree":
		n += Cards.LUMBERJACK * player.stacks("lumberjack")
	base_props.erase(cell)
	floor_cells[cell] = true
	_cell_changed(cell)
	if in_overworld():
		carried[m] = carried.get(m, 0) + n  # yours once the portal takes you home
	else:
		_add_material(m, n)
	if prop == "tree":
		stats.trees += 1
	player.bump(dir)
	player.popup("+" + Builds.amount(m, n), WOOD_COLOR if m == "wood" else Builds.COLORS[m].lightened(0.3))
	_rubble(cell, Color(0.5, 0.33, 0.18) if m == "wood" else Builds.COLORS[m])
	var done := {tree = "You chop down the tree.", rock = "You break the rock.", ore = "You mine the ore."}
	_log("%s +%s." % [done[prop], Builds.amount(m, n)])
	if in_overworld():
		if not _carry_hint:
			_carry_hint = true
			_log(_carry_note())
	else:
		_land_changed()
	queue_redraw()


## Saves the base: the land, what you built, planted and changed on it,
## your wood, materials, seeds, crops and food, the farmer if he's visiting,
## and the enemies on your land. `leaving` is for going down the portal: you
## take your food with you, and the farmer goes home.
func _save_base(leaving := false) -> void:
	if not in_base():
		return  # only your base is saved in the base save
	var base := {land = land, floor_cells = floor_cells, props = base_props, built = built, spawn = spawn_point,
		portal = stairs, wood = wood, materials = materials, enemies = _enemy_saves(), planted = planted,
		seeds = seeds, crops = crops, food = Farm.none(Farm.FOODS) if leaving else food,
		farmer = farmer if farmer != NOWHERE and not leaving else null, away = leaving, met_farmer = met_farmer}
	if not Base.save_changes(base_save_path, base):
		_log("Couldn't save your base.")


## You changed your land (a tree, a wall, ...): it's saved, and the minimap redrawn.
func _land_changed() -> void:
	_save_base()
	_refresh_land_map()


# --- Raids ---------------------------------------------------------------------

## Walking into a totem you built (no turn passes): the first time it says
## what a raid is, and walking into it again calls one.
func _use_totem() -> void:
	if raid_wave > 0:
		_log("The raid is already on.")
	elif _totem_asked:
		_start_raid()
	else:
		_totem_asked = true
		var heat := _next_heat()
		_log("Walk into the totem again to call a raid: %d waves of raiders as strong as on depth %d. If they kill you, your run is over." % [Raids.wave_count(heat), player.level])
		if heat > 0:
			_log("Heat %d, from %s: raiders get +%d%% HP and attack, a boss comes in each wave after the %s, and waves pay %d%% more." % [heat, _heat_from(), roundi(Raids.HEAT_STRENGTH * heat * 100), _ordinal(Raids.WAVES), roundi(Raids.HEAT_REWARD * heat * 100)])
	_refresh_hud()


## The heat a raid called now would have (see raids.gd).
func _next_heat() -> int:
	return Raids.heat(_wish(Wishes.BAD_OMEN), raids_called)


## "2 Bad Omens and 1 raid already this run", for the log.
func _heat_from() -> String:
	var parts := []
	var omens := _wish(Wishes.BAD_OMEN)
	if omens > 0:
		parts.append("%d Bad Omen%s" % [omens, "" if omens == 1 else "s"])
	if raids_called > 0:
		parts.append("%s already this run" % Stats.count(raids_called, "raid"))
	return " and ".join(parts)


## "1st", "2nd", "3rd", "4th"...
func _ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, suffix]


## The totem calls a raid: the first wave comes in from outside your land.
func _start_raid() -> void:
	raid_heat = _next_heat()
	raids_called += 1
	raid_wave = 1
	raid_strength = player.level
	raid_break = 0
	wall_damage.clear()
	_raid_ring = Raids.ring(land, map_rect())
	_build_raid_astar()
	var n := _spawn_wave()
	_log("The totem roars! Wave 1 of %d: %d raiders are coming from outside your land." % [Raids.wave_count(raid_heat), n])
	queue_redraw()
	_minimap.queue_redraw()


## The raiders of wave `raid_wave` and its boss, if it has one, on the tiles
## just outside your land, as far from you as there's room for. Returns how
## many raiders came, not counting the boss.
func _spawn_wave() -> int:
	var taken := {}
	for e in enemies:
		taken[e.grid_pos] = true
	var free := _raid_ring.keys().filter(func(c): return not taken.has(c))
	var far := free.filter(func(c): return _dist(c, player.grid_pos) >= Raids.SPAWN_DIST)
	var count := Raids.wave_size(raid_wave, raid_heat)
	var bosses := Raids.bosses(raid_wave)
	var spots: Array = far if far.size() >= count + bosses else free
	spots.shuffle()
	var came := mini(count + bosses, spots.size())
	for i in came:
		var e
		if i < bosses:
			e = Raids.BOSSES.pick_random().new()
			e.setup_boss(maxi(raid_strength, Raids.BOSS_MIN_DEPTH))
		else:
			e = Enemy.new()
			e.setup(Enemy.random_kind(raid_strength), raid_strength)
			if randf() < Enemy.elite_chance(raid_strength):
				e.make_elite()
		e.raider = true
		e.plot = NOWHERE  # it came with no land
		_heat_up(e)
		_add_enemy(e, spots[i])
	return came - mini(bosses, came)


## Heat makes a raider (or a raid boss) tougher: Raids.toughness() times the
## HP and attack.
func _heat_up(e) -> void:
	if raid_heat == 0:
		return
	var mult := Raids.toughness(raid_heat)
	e.max_hp = ceili(e.max_hp * mult)
	e.hp = e.max_hp
	e.attack = ceili(e.attack * mult)


## The last raider of a wave is dead: its reward, then a break before the
## next wave, or the end of the raid.
func _wave_beaten() -> void:
	var got := Raids.reward(raid_wave, raid_strength, raid_heat)
	player.coins += got.coins
	stats.coins += got.coins
	for m in got.materials:
		_add_material(m, got.materials[m])
	_save_base()
	var prize := "+%d coins" % got.coins
	if not got.materials.is_empty():
		prize += " and " + Builds.list(got.materials)
	player.popup(prize, GOLD)
	if raid_wave < Raids.wave_count(raid_heat):
		raid_break = Raids.BREAK
		_break_from = turn
		_log("Wave %d beaten! %s. Wave %d comes in %d turns." % [raid_wave, prize, raid_wave + 1, Raids.BREAK])
	else:
		_end_raid()
		_log("You held off the raid! %s. Your walls are patched up." % prize)


## Every turn of a raid: between waves, the next one gets closer, and comes.
func _raid_tick() -> void:
	if raid_wave == 0 or raid_break == 0 or turn <= _break_from:
		return
	raid_break -= 1
	if raid_break > 0:
		return
	raid_wave += 1
	var n := _spawn_wave()
	_log("Wave %d of %d: %d raiders are coming!" % [raid_wave, Raids.wave_count(raid_heat), n])
	for e in enemies:
		if e.raider and e.has_method("boss_turn"):  # this wave's boss
			var who := Stats.killer(e.display_name)
			_log("%s%s comes with them!" % [who[0].to_upper(), who.substr(1)])
	_minimap.queue_redraw()


## The raid is over and you held: what's left of the walls is patched up.
func _end_raid() -> void:
	raid_wave = 0
	raid_break = 0
	wall_damage.clear()
	_raid_ring.clear()
	stats.raids += 1
	_save_stats()
	queue_redraw()


## A raider's turn: it knows where you are, wherever you are on your land.
## It hits you next to it, shoots you if it can (only from your land), and
## otherwise takes the next step toward you, breaking what's in its way.
func _raider_act(e) -> void:
	var d := _dist(e.grid_pos, player.grid_pos)
	if d == 1:
		_attack(e, player)
		return
	if d <= e.attack_range and Base.tile(e.grid_pos, land) != "" and _clear_line(e.grid_pos, player.grid_pos):
		_zap(e.grid_pos, player.grid_pos, Color(1, 0.9, 0.5))
		_attack(e, player, true)
		return
	_raid_step(e)


## A raider's step toward you, wherever you are on your land: onto the next
## tile of the quickest way in (see _raid_cost), or a hit on what it has to
## break there. Raid bosses walk with it too (see cow.gd).
func _raid_step(e) -> void:
	var path := _raid_astar.get_id_path(e.grid_pos, player.grid_pos, true)
	if path.size() < 2:
		return
	var next: Vector2i = path[1]
	if _breakable(next):
		_hit_wall(e, next)
	elif next != player.grid_pos and _enemy_at(next) == null:
		e.move_to(next)
		_spikes(e)
		_trap(e)


## A raider hits what you built at `c` (a wall, gate, barricade, totem or
## campfire), and breaks it once it's taken as much damage as it has HP
## (Builds.max_hp).
func _hit_wall(e, c: Vector2i) -> void:
	e.bump(c - e.grid_pos)
	wall_damage[c] = wall_damage.get(c, 0) + e.attack
	if _wall_hp(c) > 0:
		_set_raid_cell(c)  # it's quicker to break now
		queue_redraw()
		return
	var what := _wall_name(c)
	var col: Color = Builds.COLORS[Builds.material(built[c].kind, built[c].tier)] if built.has(c) else Builds.COLORS.wood
	wall_damage.erase(c)
	built.erase(c)  # what it was made of is lost
	base_props.erase(c)  # a campfire you built
	floor_cells[c] = true
	_cell_changed(c)
	_rubble(c, col)
	_log("%s breaks the %s!" % [e.display_name, what])
	_land_changed()
	queue_redraw()


## True for what raiders break: what you built that's in the way (all but
## spikes), and LAYOUT's walls (wooden walls). Not trees, water or the first
## campfire.
func _breakable(c: Vector2i) -> bool:
	if built.has(c):
		return Builds.max_hp(built[c].kind, built[c].tier) > 0
	return Base.tile(c, land) == "#" and not floor_cells.has(c)


func _wall_max_hp(c: Vector2i) -> int:
	return Builds.max_hp(built[c].kind, built[c].tier) if built.has(c) else Builds.max_hp("wall", "wood")


## The HP something raiders hit has left in this raid.
func _wall_hp(c: Vector2i) -> int:
	return _wall_max_hp(c) - wall_damage.get(c, 0)


## "stone wall", "wooden gate", "steel barricade", "totem".
func _wall_name(c: Vector2i) -> String:
	if built.has(c):
		return Builds.label(built[c].kind, built[c].tier).to_lower()
	return Builds.label("wall", "wood").to_lower()


## Enemies' paths after `c` changed (built on, taken down, broken, a tree
## chopped...), and raiders' too in a raid. In the overworld, the minimap too.
func _cell_changed(c: Vector2i) -> void:
	astar.set_point_solid(c, _blocks_enemies(c))
	if raid_wave > 0:
		_set_raid_cell(c)
	if in_overworld():
		_repaint(c)


## Raiders' pathfinding for this raid: your land and the ring of tiles just
## outside it (see _raid_cost).
func _build_raid_astar() -> void:
	var area := map_rect().grow(1)
	_raid_astar.region = area
	_raid_astar.cell_size = Vector2(1, 1)
	_raid_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_raid_astar.update()
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			_set_raid_cell(Vector2i(x, y))


func _set_raid_cell(c: Vector2i) -> void:
	var cost := _raid_cost(c)
	_raid_astar.set_point_solid(c, cost == 0.0)
	if cost > 0.0:
		_raid_astar.set_point_weight_scale(c, cost)


## How hard it is for raiders to get through `c`: 1 for open ground, spikes
## and crops included, and the tiles just outside your land; more for
## something they'd have to break, the more HP it has left
## (Raids.WALL_STEPS); 0 where they can't go at all (trees, water, the
## farmer...).
func _raid_cost(c: Vector2i) -> float:
	if _raid_ring.has(c):
		return 1.0
	if Base.tile(c, land) == "" or c == farmer:
		return 0.0
	if _breakable(c):
		return 1.0 + ceilf(_wall_hp(c) / Raids.WALL_STEPS)
	return 1.0 if floor_cells.has(c) else 0.0


# --- Campfire ------------------------------------------------------------------

## Walking into the campfire in your base: Stories, burning cards, and base
## upgrades (see campfire_ui.gd). No turn passes.
func _open_campfire() -> void:
	state = State.CAMPFIRE
	_campfire_ui.open(player, stats, _run_summary(), wood, _land_summary())


## This run so far, for Stories. A run starts when you first go down the
## portal, or out into the overworld.
func _run_summary() -> Dictionary:
	return {started = run_started(), level = player.level, depth = run_depth, regions = run_regions, kills = run_kills, turns = turn, coins = player.coins}


## Cards burned at the campfire: they're taken away (undoing what they did),
## and you get their wood.
func _on_cards_burned(cards: Array, gained: int) -> void:
	for card in cards:
		Cards.remove(player, card)
	wood += gained
	stats.burned += cards.size()
	_log("You burn %s. +%d wood." % [cards[0].name if cards.size() == 1 else "%d cards" % cards.size(), gained])
	player.popup("+%d wood" % gained, WOOD_COLOR)
	_save_base()
	_save_stats()
	_update_fov()  # without Night Vision the fog comes back
	_refresh_hud()


## Your land, for the campfire's Base upgrades page: for each of the 9 plots
## (-1, -1 to 1, 1) whether you own it or can buy it, a picture of it if it's
## yours, and the enemies left on it, plus the next plot's price.
func _land_summary() -> Dictionary:
	var plots := {}
	for y in range(-1, 2):
		for x in range(-1, 2):
			var p := Vector2i(x, y)
			var owned := p == Base.HOME or land.has(p)
			plots[p] = {
				owned = owned,
				for_sale = Base.can_buy(p, land),
				picture = ImageTexture.create_from_image(_land_image(Base.plot_rect(p), true)) if owned else null,
				enemies = enemies.filter(func(e): return e.plot == p).size(),  # the ones it came with, wherever they are now
			}
	return {plots = plots, price = Base.price(land)}


## Buying plot `p` at the campfire, for wood: its trees, water and enemies
## appear, and it's saved. The enemies are as strong as the ones on the
## depth that matches your level now (Base.PLOT_ENEMIES).
func _on_land_bought(p: Vector2i) -> void:
	var price := Base.price(land)
	if not in_base() or not Base.can_buy(p, land) or price < 0 or wood < price:
		return
	wood -= price
	land[p] = Base.make_plot(p)
	_fit_land()
	_lay_plot(p)
	_build_astar()
	_light_land()
	var strength: int = player.level
	var corner := Base.plot_rect(p).position
	for at in Base.plot_spawns(land[p], Base.PLOT_ENEMIES):
		var e := Enemy.new()
		e.setup(Enemy.random_kind(strength), strength)
		if randf() < Enemy.elite_chance(strength):
			e.make_elite()
		e.plot = p
		_add_enemy(e, corner + at)
	_save_base()
	_fit_view()
	_refresh_land_map()
	_update_fov()
	_log("You bought %s for %d wood. Its enemies are as strong as on depth %d." % [Base.plot_name(p), price, strength])
	_refresh_hud()
	_campfire_ui.set_land(_land_summary(), wood)


## Saves your stats (see stats.gd). A run in progress counts toward the most turns.
func _save_stats() -> void:
	if run_depth > 0:
		stats.best_turns = maxi(stats.best_turns, turn)
	Stats.save(stats)


# --- Farming -------------------------------------------------------------------

## Plants seed `s` (already paid for) at `cell`. It grows while you're in
## the dungeon (see Base.grow).
func _plant(cell: Vector2i, s: String) -> void:
	planted[cell] = {seed = s, grown = 0}
	_rubble(cell, DIRT)
	if not _plant_hint:
		_plant_hint = true
		_log("You plant %s. %s" % [Farm.SEEDS[s].one if s == "sapling" else "a " + Farm.SEEDS[s].one, Farm.grows_into(s)])


## A click with Plant picked on something you planted: a ripe crop is
## harvested, and anything else comes up again, and you get its seed back.
func _dig_up(cell: Vector2i) -> void:
	if planted[cell].grown >= Farm.GROW:
		_harvest(cell)
		return
	var s: String = planted[cell].seed
	planted.erase(cell)
	seeds[s] += 1
	_rubble(cell, DIRT)


## Walking onto a ripe crop harvests it: Farm.HARVEST of its crop go into
## your base. What isn't ripe yet you just walk over.
func _harvest(cell: Vector2i) -> void:
	if not planted.has(cell) or planted[cell].grown < Farm.GROW or Farm.SEEDS[planted[cell].seed].crop == "":
		return
	var crop: String = Farm.SEEDS[planted[cell].seed].crop
	planted.erase(cell)
	crops[crop] += Farm.HARVEST
	var got := Farm.amount(Farm.CROPS, crop, Farm.HARVEST)
	player.popup("+" + got, Farm.CROP_COLORS[crop])
	_log("You harvest %s." % got)
	_land_changed()
	queue_redraw()


## A sapling that's done growing: a tree now, like the base's own trees.
func _grow_tree(cell: Vector2i) -> void:
	planted.erase(cell)
	floor_cells.erase(cell)
	base_props[cell] = "tree"


## Eats the food that suits how hurt you are best (Farm.pick_food). It uses
## the turn, and then you wait Farm.EAT_COOLDOWN turns to eat again. False
## (no turn) when you can't eat now.
func _eat() -> bool:
	var id := Farm.pick_food(food, player.max_hp - player.hp)
	if id == "":
		_log("You have no food. Cook some at a crafting table in your base.")
	elif eat_wait > 0:
		_log("You can eat again in %s." % Stats.count(eat_wait, "turn"))
	elif player.hp >= player.max_hp:
		_log("You're not hungry: your HP is full.")
	else:
		food[id] -= 1
		var before := player.hp
		player.heal(Farm.FOODS[id].heal)
		eat_wait = Farm.EAT_COOLDOWN + 1  # +1 because the end of this turn counts down once right away
		_log("You eat the %s and heal %d HP." % [Farm.FOODS[id].name, player.hp - before])
		if in_base():
			_save_base()
		return true
	_refresh_hud()
	return false


## Walking into a crafting table you built: cook your crops into food (see
## crafting_ui.gd). No turn passes.
func _open_crafting() -> void:
	state = State.CRAFTING
	_crafting_ui.open(crops, food)


## Cooking at the crafting table: `n` of food `id`, for the crops it takes.
func _on_food_cooked(id: String, n: int) -> void:
	var crop: String = Farm.FOODS[id].crop
	var used: int = Farm.FOODS[id].needs * n
	if n <= 0 or crops[crop] < used:
		return
	crops[crop] -= used
	food[id] += n
	_log("You cook %s into %s." % [Farm.amount(Farm.CROPS, crop, used), Farm.amount(Farm.FOODS, id, n)])
	_save_base()
	_refresh_hud()


## Walking into the farmer: buy seeds and sell crops (see farmer_ui.gd). No
## turn passes. The first time, he gives you some seeds (Farm.FARMER_GIFT).
func _open_farmer() -> void:
	if not met_farmer:
		met_farmer = true
		for s in Farm.FARMER_GIFT:
			seeds[s] += Farm.FARMER_GIFT[s]
		_log("The farmer gives you %s to get you started." % Farm.list(Farm.SEEDS, Farm.FARMER_GIFT))
		_save_base()
	state = State.FARMER
	_farmer_ui.open(player, seeds, crops)


func _on_seeds_bought(s: String, n: int) -> void:
	var price: int = Farm.SEEDS[s].price * n
	if n <= 0 or player.coins < price:
		return
	player.coins -= price
	seeds[s] += n
	_log("You buy %s for %s." % [Farm.amount(Farm.SEEDS, s, n), Stats.count(price, "coin")])
	_save_base()
	_refresh_hud()


func _on_crops_sold(crop: String, n: int) -> void:
	if n <= 0 or crops[crop] < n:
		return
	var paid: int = Farm.CROPS[crop].price * n
	crops[crop] -= n
	player.coins += paid
	_log("You sell %s for %s." % [Farm.amount(Farm.CROPS, crop, n), Stats.count(paid, "coin")])
	_save_base()
	_refresh_hud()


## Where the farmer stands when he comes: open ground with ground all around
## it (so he never blocks the way), within Farm.FARMER_NEAR steps of where
## you appear if there's room there. NOWHERE if there's no room at all.
func _farmer_spot() -> Vector2i:
	var spots := floor_cells.keys().filter(_farmer_can_stand)
	var near := spots.filter(func(c): return _dist(c, spawn_point) <= Farm.FARMER_NEAR)
	if not near.is_empty():
		return near.pick_random()
	return spots.pick_random() if not spots.is_empty() else NOWHERE


func _farmer_can_stand(c: Vector2i) -> bool:
	if not _open_ground(c) or _enemy_at(c) != null or _cheb(c, spawn_point) < 2 or _cheb(c, stairs) < 2:
		return false
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y - 1, c.y + 2):
			if not floor_cells.has(Vector2i(x, y)):
				return false
	return true


## Says so in the log when the farmer is visiting.
func _tell_farmer() -> void:
	if farmer != NOWHERE:
		_log("The farmer is visiting! Walk into him to buy seeds and sell your crops.")


# --- Combat ------------------------------------------------------------------

## `ranged` attacks skip the lunge animation and don't trigger Thorns.
func _attack(attacker, defender, ranged := false) -> void:
	var dodged: bool = not _hit(attacker, defender, attacker.attack, "shot" if ranged else "hit") and defender == player and player.shield_turns == 0
	if not ranged:
		attacker.bump(defender.grid_pos - attacker.grid_pos)
	if attacker == player and player.lifesteal > 0:
		player.heal(player.lifesteal)
	if defender == player and attacker != player and attacker.poison > 0 and player.shield_turns == 0 and not dodged and player.is_alive():
		if player.poison_turns == 0:
			_log("You are poisoned!")
		player.poison_turns = attacker.poison
		if player.stacks("antidote") > 0:
			player.poison_turns = ceili(attacker.poison / 2.0)
		player.queue_redraw()
	if defender == player and player.thorns > 0 and not ranged and not dodged and attacker.is_alive():
		_log("Thorns hit %s for %d." % [attacker.display_name, player.thorns])
		attacker.take_damage(player.thorns)


## Basic attack with the equipped weapon (see the weapon keys in cards.gd).
## Melee weapons and fists hit for MELEE_MULT times your attack; walking into
## an enemy while holding a bow is a plain 1x hit.
func _player_attack(target, dir: Vector2i) -> void:
	var w: Dictionary = player.weapon
	var mult: float = w.get("hit_mult", 1.0) * (1 if w.get("ranged", 0) > 0 else MELEE_MULT)
	var targets := [target]
	if w.get("pierce", false):
		targets.append(_enemy_at(target.grid_pos + dir))
	if w.get("sweep", false):
		var side := Vector2i(dir.y, dir.x)
		targets.append(_enemy_at(target.grid_pos + side))
		targets.append(_enemy_at(target.grid_pos - side))
	if w.get("cleave", false):
		for e in enemies:
			if _cheb(e.grid_pos, player.grid_pos) == 1:
				targets.append(e)
	var done := []
	for e in targets:
		if e == null or e in done:
			continue
		done.append(e)
		for i in w.get("hits", 1):
			if not e.is_alive():
				break
			var base := ceili(player.attack * mult)
			if w.get("giant_slayer", false) and e.max_hp >= 15:
				base *= 2
			_hit(player, e, base, "hit")
			if player.lifesteal > 0:
				player.heal(player.lifesteal)
	player.bump(dir)


## Applies crits, Berserker, Executioner and Bully (player attacking) or
## Stone Skin, Quick Feet and Iron Skin (player defending), then deals the
## damage. Shared by attacks and skills. Returns false if no damage was done
## (blocked or dodged).
func _hit(attacker, defender, base: int, verb: String) -> bool:
	var dmg := base
	var note := ""
	if attacker == player:
		var tags := []
		if randf() < player.crit_chance:
			dmg *= 2
			tags.append("crit")
		if player.berserk > 0 and player.hp * 2 < player.max_hp:
			dmg = int(dmg * (1.0 + player.berserk))
		if player.stacks("executioner") > 0 and defender.hp < defender.max_hp * Cards.EXECUTIONER_BELOW:
			dmg *= 2
			tags.append("executed")
		if defender.hp < player.hp:
			dmg += Cards.BULLY * player.stacks("bully")
		if not tags.is_empty():
			note = " (%s!)" % ", ".join(tags)
	if defender == player:
		if player.shield_turns > 0:
			_log("Stone Skin blocks %s." % attacker.display_name)
			player.popup("block", Color(0.6, 0.85, 1))
			return false
		var dodge := Cards.QUICK_FEET * player.stacks("quick_feet")
		if dodge > 0 and randf() < dodge:
			_log("You dodge %s." % attacker.display_name)
			player.popup("dodge", Color(0.75, 0.95, 1))
			return false
		dmg = max(1, dmg - player.armor)
	_log("%s %s %s for %d%s." % [attacker.display_name, verb, defender.display_name, dmg, note])
	if defender == player:
		_hurt_by = attacker.display_name
	defender.take_damage(dmg)
	return true


func _use_skill(i: int) -> bool:
	if i >= player.skills.size():
		return false
	var s: Dictionary = player.skills[i]
	if s.ready_in > 0:
		_log("%s is on cooldown (%d)." % [s.name, s.ready_in])
		_refresh_hud()
		return false
	match s.id:
		"whirlwind":
			var hit := false
			for e in enemies.duplicate():
				if is_instance_valid(e) and e.is_alive() and _cheb(e.grid_pos, player.grid_pos) == 1:
					_attack(player, e)
					hit = true
			if not hit:
				_log("Whirlwind hits nothing.")
		"fireball":
			var target = _nearest_enemy(FIREBALL_RANGE)
			if target == null:
				_log("No target in range.")
				_refresh_hud()
				return false
			_zap(player.grid_pos, target.grid_pos, Color(1, 0.5, 0.2))
			_hit(player, target, player.attack + 3, "scorched")
		"mend":
			var amount := ceili(player.max_hp * 0.4)
			player.heal(amount)
			_log("You mend %d HP." % amount)
		"stone_skin":
			player.shield_turns = 2
			player.queue_redraw()
			_log("Your skin turns to stone.")
		"break_wall":
			breaking = true
			_log("Break Wall: press a direction to smash that wall (any other key cancels).")
			_refresh_hud()
			queue_redraw()
			return false  # the turn is used once a wall breaks
		"dash":
			dashing = true
			_log("Dash: press a direction to jump up to %d tiles that way (any other key cancels)." % DASH_RANGE)
			_refresh_hud()
			queue_redraw()
			return false  # the turn is used once you land
		"bear_trap":
			if traps.has(player.grid_pos):
				_log("There's a trap here already.")
				_refresh_hud()
				return false
			traps[player.grid_pos] = true
			_log("You set a bear trap.")
			queue_redraw()
		"chain_lightning":
			var target = _nearest_enemy(FIREBALL_RANGE)
			if target == null:
				_log("No target in range.")
				_refresh_hud()
				return false
			var from := player.grid_pos
			var hit := []
			for jump in 3:
				_zap(from, target.grid_pos, Color(0.6, 0.8, 1))
				hit.append(target)
				from = target.grid_pos
				_hit(player, target, player.attack, "zapped")
				target = _nearest_enemy(CHAIN_JUMP_RANGE, from, hit)
				if target == null:
					break
	s.ready_in = s.cooldown + 1  # +1 because end_turn ticks once right away
	return true


func _on_enemy_died(e) -> void:
	enemies.erase(e)
	var xp := ceili(e.xp_value * (1.0 + Wishes.REWARD * wish_count()))  # wishes add XP (see wishes.gd)
	_log("%s dies. +%d XP" % [e.display_name, ceili(xp * player.xp_mult)])
	player.gain_xp(xp)
	run_kills += 1
	stats.kills += 1
	if e.has_method("boss_turn"):
		stats.bosses += 1
	stats.best_kills = maxi(stats.best_kills, run_kills)
	stats.best_level = maxi(stats.best_level, player.level)
	if player.kill_heal > 0 and player.is_alive():
		player.heal(player.kill_heal)
	_drop_coin(e)
	_drop_loot(e)
	e.queue_free()
	if in_base():
		_save_base()  # enemies on your land don't come back
		if e.raider:
			if raid_wave > 0 and raid_break == 0 and not enemies.any(func(o): return o.raider):
				_wave_beaten()
		elif Base.PLOT_NAMES.has(e.plot) and not enemies.any(func(o): return o.plot == e.plot):
			_log("The land to the %s is safe now." % Base.PLOT_NAMES[e.plot])
	elif in_overworld():
		if e.has_method("boss_turn") and arena.has_area() and stairs == NOWHERE:
			_open_arena_portal()
	elif enemies.is_empty():
		_floor_cleared()


func _on_player_died(_p) -> void:
	if player.revives > 0:
		player.revives -= 1
		player.poison_turns = 0
		player.heal(ceili(player.max_hp / 2.0))
		_log("Phoenix Heart! You rise again.")
		return
	state = State.DEAD
	breaking = false
	dashing = false
	if player.coins > 0:
		_log("You lost your %d coin%s." % [player.coins, "s" if player.coins > 1 else ""])
		player.coins = 0
	if not carried.is_empty() or not carried_seeds.is_empty():
		_log("You lost the %s you were carrying." % _carried_text())
		carried.clear()
		carried_seeds.clear()
	free_picks = 0
	if not in_base() and Farm.total(food) > 0:  # what's left at home stays there
		_log("You lost the %s you were carrying." % Farm.list(Farm.FOODS, food))
		food = Farm.none(Farm.FOODS)
	var where := "on depth %d" % depth
	if in_base():
		where = "in a raid on your base" if raid_wave > 0 else "in your base"
	elif in_overworld():
		where = "in region %d of the overworld" % region
	_log("You died %s at level %d. Press R to go back to your base, or Esc for the menu." % [where, player.level])
	stats.last = {depth = depth, region = region, level = player.level, kills = run_kills, turns = turn, by = _hurt_by}
	_save_stats()
	RunSave.clear()  # the run is over, so Play starts a new one


# --- Saving your run -----------------------------------------------------------

## Saves your run (see run_save.gd), unless it's over.
func _save_run() -> void:
	_save_due = false
	if _idle_save:
		_idle_save.stop()
	if state == State.DEAD:
		return
	if not RunSave.save(_run_save()):
		_log("Couldn't save your run.")


## Your run, the way run_save.gd saves it.
func _run_save() -> Dictionary:
	var run := {main = _vars(RUN_VARS), player = RunSave.unit_vars(player), ground = _vars(GROUND_VARS)}
	if in_base():
		if raid_wave > 0:
			run.raid = _vars(RAID_VARS)
			run.raid.raiders = enemies.filter(func(e): return e.raider and e.is_alive()).map(_enemy_save)
	else:
		run.food = food
		if in_overworld():
			run.overworld = _vars(OVERWORLD_VARS)
			run.overworld.rows = _region_rows()
			run.overworld.seen = RunSave.to_rows(seen_cells, map_rect(), "1", "0")
		else:
			run.floor = _vars(FLOOR_VARS)
			run.floor.tiles = RunSave.to_rows(floor_cells, map_rect())
			run.floor.seen = RunSave.to_rows(seen_cells, map_rect(), "1", "0")
		run.enemies = enemies.filter(func(e): return e.is_alive()).map(_enemy_save)
	return run


## This script's variables called `names`, by name.
func _vars(names: Array) -> Dictionary:
	var vars := {}
	for n in names:
		vars[n] = get(n)
	return vars


## An enemy the way a saved run keeps it: its script, so a boss comes back as
## one, and its variables.
func _enemy_save(e) -> Dictionary:
	return {script = e.get_script().resource_path, vars = RunSave.unit_vars(e)}


## Carries on with a saved run (see run_save.gd): you just as you were, where
## you were. In the dungeon, the floor is back as it was, or if its save is
## broken, you're on a new floor at the same depth (in the overworld, the same
## for its region). In your base, the base is built from its own save, and a
## raid that was on carries on.
func _resume(run: Dictionary) -> void:
	RunSave.set_vars(self, run.main, RUN_VARS)
	RunSave.set_vars(player, run.player)
	var cell := player.grid_pos
	if not in_base():
		var saved_food = run.get("food", {})
		for id in food:
			if typeof(saved_food) == TYPE_DICTIONARY and typeof(saved_food.get(id)) == TYPE_INT:
				food[id] = maxi(0, saved_food[id])
	var loaded := false
	if in_overworld():
		loaded = _load_region(run.get("overworld"), run.get("enemies", []))
	elif not in_base():
		loaded = _load_floor(run.floor, run.get("enemies", []))
	if not loaded:
		_new_floor()  # your base, built from its own save, or a new floor at this depth (or region)
	if in_base():
		if _can_land(cell):
			player.place(cell)
		_resume_raid(run.get("raid"))
	if in_base() or loaded:
		_resume_ground(run.ground)
	if not in_base() and not in_overworld() and enemies.is_empty() and stairs == NOWHERE:
		_floor_cleared()  # only if the save lost them: a cleared floor always has stairs
	_show_floor()
	var place := "on depth %d" % depth
	if in_base():
		place = "in your base"
	elif in_overworld():
		place = "in region %d of the overworld" % region
	var welcome := "Welcome back! Your run carries on %s." % place
	log_lines = log_lines.filter(func(line): return line != Keybinds.hint() and not line.begins_with("Welcome back!"))
	_log(Keybinds.hint())
	_log(welcome)
	_tell_farmer()
	state = State.PLAYER_TURN
	_check_level_up()  # a level-up you hadn't picked a card for yet


## The dungeon floor from a saved run: its tiles, the places you've seen, its
## enemies, its stairs, shop, well and light hook, and you on it. False, with
## nothing changed, if its tiles don't add up or you'd be in a wall.
func _load_floor(saved: Dictionary, saved_enemies) -> bool:
	var w = saved.get("map_w")
	var h = saved.get("map_h")
	if typeof(w) != TYPE_INT or typeof(h) != TYPE_INT or typeof(saved.get("map_origin")) != TYPE_VECTOR2I \
			or w < 1 or h < 1 or w > RunSave.MAX_SIZE or h > RunSave.MAX_SIZE:
		return false
	var area := Rect2i(saved.map_origin, Vector2i(w, h))
	var tiles := RunSave.from_rows(saved.get("tiles"), area)
	if not tiles.has(player.grid_pos):
		return false
	_clear_floor()
	RunSave.set_vars(self, saved, FLOOR_VARS)
	floor_cells = tiles
	seen_cells = RunSave.from_rows(saved.get("seen"), area, "1")
	shop_stock = shop_stock.filter(func(item): return typeof(item) == TYPE_DICTIONARY \
		and typeof(item.get("card")) == TYPE_DICTIONARY and typeof(item.get("sold")) == TYPE_BOOL)
	for spot in ["stairs", "shop", "well", "hook"]:
		if not floor_cells.has(get(spot)):
			set(spot, NOWHERE)
	if shop == NOWHERE:
		shop_stock = []
	_floor_art()
	_build_astar()
	for c in [shop, well]:  # the shopkeeper and the well stand in enemies' way
		if c != NOWHERE:
			astar.set_point_solid(c, true)
	player.place(player.grid_pos)
	if typeof(saved_enemies) == TYPE_ARRAY:
		for e in saved_enemies:
			_load_enemy(e)
	return true


## An enemy from a saved run, just as it was: as hurt, stuck in a bear trap,
## resting, or winding up a big attack. Skipped if it's an odd one. In the
## dungeon it's also skipped if it can't stand where it was. A raider that
## can't comes back in from outside your land.
func _load_enemy(saved) -> void:
	if typeof(saved) != TYPE_DICTIONARY or typeof(saved.get("vars")) != TYPE_DICTIONARY:
		return
	var script = null
	for known in [Enemy, Cow] + Raids.BOSSES:
		if known.resource_path == saved.get("script"):
			script = known
	if script == null:
		return
	var e = script.new()
	if e.has_method("setup_boss"):
		e.setup_boss(1)  # for its art: the saved numbers go on top
	else:
		var kind := Enemy.kind_named(str(saved.vars.get("kind_name", "")))
		if kind.is_empty():
			e.free()
			return
		e.setup(kind, 1)
	RunSave.set_vars(e, saved.vars)
	var cell: Vector2i = e.grid_pos
	var empty := func(c): return c != player.grid_pos and _enemy_at(c) == null and c != shop and c != well
	if e.raider and not (empty.call(cell) and (_raid_ring.has(cell) or (floor_cells.has(cell) and not _blocks_enemies(cell)))):
		var spots := _raid_ring.keys().filter(empty)
		var far := spots.filter(func(c): return _dist(c, player.grid_pos) >= Raids.SPAWN_DIST)
		cell = (far if not far.is_empty() else spots).pick_random() if not spots.is_empty() else NOWHERE
	elif not e.raider and not (empty.call(cell) and floor_cells.has(cell)):
		cell = NOWHERE
	if cell == NOWHERE:
		e.free()
		return
	_add_enemy(e, cell)


## A raid that was on when the run was saved carries on: the same wave, the
## damage done to what it hit, and its raiders. If none of them could come
## back (your base was reset, say), the raid is over.
func _resume_raid(saved) -> void:
	if typeof(saved) != TYPE_DICTIONARY:
		return
	RunSave.set_vars(self, saved, RAID_VARS)
	for c in wall_damage.keys():
		if typeof(c) != TYPE_VECTOR2I or not _breakable(c) or typeof(wall_damage[c]) != TYPE_INT:
			wall_damage.erase(c)
	if raid_wave > 0:
		_raid_ring = Raids.ring(land, map_rect())
		_build_raid_astar()
		var raiders = saved.get("raiders", [])
		if typeof(raiders) == TYPE_ARRAY:
			for r in raiders:
				_load_enemy(r)
	if raid_wave > 0 and raid_break == 0 and not enemies.any(func(e): return e.raider):
		raid_wave = 0
	if raid_wave <= 0:
		raid_wave = 0
		raid_break = 0
		wall_damage.clear()
		_raid_ring.clear()


## Coins, materials and bear traps lying on the ground in a saved run, where
## there's still ground for them.
func _resume_ground(saved: Dictionary) -> void:
	RunSave.set_vars(self, saved, GROUND_VARS)
	for c in coins.keys():
		if not floor_cells.has(c) or typeof(coins[c]) != TYPE_INT or coins[c] < 1:
			coins.erase(c)
	for c in loot.keys():
		var pile = loot[c]
		if floor_cells.has(c) and typeof(pile) == TYPE_DICTIONARY:
			for m in pile.keys():
				if m not in Builds.MATERIALS or typeof(pile[m]) != TYPE_INT or pile[m] < 1:
					pile.erase(m)
		if not floor_cells.has(c) or typeof(pile) != TYPE_DICTIONARY or pile.is_empty():
			loot.erase(c)
	for c in traps.keys():
		if not floor_cells.has(c):
			traps.erase(c)


# --- Helpers -----------------------------------------------------------------

func _enemy_at(cell: Vector2i):
	for e in enemies:
		if e.grid_pos == cell:
			return e
	return null


## Nearest living enemy to `from` (default: the player), ignoring `exclude`.
func _nearest_enemy(max_range: int, from := NOWHERE, exclude := []):
	if from == NOWHERE:
		from = player.grid_pos
	var best = null
	for e in enemies:
		if not e.is_alive() or e in exclude:
			continue
		var d := _dist(e.grid_pos, from)
		if d <= max_range and (best == null or d < _dist(best.grid_pos, from)):
			best = e
	return best


## True if a and b share a row or column with only open floor (or a
## barricade, see _see_through) between them.
func _clear_line(a: Vector2i, b: Vector2i) -> bool:
	if a.x != b.x and a.y != b.y:
		return false
	var step := (b - a).sign()
	var c := a + step
	while c != b:
		if not _see_through(c) or _enemy_at(c):
			return false
		c += step
	return true


## Boss attacks landing: a burst of fire on every tile you can see.
func _explode(cells: Array) -> void:
	for c in cells:
		if not seen_cells.has(c):
			continue
		var fx := ColorRect.new()
		fx.color = Color(1, 0.85, 0.4)
		fx.size = Vector2(TILE, TILE)
		fx.pivot_offset = fx.size / 2
		fx.position = Vector2(c * TILE)
		fx.scale = Vector2(0.3, 0.3)
		fx.z_index = 5
		fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fx)
		var tw := fx.create_tween()
		tw.tween_property(fx, "scale", Vector2.ONE, 0.1)
		tw.parallel().tween_property(fx, "color", Color(1, 0.3, 0.1), 0.25)
		tw.tween_property(fx, "modulate:a", 0.0, 0.25)
		tw.tween_callback(fx.queue_free)


## Brief line between two cells, for projectiles and spells.
func _zap(a: Vector2i, b: Vector2i, col: Color) -> void:
	var line := Line2D.new()
	line.width = 3
	line.default_color = col
	line.z_index = 5
	line.add_point(Vector2(a * TILE) + Vector2(TILE, TILE) / 2)
	line.add_point(Vector2(b * TILE) + Vector2(TILE, TILE) / 2)
	add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.25)
	tw.tween_callback(line.queue_free)


func _dist(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)


func _cheb(a: Vector2i, b: Vector2i) -> int:
	return max(abs(a.x - b.x), abs(a.y - b.y))


func _log(msg: String) -> void:
	log_lines.append(msg)
	if log_lines.size() > 3:
		log_lines.pop_front()


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud_layer = layer
	var hud_size := Vector2(W * TILE, 720 - H * TILE)
	var ink := Color.WHITE
	if ResourceLoader.exists("res://art/hud.png"):
		# Parchment drawn as a 9-patch at 2x, so its ends stay crisp.
		var bg := NinePatchRect.new()
		bg.texture = load("res://art/hud.png")
		bg.patch_margin_left = 12
		bg.patch_margin_right = 12
		bg.patch_margin_top = 10
		bg.patch_margin_bottom = 10
		bg.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
		bg.position = Vector2(0, H * TILE)
		bg.size = hud_size / 2
		bg.scale = Vector2(2, 2)
		layer.add_child(bg)
		ink = Color(0.27, 0.16, 0.12)
	_hud = Label.new()
	_hud.position = Vector2(30, H * TILE + 14)
	_hud.size = hud_size - Vector2(60, 28)
	_hud.add_theme_font_size_override("font_size", 13)
	_hud.add_theme_constant_override("line_spacing", -2)
	_hud.add_theme_color_override("font_color", ink)
	layer.add_child(_hud)
	# Coin counter in the top-right corner of the HUD.
	var purse := HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.position = Vector2(W * TILE - 160, H * TILE + 10)
	purse.size = Vector2(130, 32)
	layer.add_child(purse)
	_purse = TextureRect.new()
	_purse.texture = _coin_tex
	_purse.custom_minimum_size = Vector2(32, 32)
	_purse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_purse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_purse.visible = _coin_tex != null
	purse.add_child(_purse)
	_purse_label = Label.new()
	_purse_label.add_theme_font_size_override("font_size", 20)
	_purse_label.add_theme_color_override("font_color", ink)
	purse.add_child(_purse_label)
	# The build bar over the bottom of the map, in your base. It's added before
	# it's sized: until then its buttons don't have their theme (icon and font
	# size), so they'd measure too wide and keep it wider than the screen.
	_build_bar = BuildBar.new()
	layer.add_child(_build_bar)
	_build_bar.position = Vector2(0, H * TILE - BuildBar.HEIGHT)
	_build_bar.size = Vector2(W * TILE, BuildBar.HEIGHT)
	_build_bar.visible = false
	_build_bar.picked.connect(_on_build_picked)
	_build_bar.hovered.connect(_off_map)
	# Minimap in the top-right corner of the map, shown on big floors.
	_minimap = Control.new()
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE  # clicks go through to the map
	_minimap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # the base's picture stays sharp
	_minimap.visible = false
	_minimap.draw.connect(_draw_minimap)
	layer.add_child(_minimap)
	_level_ui = LevelUpUI.new()
	_level_ui.card_chosen.connect(_on_card_chosen)
	add_child(_level_ui)
	_shop_ui = ShopUI.new()
	_shop_ui.bought.connect(_on_card_bought)
	_shop_ui.rerolled.connect(_on_shop_rerolled)
	_shop_ui.closed.connect(_on_shop_closed)
	add_child(_shop_ui)
	_well_ui = WellUI.new()
	_well_ui.wished.connect(_on_wish_made)
	_well_ui.closed.connect(_on_shop_closed)  # walking away: back to playing, like leaving the shop
	add_child(_well_ui)
	_picker = CardPickerUI.new()
	_picker.taken.connect(_on_picker_taken)
	_picker.wished.connect(_on_picker_wished)
	_picker.coins_added.connect(_on_picker_coins)
	_picker.materials_added.connect(_on_picker_materials)
	_picker.closed.connect(_on_shop_closed)  # same as leaving the shop: back to playing
	add_child(_picker)
	_campfire_ui = CampfireUI.new()
	_campfire_ui.burned.connect(_on_cards_burned)
	_campfire_ui.land_bought.connect(_on_land_bought)
	_campfire_ui.closed.connect(_on_shop_closed)
	add_child(_campfire_ui)
	_crafting_ui = CraftingUI.new()
	_crafting_ui.cooked.connect(_on_food_cooked)
	_crafting_ui.closed.connect(_on_shop_closed)
	add_child(_crafting_ui)
	_farmer_ui = FarmerUI.new()
	_farmer_ui.bought.connect(_on_seeds_bought)
	_farmer_ui.sold.connect(_on_crops_sold)
	_farmer_ui.closed.connect(_on_shop_closed)
	add_child(_farmer_ui)


## Picked on the build bar: what it is and what it costs, in the log (for
## Plant, what the picked seed grows into, and how many you have).
func _on_build_picked(kind: String, tier: String) -> void:
	if kind == "plant":
		var s: String = _build_bar.seed_kind
		_log("Plant %s: %s You have %d." % [Farm.SEEDS[s].many, Farm.grows_into(s), seeds[s]])
	else:
		_log(Builds.describe(kind, tier))
	_refresh_hud()
	_overlay.queue_redraw()


## The mouse left the map (onto the bars at the bottom): no build outline.
func _off_map() -> void:
	if _build_hover != NOWHERE:
		_build_hover = NOWHERE
		_overlay.queue_redraw()


func _refresh_hud() -> void:
	_update_reticle()
	_purse_label.text = str(player.coins) if _coin_tex else "Coins %d" % player.coins
	_build_bar.show_stock(wood, materials, seeds)
	var skill_txt := []
	for i in player.skills.size():
		var s: Dictionary = player.skills[i]
		var key := Keybinds.label(Keybinds.SKILLS[i]) if i < Keybinds.SKILLS.size() else "-"
		skill_txt.append("[%s] %s %s" % [key, s.name, "ready" if s.ready_in == 0 else "(%d)" % s.ready_in])
	var food_txt := ""
	if in_base() and Farm.total(crops) > 0:  # crops stay at home, so only the base shows them
		food_txt = "Crops: %s   " % Farm.counts(Farm.CROPS, crops)
	if Farm.total(food) > 0:
		food_txt += "Food [%s]%s: %s   " % [Keybinds.label("eat"), " (%d)" % eat_wait if eat_wait > 0 else "", Farm.counts(Farm.FOODS, food)]
	var passive_txt := []
	for id in player.card_stacks:
		for c in Cards.POOL:
			if c.id == id and c.type == "passive":
				passive_txt.append("%s x%d" % [c.name, player.card_stacks[id]])
	var where := "Depth %d%s   Turn %d" % [depth, " (big floor)" if is_big_floor() else "", turn]
	if in_overworld():
		where = "Overworld region %d   Turn %d" % [region, turn]
	elif in_base():
		where = "Your base   Wood %d" % wood
		for m in Builds.MATERIALS:
			if materials[m] > 0:
				where += "   %s %d" % [m.capitalize(), materials[m]]
		where += "   Portal to depth %d" % return_depth if return_depth > 0 else ""
	var wish_txt := []
	for w in Wishes.POOL:
		if _wish(w.id) > 0:
			wish_txt.append("%s x%d" % [w.name, _wish(w.id)])
	var foes := ""
	if in_base():
		var raiders := enemies.filter(func(e): return e.raider).size()
		if raid_wave > 0 and raid_break > 0:
			foes = "   Raid: wave %d/%d in %s" % [raid_wave + 1, Raids.wave_count(raid_heat), Stats.count(raid_break, "turn")]
		elif raid_wave > 0:
			foes = "   Raid: wave %d/%d, %d left" % [raid_wave, Raids.wave_count(raid_heat), raiders]
		if raid_wave > 0 and raid_heat > 0:
			foes += ", heat %d" % raid_heat
		if enemies.size() > raiders:
			foes += "   Enemies %d" % (enemies.size() - raiders)  # on your land
	elif in_overworld():
		var boss = _boss()
		foes = "   Enemies %d" % enemies.size()
		if boss and boss.visible:  # the arena's Cow, while you can see it
			foes += "   %s %d/%d" % [boss.display_name, boss.hp, boss.max_hp]
	else:
		var boss = _boss()
		# A boss on its own shows its HP. Boss Madness can bring more, or other enemies along.
		foes = "   " + ("%s %d/%d" % [boss.display_name, boss.hp, boss.max_hp] if boss and enemies.size() == 1 else "Enemies %d" % enemies.size())
	_hud.text = "%s   HP %d/%d   ATK %d   Lv %d   XP %d/%d%s%s\nWeapon: %s   Skills: %s\n%sPassives: %s%s\n%s" % [
		where, player.hp, player.max_hp, player.attack, player.level, player.xp, player.xp_to_next, foes,
		("   POISONED (%d)" % player.poison_turns if player.poison_turns > 0 else "") + ("   STONE SKIN" if player.shield_turns > 0 else "")
			+ ("   Carrying %s" % _carried_text() if not carried.is_empty() or not carried_seeds.is_empty() else ""),
		player.weapon.get("name", "fists"),
		"  ".join(skill_txt) if skill_txt else "none",
		food_txt,
		", ".join(passive_txt) if passive_txt else "none",
		"\nWishes: %s%s" % [", ".join(wish_txt), " (+%d%% XP)" % roundi(wish_count() * Wishes.REWARD * 100) if wish_count() > 0 else ""] if wish_txt else "",
		"\n".join(log_lines),
	]
