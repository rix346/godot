extends SceneTree
# Headless check of every card and skill on a deep floor: applies all cards,
# fires each skill, and plays turns until death or a turn cap. Before that it
# checks the base (its layout, chopping trees for wood, building, saving and
# the portal), the rules for weapon offers, the stairs heal, coins, the shop
# and its reroll, Night Vision, Break Wall, the enemy cap, mix and elites,
# boss floors and each of the Cow's attacks, double melee damage, natural
# healing, the Cow's arrow resistance, big floors (their size, rooms,
# enemies, camera and minimap), the wishing well with each of its wishes,
# the light hook up to your base and back, changing keys, Options on the
# title screen (its keys and the base reset), the campfire (your stats in
# Stories, and burning cards for wood), buying the land around your base
# (its trees, rocks, ore, water and enemies), building (every kind and
# material on the build bar, and the materials enemies drop and you carry
# home), raids (the totem, the waves, raiders breaking walls, rewards) and
# the newer commons and rares (Scavenger to Bear Trap), farming, saving
# your run (carrying on from it on a floor, in your base and in a raid) and
# the overworld (its regions, heading out from your land, chests, travelling
# on, the Cow's arena, the portal home, saving and dying out there), and
# prints FAIL for anything that's broken.
const Base := preload("res://scripts/base.gd")
const Builds := preload("res://scripts/builds.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const OptionsUI := preload("res://scripts/options_ui.gd")
const Player := preload("res://scripts/player.gd")
const Stats := preload("res://scripts/stats.gd")
const CampfireUI := preload("res://scripts/campfire_ui.gd")
const Cards := preload("res://scripts/cards.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Cow := preload("res://scripts/cow.gd")
const ShopUI := preload("res://scripts/shop_ui.gd")
const Wishes := preload("res://scripts/wishes.gd")
const Raids := preload("res://scripts/raids.gd")
const Farm := preload("res://scripts/farm.gd")
const RunSave := preload("res://scripts/run_save.gd")
const SaveCode := preload("res://scripts/save_code.gd")
const Overworld := preload("res://scripts/overworld.gd")
const ARROW_KEYS := {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


## Sends one key press to the game (or to one of its screens), as if the
## player pressed it.
func press(main, key: int) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = key
	main._unhandled_input(ev)


## Sends one key press to a screen that grabs keys before the buttons do
## (Options while it waits for a new key).
func press_first(node, key: int) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = key
	node._input(ev)


## Removes every enemy on the floor, without the kills counting.
func clear_enemies(main) -> void:
	for e in main.enemies.duplicate():
		main.enemies.erase(e)
		e.free()


## The text of every label under `node`.
func texts(node: Node) -> Array:
	var found := []
	for child in node.get_children():
		if child is Label:
			found.append(child.text)
		found.append_array(texts(child))
	return found


func card(id: String) -> Dictionary:
	for c in Cards.POOL:
		if c.id == id:
			return c
	return {}


func _initialize():
	var main = load("res://scenes/main.tscn").instantiate()
	main.big_floor_chance = 0.0  # normal floors, unless a check asks for a big one
	main.well_chance = 0.0  # and no wishing wells
	main.hook_chance = 0.0  # or light hooks, except on boss floors
	main.farmer_chance = 0.0  # or the farmer, who'd stand in the way
	Keybinds.save_path = "user://feature_test_keys.json"  # not your real keys: these checks change them
	DirAccess.remove_absolute(Keybinds.save_path)
	Stats.save_path = "user://feature_test_stats.json"  # or your real stats
	DirAccess.remove_absolute(Stats.save_path)
	RunSave.save_path = "user://feature_test_run.json"  # or your real run, which the game would carry on from
	DirAccess.remove_absolute(RunSave.save_path)
	root.add_child(main)
	await process_frame
	check_base_rules(main)
	check_rules(main)
	check_depth_rules(main)
	check_combat_rules(main)
	await check_big_floor_rules(main)
	await check_well_rules(main)
	await check_hook_rules(main)
	check_keybind_rules(main)
	check_options_rules()
	check_save_code_rules()
	await check_title_rules()
	check_card_removal()
	check_campfire_rules(main)
	check_land_rules(main)
	check_building_rules(main)
	check_raid_rules(main)
	check_raid_heat(main)
	check_more_cards(main)
	check_farming(main)
	check_run_save(main)
	check_overworld_maps()
	check_overworld(main)

	main.depth = 3
	main._new_floor()
	main.state = main.State.PLAYER_TURN
	var pool := Cards.POOL.duplicate()
	pool.shuffle()
	for c in pool:
		if Cards.can_offer(main.player, c):
			Cards.apply(main.player, c)
	main.player.max_hp = 200
	main.player.hp = 200
	var keys = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2, KEY_3, KEY_SPACE]
	var used := {}
	for i in 400:
		if main.state == main.State.DEAD:
			break
		if main.state == main.State.LEVEL_UP:
			main._level_ui._pick(0)
			continue
		if main.state == main.State.SHOP:
			main._shop_ui._close()
			continue
		if main.state == main.State.WELL:
			main._well_ui._close()
			continue
		if main.state == main.State.CAMPFIRE:
			main._campfire_ui._close()
			continue
		if main.state == main.State.CRAFTING:
			main._crafting_ui._close()
			continue
		if main.state == main.State.FARMER:
			main._farmer_ui._close()
			continue
		var ev = InputEventKey.new()
		ev.pressed = true
		ev.keycode = keys.pick_random()
		main._unhandled_input(ev)
		for s in main.player.skills:
			if s.ready_in > 0:
				used[s.name] = true
	print("skills: ", main.player.skills.map(func(s): return s.name), " used: ", used.keys())
	print("depth ", main.depth, " turn ", main.turn, " hp ", main.player.hp, " coins ", main.player.coins)
	print("all rule checks passed" if failures == 0 else "%d rule checks FAILED" % failures)
	var base_path: String = main.base_save_path
	main.free()  # it saves the stats as it goes, so the files are removed after
	for path in [base_path, Keybinds.save_path, Stats.save_path, RunSave.save_path]:  # the base too, in case the random turns took a light hook home and chopped a tree
		DirAccess.remove_absolute(path)
	quit()


## The base, then through its portal to depth 1, where check_rules carries on.
func check_base_rules(main) -> void:
	var player = main.player
	# Build from the untouched layout, saving to a test file instead of the real base.
	main.base_save_path = "user://feature_test_base.json"
	DirAccess.remove_absolute(main.base_save_path)
	main._new_floor()

	# Every run starts in the base: the layout from base.gd, no enemies, no fog.
	check(main.depth == 0 and main.in_base(), "the game starts in the base")
	check(Base.LAYOUT.size() == main.H and Base.LAYOUT.all(func(r): return r.length() == main.W), "the base layout is 30 x 18")
	var first := {}  # layout character -> its first cell
	var count := {}
	for y in main.H:
		for x in main.W:
			var ch: String = Base.LAYOUT[y][x]
			count[ch] = count.get(ch, 0) + 1
			if not first.has(ch):
				first[ch] = Vector2i(x, y)
	check(count.get("@", 0) == 1 and count.get("O", 0) == 1, "the base has one start and one portal")
	var start: Vector2i = first["@"]
	var portal: Vector2i = first["O"]
	check(player.grid_pos == start, "you appear on the @ (%s)" % player.grid_pos)
	check(main.stairs == portal, "the portal is the way down")
	check(main.enemies.is_empty() and main.visible_cells.size() == main.W * main.H, "no enemies and no fog in the base")
	check(main.astar.get_id_path(start, portal).size() > 1, "you can walk from the start to the portal")
	check(main.wood == 0, "a new base starts with no wood")
	main._refresh_hud()
	check(main._hud.text.begins_with("Your base   Wood 0"), "the HUD says you're in your base and shows your wood")

	# No wood, no walls.
	var spot := Vector2i(-1, -1)
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if spot.x < 0 and Base.tile(start + d) == ".":
			spot = start + d
	check(not main._build_at(spot) and main.floor_cells.has(spot), "can't build a wall without wood")

	# Walking into a tree chops it down: open ground, wood, and a turn passes.
	var tree := Vector2i(-1, -1)
	var stand := Vector2i(-1, -1)
	for c in main.base_props:
		for d in main.DIRS:
			if tree.x < 0 and main.base_props[c] == "tree" and Base.tile(c + d) == ".":
				tree = c
				stand = c + d
	player.place(stand)
	var turn_before: int = main.turn
	press(main, ARROW_KEYS[tree - stand])
	check(not main.base_props.has(tree) and main.floor_cells.has(tree) and not main.astar.is_point_solid(tree), "walking into a tree chops it down")
	check(main.wood == Base.WOOD_PER_TREE, "a tree gives %d wood (got %d)" % [Base.WOOD_PER_TREE, main.wood])
	check(player.grid_pos == stand and main.turn == turn_before + 1, "chopping uses a turn and you stay put")
	check(main._hud.text.begins_with("Your base   Wood %d" % Base.WOOD_PER_TREE), "the HUD shows the new wood")

	# A click builds a wall on open ground for wood, or takes a wall down and
	# gives the wood back, and no turn passes.
	turn_before = main.turn
	player.place(start)
	var wall: Vector2i = first["#"]
	check(main._build_at(spot) and not main.floor_cells.has(spot) and main.astar.is_point_solid(spot), "a click builds a wall")
	check(main.wood == Base.WOOD_PER_TREE - Builds.cost("wall") and main.built[spot] == {kind = "wall", tier = "wood"}, "a wooden wall costs %d wood" % Builds.cost("wall"))
	check(main._build_at(wall) and main.floor_cells.has(wall) and not main.astar.is_point_solid(wall), "a click takes a wall down")
	check(main.wood == Base.WOOD_PER_TREE, "taking a wall down gives the wood back")
	check(main._build_at(tree) and not main.floor_cells.has(tree), "a wall can go where a tree was")
	check(main.turn == turn_before, "building doesn't use a turn")
	var standing_tree: Vector2i = main.base_props.keys().filter(func(c): return main.base_props[c] == "tree")[0]
	for c in [start, portal, standing_tree, first["~"], first["f"], Vector2i(-1, 3), Vector2i(main.W, 3)]:
		check(not main._build_at(c), "can't build on %s (%s)" % [c, Base.tile(c)])
	player.place(start + Vector2i(0, 1))
	check(not main._build_at(player.grid_pos), "can't build where you stand")
	player.place(start)

	# The changes are saved, and come back the next time you're in the base.
	check(FileAccess.file_exists(main.base_save_path), "the base was saved")
	var wood_before: int = main.wood
	main._new_floor()
	check(not main.floor_cells.has(spot) and main.floor_cells.has(wall), "the saved walls load back")
	check(not main.base_props.has(tree) and not main.floor_cells.has(tree), "the chopped tree and the wall in its place load back")
	check(main.wood == wood_before, "the wood loads back (%d, saved %d)" % [main.wood, wood_before])
	main._build_at(tree)
	main._build_at(spot)
	main._build_at(wall)
	var saved: Dictionary = Base.load_changes(main.base_save_path)
	check(saved.built.is_empty() and saved.removed.is_empty(), "undoing the walls saves no wall changes")
	check(saved.chopped == [tree] and saved.wood == Base.WOOD_PER_TREE, "the chopped tree and its wood stay saved")

	# A save from before trees could be chopped still loads, with no wood.
	var f := FileAccess.open(main.base_save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 1, placed = [[spot.x, spot.y]], removed = []}))
	f.close()
	main._new_floor()
	check(not main.floor_cells.has(spot) and main.built.get(spot) == {kind = "wall", tier = "wood"} and main.wood == 0 and main.base_props.has(tree), "an older base save still loads, its walls as wooden walls")
	DirAccess.remove_absolute(main.base_save_path)

	# Walking into the portal starts the run on depth 1, turn 1.
	player.place(portal + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.depth == 1 and not main.in_base(), "the portal leads to depth 1")
	check(main.turn == 1, "the dungeon starts on turn 1 (turn %d)" % main.turn)
	check(main.enemies.size() > 0 and main.base_props.is_empty(), "depth 1 is a normal floor")
	check(not main._build_at(player.grid_pos + Vector2i.RIGHT), "no building outside the base")


func check_rules(main) -> void:
	var player = main.player

	# Level-ups never offer 3 weapons once you hold one, but can with fists.
	# That's rare with so many other cards (about 1 roll in 330), so roll
	# until it happens.
	var all_weapons := 0
	for i in 100000:
		if Cards.roll_choices(player).all(func(c): return c.type == "weapon"):
			all_weapons += 1
			break
	check(all_weapons > 0, "with fists, 3 weapon cards should be possible")
	player.equip(card("sword"))
	for i in 3000:
		if Cards.roll_choices(player).all(func(c): return c.type == "weapon"):
			check(false, "offered 3 weapons while holding a sword")
			break

	# Going down the stairs heals 30% of max HP.
	player.hp = 5
	main._descend()
	check(main.depth == 2 and player.hp == 5 + ceili(player.max_hp * main.DESCEND_HEAL), "stairs heal (hp %d)" % player.hp)

	# Coins: tougher enemies drop more often, you pick them up by walking on them.
	var rat := Enemy.new()
	rat.setup(Enemy.KINDS[0], 1)
	var knight := Enemy.new()
	knight.setup(Enemy.KINDS[Enemy.KINDS.size() - 1], 5)
	check(rat.coin_chance() < knight.coin_chance(), "knights should drop coins more often than rats")
	var dir := Vector2i.ZERO
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if main.floor_cells.has(player.grid_pos + d) and main._enemy_at(player.grid_pos + d) == null:
			dir = d
	knight.grid_pos = player.grid_pos + dir
	for i in 50:
		main._drop_coin(knight)
	var dropped: int = main.coins.get(knight.grid_pos, 0)
	check(dropped > 30, "knight drops (%d of 50)" % dropped)
	main._player_step(dir)
	check(player.coins == dropped and main.coins.is_empty(), "picking up coins")

	# Coin Magnet pulls in coins on the floor and catches new drops.
	main.coins[Vector2i(1, 1)] = 3
	main._gain_card(card("coin_magnet"))
	check(player.coins == dropped + 3 and main.coins.is_empty(), "coin magnet pull")
	for i in 20:
		main._drop_coin(knight)
	check(main.coins.is_empty() and player.coins > dropped + 3, "coin magnet catches drops")

	# Night Vision shows the whole floor and every enemy.
	main._gain_card(card("night_vision"))
	check(main.floor_cells.keys().all(func(c): return main.visible_cells.has(c)), "night vision floor")
	check(main.enemies.all(func(e): return e.visible), "night vision enemies")

	# Clearing a floor brings the stairs and (forced here) a shop.
	main.floors_without_shop = 2
	for e in main.enemies.duplicate():
		e.take_damage(e.hp)
	check(main.stairs != main.NOWHERE, "stairs after clearing")
	check(main.shop != main.NOWHERE and main.astar.is_point_solid(main.shop), "shop spawned (%s)" % main.shop)
	for x in range(main.shop.x - 1, main.shop.x + 2):
		for y in range(main.shop.y - 1, main.shop.y + 2):
			check(main.floor_cells.has(Vector2i(x, y)), "shop needs floor all around")
	player.place(main.shop + Vector2i.LEFT)
	var turn_before: int = main.turn
	main._player_step(Vector2i.RIGHT)
	check(main.state == main.State.SHOP and main._shop_ui.visible, "walking into the shop opens it")
	check(main.turn == turn_before and player.grid_pos == main.shop + Vector2i.LEFT, "the shopkeeper isn't attacked")
	player.coins = 0
	main._shop_ui._pick(0)
	check(not main.shop_stock[0].sold, "can't buy without coins")
	player.coins = 100
	var price: int = main._shop_ui.price_of(main.shop_stock[0].card)
	main._shop_ui._pick(0)
	check(main.shop_stock[0].sold and player.coins == 100 - price, "buying a card")
	main._shop_ui._pick(0)
	check(player.coins == 100 - price, "a sold card can't be bought twice")
	main._shop_ui._try_reroll()
	check(player.coins == 100 - price - ShopUI.REROLL_PRICE, "reroll costs %d coins" % ShopUI.REROLL_PRICE)
	check(main.shop_stock.size() == 3 and main.shop_stock.all(func(it): return not it.sold), "reroll gives 3 new cards")
	check(is_same(main._shop_ui._stock, main.shop_stock), "the shop screen shows the rerolled cards")
	player.coins = ShopUI.REROLL_PRICE - 1
	var before_reroll: Array = main.shop_stock.duplicate()
	main._shop_ui._try_reroll()
	check(player.coins == ShopUI.REROLL_PRICE - 1 and main.shop_stock == before_reroll, "can't reroll without the coins")
	main._shop_ui._close()
	check(main.state == main.State.PLAYER_TURN, "leaving the shop")

	# Break Wall smashes any wall next to you, except the map's outer wall.
	var bw := card("break_wall")
	player.skills.clear()
	for c in Cards.POOL:
		if c.type == "skill":
			player.card_stacks.erase(c.id)
	main._gain_card(bw)
	check(not main._can_break(Vector2i(0, 5)), "outer wall is unbreakable")
	var inside_walls := []
	for x in range(1, main.map_w - 1):
		for y in range(1, main.map_h - 1):
			if not main.floor_cells.has(Vector2i(x, y)):
				inside_walls.append(Vector2i(x, y))
	check(inside_walls.all(func(c): return main._can_break(c)), "every wall inside the map can break, room corners too")
	var target := Vector2i(-1, -1)
	for c in main.floor_cells.keys():
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if target.x < 0 and not main.floor_cells.has(c + d) and main._can_break(c + d) and c != main.shop:
				player.place(c)
				dir = d
				target = c + d
	check(target.x >= 0, "found a breakable wall")
	main._use_skill(0)
	check(main.breaking and main.turn == turn_before, "break wall waits for a direction")
	main._aim_break_wall(KEY_ESCAPE)
	check(not main.breaking and not main.floor_cells.has(target), "break wall cancel")
	main._use_skill(0)
	check(main._aim_break_wall(ARROW_KEYS[dir]), "break wall used a turn")
	check(main.floor_cells.has(target) and not main.astar.is_point_solid(target), "wall became floor")
	check(player.skills[0].ready_in > 0, "break wall cooldown")
	rat.free()
	knight.free()

	# Dying loses your coins.
	player.revives = 0
	player.coins = 9
	player.take_damage(player.hp)
	check(main.state == main.State.DEAD and player.coins == 0, "coins lost on death")


func check_depth_rules(main) -> void:
	var player = main.player
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp

	# Tough Hide and Sharpened Blade can be picked forever.
	for id in ["tough_hide", "sharpened_blade"]:
		for i in 12:
			Cards.apply(player, card(id))
		check(Cards.can_offer(player, card(id)), "%s should have no limit" % id)

	# 3 + 2 enemies per depth, capped at 20 (reached on depth 9).
	main.depth = 8
	main._new_floor()
	check(main.enemies.size() == 19, "depth 8 has 19 enemies (%d)" % main.enemies.size())
	check(main.enemies.all(func(e): return not e.elite), "no elites before depth 9")
	main.depth = 29
	main._new_floor()
	check(main.enemies.size() == main.MAX_ENEMIES, "depth 29 is capped at %d enemies (%d)" % [main.MAX_ENEMIES, main.enemies.size()])
	check(main.enemies.any(func(e): return e.elite), "depth 29 has elites")

	# The mix: even on depth 1, mostly tough enemies deep down.
	for d in [1, 30]:
		var counts := {}
		for i in 3000:
			var kind: String = Enemy.random_kind(d).name
			counts[kind] = counts.get(kind, 0) + 1
		if d == 1:
			check(counts.values().all(func(n): return n > 800), "depth 1 mix should be even (%s)" % counts)
		else:
			check(counts.get("Knight", 0) > 10 * counts.get("Rat", 0) + 10, "knights should be far more common than rats on depth 30 (%s)" % counts)

	# Elites: a growing share from depth 9, double HP, more attack, double XP, always a coin.
	check(Enemy.elite_chance(8) == 0.0 and Enemy.elite_chance(9) > 0.0 and Enemy.elite_chance(100) == Enemy.ELITE_MAX, "elite chance")
	var plain := Enemy.new()
	plain.setup(Enemy.KINDS[0], 12)
	var elite := Enemy.new()
	elite.setup(Enemy.KINDS[0], 12)
	elite.make_elite()
	check(elite.max_hp == plain.max_hp * 2 and elite.hp == elite.max_hp, "elite HP")
	check(elite.attack > plain.attack and elite.xp_value == plain.xp_value * 2, "elite attack and XP")
	check(range(50).all(func(i): return elite.coin_drop() == 1), "elites always drop a coin")
	plain.free()
	elite.free()

	# Every 5th depth is a cave with only the Cow, drawn with the depth 1 tiles.
	main.depth = 4
	main._descend()
	check(main.depth == 5 and main.is_boss_floor(), "depth 5 is a boss floor")
	check(main.enemies.size() == 1 and main.enemies[0] is Cow, "the boss floor has only the Cow")
	check(main.rooms.is_empty() and player.grid_pos == Vector2i(main.W / 2, main.H / 2), "the boss floor is a cave")
	check(main._floor_tex == main._depth_art("floor", 1) and main._wall_tex == main._depth_art("wall", 1), "the boss floor uses the depth 1 tiles")
	check(main._dist(main.enemies[0].grid_pos, player.grid_pos) >= main.BOSS_SPAWN_DIST, "the Cow starts away from you")
	main._carve_map()
	check(not main.rooms.is_empty(), "normal floors still have rooms")

	# The Cow's attacks, in an open arena so walls don't get in the way.
	var cow = main.enemies[0]
	main.floor_cells.clear()
	for x in range(1, main.W - 1):
		for y in range(1, main.H - 1):
			main.floor_cells[Vector2i(x, y)] = true
	main._build_astar()
	player.max_hp = 500
	player.hp = 500
	player.armor = 0
	player.thorns = 0
	player.shield_turns = 0

	# Line blast: you're hit if you stay in the red line, not if you step out.
	cow.place(Vector2i(5, 8))
	player.place(Vector2i(10, 8))
	cow.plan_line(main)
	check(cow.danger.has(player.grid_pos) and cow.plan_turns == 1, "the line blast marks your row or column")
	var row: bool = cow.danger.has(Vector2i(11, 8))
	check(row or cow.danger.has(Vector2i(10, 9)), "the line runs out to the walls")
	var hp: int = player.hp
	player.place(Vector2i(10, 9) if row else Vector2i(11, 8))
	cow.boss_turn(main)
	check(player.hp == hp and cow.plan == Cow.Plan.NONE and cow.danger.is_empty(), "stepping out of the line dodges it")
	cow.plan_line(main)
	cow.boss_turn(main)
	check(player.hp == hp - ceili(cow.attack * Cow.LINE_MULT), "standing in the line gets you blasted (%d -> %d)" % [hp, player.hp])

	# Charge: it aims one step ahead of the way you're walking.
	hp = player.hp
	cow.place(Vector2i(4, 8))
	player.place(Vector2i(9, 8))
	main.last_step = Vector2i.RIGHT
	cow.plan_dash(main)
	check(cow.plan == Cow.Plan.DASH and cow.danger.back() == Vector2i(10, 8), "the charge aims where you're heading (%s)" % [cow.danger])
	player.place(Vector2i(10, 8))  # you kept walking right
	cow.boss_turn(main)
	check(cow.grid_pos == Vector2i(9, 8) and player.hp == hp - ceili(cow.attack * Cow.DASH_MULT), "walking into the charge gets you rammed")
	hp = player.hp
	cow.place(Vector2i(4, 8))
	player.place(Vector2i(9, 8))
	main.last_step = Vector2i.ZERO
	cow.plan_dash(main)
	player.place(Vector2i(9, 9))  # you stepped aside
	cow.boss_turn(main)
	check(cow.grid_pos == Vector2i(9, 8) and player.hp == hp, "stepping aside dodges the charge")
	var line := Cow.walk_line(Vector2i(0, 0), Vector2i(3, 2))
	var steps_ok: bool = line.size() == 5 and line.back() == Vector2i(3, 2)
	var prev := Vector2i.ZERO
	for c in line:
		steps_ok = steps_ok and main._dist(prev, c) == 1
		prev = c
	check(steps_ok, "a charge moves one tile up, down, left or right at a time (%s)" % [line])

	# Stomp: 3 turns of warning, then the 5x5 around the Cow explodes.
	hp = player.hp
	cow.place(Vector2i(10, 8))
	player.place(Vector2i(11, 8))
	cow.plan_stomp(main)
	check(cow.danger.size() == 25 and cow.danger.has(player.grid_pos), "the stomp marks the 5x5 area")
	cow.boss_turn(main)
	cow.boss_turn(main)
	check(player.hp == hp and cow.plan == Cow.Plan.STOMP and cow.plan_turns == 1 and cow.grid_pos == Vector2i(10, 8), "the stomp waits 3 turns and the Cow stays still")
	cow.boss_turn(main)
	check(player.hp == hp - ceili(cow.attack * Cow.STOMP_MULT) and cow.plan == Cow.Plan.NONE, "staying close to the stomp hurts")
	hp = player.hp
	cow.plan_stomp(main)
	player.place(Vector2i(13, 8))
	for i in 3:
		cow.boss_turn(main)
	check(player.hp == hp, "getting 3 tiles away dodges the stomp")

	# Between big attacks it hits you up close, and only walks every other turn.
	cow.special_in = 99
	hp = player.hp
	player.place(Vector2i(11, 8))
	cow.boss_turn(main)
	check(player.hp == hp - cow.attack, "the Cow hits you up close")
	player.place(Vector2i(16, 8))
	var moves := 0
	for i in 4:
		var before: Vector2i = cow.grid_pos
		cow.boss_turn(main)
		if cow.grid_pos != before:
			moves += 1
	check(moves == 2, "the Cow walks every other turn (%d of 4)" % moves)

	# Big attacks come back after a few turns, but only when it can see you.
	cow.special_in = 1
	cow.place(Vector2i(10, 8))
	player.place(Vector2i(14, 8))
	main.floor_cells.erase(Vector2i(12, 8))
	cow.boss_turn(main)
	check(cow.plan == Cow.Plan.NONE, "no big attack through a wall")
	main.floor_cells[Vector2i(12, 8)] = true
	cow.special_in = 1
	cow.place(Vector2i(10, 8))
	cow.boss_turn(main)
	check(cow.plan != Cow.Plan.NONE and not cow.danger.is_empty(), "a big attack when it sees you")
	cow.plan = Cow.Plan.NONE
	cow.danger.clear()

	# Killing it drops a pile of coins and brings the stairs.
	player.coin_magnet = false
	main.coins.clear()
	cow.take_damage(cow.hp)
	check(main.enemies.is_empty() and main.stairs != main.NOWHERE, "killing the Cow brings the stairs")
	check(main.coins.get(cow.grid_pos, 0) == Cow.COINS, "the Cow drops %d coins" % Cow.COINS)
	main.state = main.State.PLAYER_TURN


func check_combat_rules(main) -> void:
	var player = main.player
	main.state = main.State.PLAYER_TURN
	main.depth = 3
	main._new_floor()
	for e in main.enemies.duplicate():
		main.enemies.erase(e)
		e.free()
	main.floor_cells.clear()
	for x in range(1, main.W - 1):
		for y in range(1, main.H - 1):
			main.floor_cells[Vector2i(x, y)] = true
	main._build_astar()
	player.place(Vector2i(10, 8))
	player.max_hp = 100
	player.hp = 100
	player.berserk = 0.0
	var dummy := Enemy.new()
	dummy.setup(Enemy.KINDS[2], 3)
	dummy.max_hp = 9999
	dummy.hp = 9999
	main._add_enemy(dummy, Vector2i(11, 8))

	# Melee weapons and fists hit for double your attack.
	for w in [{}, card("sword"), card("dagger")]:
		player.equip(w)
		player.crit_chance = 0.0
		var before: int = dummy.hp
		main._player_attack(dummy, Vector2i.RIGHT)
		var per_hit := ceili(player.attack * w.get("hit_mult", 1.0) * main.MELEE_MULT)
		check(before - dummy.hp == per_hit * w.get("hits", 1), "%s hits for double damage (%d)" % [w.get("name", "fists"), before - dummy.hp])

	# Bows are unchanged: shots and walking into an enemy both stay 1x.
	player.equip(card("bow"))
	player.crit_chance = 0.0
	var hp: int = dummy.hp
	main._player_attack(dummy, Vector2i.RIGHT)
	check(hp - dummy.hp == player.attack, "a bow's melee hit stays 1x")
	hp = dummy.hp
	main._shoot()
	check(hp - dummy.hp == ceili(player.attack * card("bow").shot_mult), "bow shots are unchanged")

	# Arrows only do 20% damage to the Cow.
	main.enemies.erase(dummy)
	dummy.free()
	var bully: int = player.stacks("bully")
	player.card_stacks.erase("bully")  # a Bully from the shop above would add to these shots
	var cow := Cow.new()
	cow.setup_boss(5)
	main._add_enemy(cow, Vector2i(12, 8))
	player.attack = 40
	hp = cow.hp
	main._shoot()
	check(hp - cow.hp == roundi(ceili(40 * card("bow").shot_mult) * Cow.ARROW_DAMAGE), "arrows do 20%% damage to the Cow (%d)" % (hp - cow.hp))
	player.attack = 1
	hp = cow.hp
	main._shoot()
	check(hp - cow.hp == 1, "an arrow always does at least 1 damage")
	main.enemies.erase(cow)
	cow.free()
	if bully > 0:
		player.card_stacks.bully = bully

	# Everyone heals 1 HP every 10 turns, and Second Wind still adds more.
	player.regen_every = 0
	player.hp = 50
	for i in 20:
		player.end_turn()
	check(player.hp == 52, "natural healing: 1 HP every 10 turns (%d)" % player.hp)
	Cards.apply(player, card("second_wind"))
	player.hp = 50
	for i in 30:
		player.end_turn()
	check(player.hp == 50 + 3 + 30 / player.regen_every, "Second Wind stacks with natural healing (%d)" % player.hp)
	player.equip({})
	main.state = main.State.PLAYER_TURN


## From depth 2 some floors are big: 4 screens, with more rooms and twice the
## enemies, a camera that follows you and a minimap.
func check_big_floor_rules(main) -> void:
	var player = main.player
	main.state = main.State.PLAYER_TURN
	player.night_vision = false  # from check_rules; it would light up the whole floor
	main.big_floor_chance = 1.0
	for d in [0, 1, 5]:
		main.depth = d
		main._new_floor()
		check(not main.is_big_floor() and main.map_w == main.W and main.map_h == main.H, "depth %d is never a big floor" % d)
		check(not main._minimap.visible, "no minimap on depth %d" % d)
		player.place(Vector2i(main.W - 2, main.H - 2))
		main._aim_camera(true)
		var shift: Vector2 = main.get_global_transform_with_canvas().origin
		if d == 0:  # in your base it moves up a little, so the build bar doesn't hide the bottom row
			var bottom_row: float = shift.y + main.H * main.TILE
			check(shift.x == 0 and shift.y >= -main.BuildBar.HEIGHT and bottom_row <= main._map_bottom(), "the camera only moves up a little in your base, to show the bottom row above the build bar (%s)" % shift)
		else:
			check(shift == Vector2.ZERO, "the camera doesn't move on depth %d" % d)

	main.depth = 2
	main._new_floor()
	check(main.is_big_floor() and Vector2i(main.map_w, main.map_h) == main.BIG_FLOOR_SIZE, "a floor from depth 2 can be big")
	check(main.enemies.size() == mini(3 + 2 * 2, main.MAX_ENEMIES) * main.BIG_FLOOR_ENEMIES, "a big floor has twice the enemies (%d)" % main.enemies.size())
	check(main.rooms.size() > main.MAX_ROOMS, "a big floor has more rooms (%d)" % main.rooms.size())
	check(main.astar.region == Rect2i(0, 0, main.map_w, main.map_h), "pathfinding covers the whole big floor")
	check(main.floor_cells.keys().all(func(c): return c.x > 0 and c.y > 0 and c.x < main.map_w - 1 and c.y < main.map_h - 1), "a big floor has walls all around")
	var reached := {player.grid_pos: true}
	var todo := [player.grid_pos]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dir in main.DIRS:
			if main.floor_cells.has(c + dir) and not reached.has(c + dir):
				reached[c + dir] = true
				todo.append(c + dir)
	check(reached.size() == main.floor_cells.size(), "every tile of a big floor can be reached (%d of %d)" % [reached.size(), main.floor_cells.size()])
	check(main._minimap.visible, "a big floor has a minimap")
	main._refresh_hud()
	check(main._hud.text.begins_with("Depth 2 (big floor)"), "the HUD says it's a big floor")

	# The camera keeps you in the middle of the map above the bar, and stops
	# at the edges, where the corner tiles fill the corner of the screen.
	var middle := Vector2(main.W * main.TILE, main.H * main.TILE) / 2  # (480, 288)
	var half_tile := Vector2(main.TILE, main.TILE) / 2
	for spot in [[Vector2i(main.map_w / 2, main.map_h / 2), middle],
			[Vector2i(1, 1), Vector2(main.TILE, main.TILE) + half_tile],
			[Vector2i(main.map_w - 2, main.map_h - 2), Vector2(main.W - 2, main.H - 2) * main.TILE + half_tile]]:
		player.place(spot[0])
		main._aim_camera(true)
		var on_screen: Vector2 = main.get_global_transform_with_canvas() * (Vector2(player.grid_pos * main.TILE) + half_tile)
		check(on_screen.is_equal_approx(spot[1]), "standing on %s you're drawn at %s on screen (at %s)" % [spot[0], spot[1], on_screen])

	# Coins flying to the coin counter start where their tile is on screen.
	player.place(Vector2i(main.map_w / 2, main.map_h / 2))
	main._aim_camera(true)
	if main._coin_tex:
		main._fly_coin(player.grid_pos)
		var coin = main._hud_layer.get_child(main._hud_layer.get_child_count() - 1)
		check(coin.position.is_equal_approx(middle), "a flying coin starts on screen (%s)" % coin.position)

	# Once the floor is clear, the stairs and the shopkeeper are marked on the
	# map even where you haven't been. Normal floors don't do that.
	for e in main.enemies.duplicate():
		main.enemies.erase(e)
		e.free()
	main.seen_cells.clear()
	main.floors_without_shop = 2  # the next cleared floor always gets a shop
	main._floor_cleared()
	check(main.seen_cells.has(main.stairs), "the stairs are marked on a big floor")
	check(main.shop != main.NOWHERE and main.seen_cells.has(main.shop), "the shopkeeper is marked on a big floor")
	await process_frame  # draw the big floor and its minimap once
	main.big_floor_chance = 0.0
	main.depth = 3
	main._new_floor()
	for e in main.enemies.duplicate():
		main.enemies.erase(e)
		e.free()
	main.seen_cells.clear()
	main.floors_without_shop = 2
	main._floor_cleared()
	check(not main.seen_cells.has(main.stairs) and not main.seen_cells.has(main.shop), "a normal floor doesn't mark the stairs or the shopkeeper")
	main.big_floor_chance = 1.0

	# Deep big floors get twice the enemy cap.
	main.depth = 12
	main._new_floor()
	check(main.enemies.size() == main.MAX_ENEMIES * main.BIG_FLOOR_ENEMIES, "a deep big floor has %d enemies (%d)" % [main.MAX_ENEMIES * main.BIG_FLOOR_ENEMIES, main.enemies.size()])
	main.big_floor_chance = 0.0


## From depth 2 a cleared floor can get a wishing well. Each well grants one
## wish, and wishes stack for the rest of the run: Challenge (tougher enemies),
## Boss Madness (bosses on normal floors, bigger boss caves with more bosses,
## tougher bosses) and Loud Steps (enemies notice you from further away).
## Every wish also adds 25% XP to kills.
func check_well_rules(main) -> void:
	var player = main.player
	main.state = main.State.PLAYER_TURN
	main.big_floor_chance = 0.0
	main.wishes.clear()
	player.night_vision = false
	player.max_hp = 500
	player.hp = 500

	# Never on depth 1, even at a 100% chance.
	main.well_chance = 1.0
	main.depth = 1
	main._new_floor()
	clear_enemies(main)
	main._floor_cleared()
	check(main.well == main.NOWHERE, "no wishing well on depth 1")

	# From depth 2 it stands in an open spot, apart from the stairs and the shopkeeper.
	main.depth = 3
	main._new_floor()
	check(main.well == main.NOWHERE, "a floor has no well until it's cleared")
	clear_enemies(main)
	main.floors_without_shop = 2  # a shopkeeper too
	main._floor_cleared()
	var well: Vector2i = main.well
	check(well != main.NOWHERE and main.astar.is_point_solid(well), "a cleared floor can get a wishing well (%s)" % well)
	check(main.shop != main.NOWHERE and well != main.stairs and main._cheb(well, main.shop) > 1, "the well isn't on the stairs or next to the shopkeeper")
	for x in range(well.x - 1, well.x + 2):
		for y in range(well.y - 1, well.y + 2):
			check(main.floor_cells.has(Vector2i(x, y)), "the well has floor all around")
	await process_frame  # draw the well once

	# Walking into it shows the wishes, without using a turn. Esc walks away,
	# and the well waits for you.
	player.place(well + Vector2i.LEFT)
	var turn_before: int = main.turn
	press(main, KEY_RIGHT)
	check(main.state == main.State.WELL and main._well_ui.visible, "walking into the well opens it")
	check(main.turn == turn_before and player.grid_pos == well + Vector2i.LEFT, "the well doesn't use a turn")
	check(main._well_ui._row.get_child_count() == Wishes.POOL.size(), "the well shows every wish")
	press(main._well_ui, KEY_ESCAPE)
	check(main.state == main.State.PLAYER_TURN and not main._well_ui.visible and not main.well_used, "Esc walks away from the well")
	press(main, KEY_RIGHT)
	check(main.state == main.State.WELL, "you can come back to the well")
	press(main._well_ui, KEY_1)
	check(main._wish("challenge") == 1 and main.wish_count() == 1 and main.well_used, "key 1 makes the first wish")
	check(main.state == main.State.PLAYER_TURN and not main._well_ui.visible, "making a wish closes the well")
	press(main, KEY_RIGHT)
	check(main.state == main.State.PLAYER_TURN and main.log_lines.back().begins_with("The well is dry"), "a well grants one wish")
	check(main.turn == turn_before, "walking into a dry well doesn't use a turn")
	await process_frame  # draw the dry well once
	main._refresh_hud()
	check(main._hud.text.contains("\nWishes: Challenge x1 (+25% XP)\n"), "the bar lists your wishes")
	main._well_ui.open(player, main.wishes)
	var shown := texts(main._well_ui)
	check(shown.any(func(t): return t.ends_with("(made x1)")), "the next well shows the wishes you've made")
	check(shown.any(func(t): return t.contains("So far your wishes give +25% XP.")), "the well says how much XP your wishes add")
	main._well_ui._close()
	main._well_ui.open(player, {challenge = 1, bad_omen = 2})
	shown = texts(main._well_ui)
	check(shown.any(func(t): return t.contains("So far your wishes give +25% XP.")), "Bad Omens add no XP at the well")
	main._well_ui._close()
	main._well_ui.open(player, {bad_omen = 1})
	shown = texts(main._well_ui)
	check(not shown.any(func(t): return t.contains("So far")), "Bad Omens alone give no XP to show")
	main._well_ui._close()

	# Challenge: +25% HP and attack per wish for every enemy on later floors.
	main.wishes = {"challenge": 2}
	main.well_chance = 0.0
	main._new_floor()
	var tough: bool = not main.enemies.is_empty()
	for e in main.enemies:
		var kind: Dictionary = Enemy.KINDS.filter(func(k): return k.name == e.display_name)[0]
		tough = tough and e.max_hp == ceili((kind.hp + 4) * 1.5) and e.hp == e.max_hp and e.attack == ceili((kind.atk + 1) * 1.5)
	check(tough, "2 Challenge wishes give every enemy +50% HP and attack")
	main.wishes.clear()
	main._new_floor()
	check(main.enemies.all(func(e): return e.max_hp == Enemy.KINDS.filter(func(k): return k.name == e.display_name)[0].hp + 4), "no wishes, no tougher enemies")

	# Boss Madness: the boss cave is big, with 1 more boss per wish, and
	# bosses get +25% HP and attack per wish.
	main.wishes = {"boss_madness": 2}
	main.depth = 4
	main._descend()
	var cows: Array = main.enemies.filter(func(e): return e is Cow)
	check(main.depth == 5 and main.is_big_floor() and main._minimap.visible, "with Boss Madness the boss cave is big")
	check(main.rooms.is_empty() and player.grid_pos == Vector2i(main.map_w / 2, main.map_h / 2), "the big boss floor is still a cave, and you start in its middle")
	check(cows.size() == 3 and main.enemies.size() == 3, "2 Boss Madness wishes bring 3 bosses (%d)" % cows.size())
	var spots := {}
	for e in cows:
		spots[e.grid_pos] = true
	check(spots.size() == cows.size() and cows.all(func(e): return main._dist(e.grid_pos, player.grid_pos) >= main.BOSS_SPAWN_DIST), "each boss starts on its own tile, away from you")
	check(cows.all(func(e): return e.max_hp == ceili(60 * 1.5) and e.hp == e.max_hp and e.attack == ceili(4 * 1.5)), "2 Boss Madness wishes give bosses +50% HP and attack")
	check(main.log_lines.back().begins_with("Boss floor! 3 bosses"), "the log says how many bosses there are (%s)" % main.log_lines.back())
	main._refresh_hud()
	check(main._hud.text.contains("Enemies 3"), "the bar counts the bosses")
	main.wishes = {"challenge": 1, "boss_madness": 1}
	var cow := Cow.new()
	cow.setup_boss(5)
	main._empower(cow)
	check(cow.max_hp == ceili(60 * 1.5) and cow.attack == ceili(4 * 1.5), "Challenge and Boss Madness add up for bosses")
	cow.free()

	# On normal floors, each Boss Madness wish adds a 25% chance of a boss.
	main.wishes = {"boss_madness": 4}
	main.depth = 2
	main._descend()
	cows = main.enemies.filter(func(e): return e is Cow)
	check(not main.is_boss_floor() and not main.is_big_floor() and not main.rooms.is_empty(), "Boss Madness doesn't change normal floors")
	check(cows.size() == 1 and main.enemies.size() == 1 + 3 + 2 * 3, "4 Boss Madness wishes bring a boss to every normal floor (%d)" % cows.size())
	check(main._dist(cows[0].grid_pos, player.grid_pos) >= main.BOSS_SPAWN_DIST and main.enemies.filter(func(e): return e.grid_pos == cows[0].grid_pos).size() == 1, "the boss starts away from you, on its own tile")
	check(main.log_lines.back() == "Boss Madness: a Cow is on this floor too!", "the log warns you (%s)" % main.log_lines.back())
	main._refresh_hud()
	check(main._hud.text.contains("Enemies 10"), "the bar counts the boss with the other enemies")
	main.wishes = {"boss_madness": 8}
	main._new_floor()
	check(main.enemies.filter(func(e): return e is Cow).size() == 2, "8 Boss Madness wishes bring 2 bosses")
	main.wishes = {"boss_madness": 1}
	var with_boss := 0
	for i in 400:
		var n: int = main._madness_bosses()
		check(n <= 1, "1 Boss Madness wish brings at most 1 boss")
		with_boss += n
	check(with_boss > 60 and with_boss < 140, "1 Boss Madness wish brings a boss to about 1 floor in 4 (%d of 400)" % with_boss)
	main.wishes.clear()
	check(range(50).all(func(i): return main._madness_bosses() == 0), "no bosses on normal floors without Boss Madness")

	# Bosses never start on the same tile, or on yours, even when the far end
	# of a 12-tile corridor fills up (11 free tiles, so the 12th boss has no room).
	clear_enemies(main)
	main.floor_cells.clear()
	for x in range(1, 13):
		main.floor_cells[Vector2i(x, 1)] = true
	main._build_astar()
	player.place(Vector2i(1, 1))
	for i in 12:
		main._spawn_boss()
	spots.clear()
	for e in main.enemies:
		spots[e.grid_pos] = true
	check(main.enemies.size() == 11 and spots.size() == 11 and not spots.has(player.grid_pos), "bosses never share a tile, or start on yours")
	clear_enemies(main)

	# The well never stands right next to the shopkeeper: in a 5x5 room with
	# the shopkeeper in the middle there's no room for it.
	main.floor_cells.clear()
	for x in range(1, 6):
		for y in range(1, 6):
			main.floor_cells[Vector2i(x, y)] = true
	main._build_astar()
	main.stairs = Vector2i(5, 5)
	main.shop = Vector2i(3, 3)
	main.well = main.NOWHERE
	main.well_chance = 1.0
	main._maybe_spawn_well()
	check(main.well == main.NOWHERE, "the well never stands next to the shopkeeper (%s)" % main.well)
	main.well_chance = 0.0

	# Loud Steps: one wish doubles how far away enemies notice you, and every
	# wish after that adds 7 more tiles. Bosses hear you too.
	main.depth = 3
	main._new_floor()
	clear_enemies(main)
	main.floor_cells.clear()
	for x in range(1, main.W - 1):
		for y in range(1, main.H - 1):
			main.floor_cells[Vector2i(x, y)] = true
	main._build_astar()
	check(main.aggro_range() == Enemy.AGGRO_RANGE, "enemies notice you from %d tiles" % Enemy.AGGRO_RANGE)
	player.place(Vector2i(4, 8))
	var goblin := Enemy.new()
	goblin.setup(Enemy.KINDS[2], 3)
	main._add_enemy(goblin, Vector2i(14, 8))
	cow = Cow.new()
	cow.setup_boss(5)
	cow.special_in = 99  # no big attacks
	main._add_enemy(cow, Vector2i(14, 12))
	for i in 2:
		main._enemy_act(goblin)
		main._enemy_act(cow)
	check(goblin.grid_pos == Vector2i(14, 8) and cow.grid_pos == Vector2i(14, 12), "10 and 14 tiles away, enemies don't notice you")
	main.wishes = {"loud_steps": 1}
	check(main.aggro_range() == 2 * Enemy.AGGRO_RANGE, "a Loud Steps wish doubles it")
	for i in 2:
		main._enemy_act(goblin)
		main._enemy_act(cow)
	check(goblin.grid_pos == Vector2i(12, 8), "with Loud Steps an enemy 10 tiles away comes after you (%s)" % goblin.grid_pos)
	check(main._dist(cow.grid_pos, Vector2i(14, 12)) == 1, "with Loud Steps the Cow 14 tiles away comes after you (%s)" % cow.grid_pos)
	main.wishes = {"loud_steps": 2}
	check(main.aggro_range() == 3 * Enemy.AGGRO_RANGE, "a second Loud Steps wish adds 7 more tiles")

	# Every wish adds 25% XP: with 2, a Goblin's 2 XP becomes 3.
	var xp_mult: float = player.xp_mult
	player.xp_mult = 1.0
	player.xp = 0
	player.xp_to_next = 1000
	main.wishes = {"challenge": 1, "loud_steps": 1}
	goblin.take_damage(goblin.hp)
	check(player.xp == 3, "2 wishes turn a Goblin's 2 XP into 3 (%d)" % player.xp)
	main.wishes.clear()
	cow.take_damage(cow.hp)
	check(player.xp == 3 + 10 * 5, "with no wishes the Cow gives its normal XP (%d)" % (player.xp - 3))
	player.xp_mult = xp_mult
	main.coins.clear()
	main.stairs = main.NOWHERE

	# On a big floor the well is marked on the map and minimap once the floor is clear.
	main.big_floor_chance = 1.0
	main.well_chance = 1.0
	main._new_floor()
	clear_enemies(main)
	main.seen_cells.clear()
	main._floor_cleared()
	check(main.well != main.NOWHERE and main.seen_cells.has(main.well), "the well is marked on a big floor")
	await process_frame  # draw the minimap with the well on it
	main.big_floor_chance = 0.0
	main.well_chance = 0.0
	main.wishes.clear()
	main.state = main.State.PLAYER_TURN


## A light hook takes you up to your base in the middle of a run, and the
## portal takes you back down to the next depth, with everything you had.
func check_hook_rules(main) -> void:
	var player = main.player
	main.state = main.State.PLAYER_TURN
	player.pending_levels = 0  # left over from earlier checks: a level-up screen would stop the steps below
	main.big_floor_chance = 0.0
	main.well_chance = 0.0
	player.night_vision = false

	# Never on depth 1, even at a 100% chance.
	main.hook_chance = 1.0
	main.depth = 1
	main._new_floor()
	clear_enemies(main)
	main._floor_cleared()
	check(main.hook == main.NOWHERE, "no light hook on depth 1")

	# From depth 2 it hangs in an open spot, not right next to the stairs, the
	# shopkeeper or the well, and you can step on it.
	main.depth = 3
	main._new_floor()
	check(main.hook == main.NOWHERE, "a floor has no light hook until it's cleared")
	clear_enemies(main)
	main.floors_without_shop = 2  # a shopkeeper and a well too
	main.well_chance = 1.0
	main._floor_cleared()
	var hook: Vector2i = main.hook
	check(hook != main.NOWHERE and not main.astar.is_point_solid(hook), "a cleared floor can get a light hook (%s)" % hook)
	check(main.shop != main.NOWHERE and main.well != main.NOWHERE, "the shopkeeper and the well are there too")
	check(main._cheb(hook, main.stairs) > 1 and main._cheb(hook, main.shop) > 1 and main._cheb(hook, main.well) > 1, "the hook isn't right next to the stairs, the shopkeeper or the well")
	for x in range(hook.x - 1, hook.x + 2):
		for y in range(hook.y - 1, hook.y + 2):
			check(main.floor_cells.has(Vector2i(x, y)), "the hook has floor all around")
	await process_frame  # draw the hook once

	# In a 5x5 room with the stairs, the shopkeeper or the well in the middle,
	# there's no room for a hook.
	var keep: Array = [main.floor_cells, main.stairs, main.shop, main.well]
	var room := {}
	for x in range(1, 6):
		for y in range(1, 6):
			room[Vector2i(x, y)] = true
	main.floor_cells = room
	player.place(Vector2i(1, 1))
	for middle in ["stairs", "shop", "well"]:
		for what in ["stairs", "shop", "well"]:
			main.set(what, Vector2i(3, 3) if what == middle else main.NOWHERE)
		main.hook = main.NOWHERE
		main._maybe_spawn_hook()
		check(main.hook == main.NOWHERE, "no hook right next to the %s (%s)" % [middle, main.hook])
	main.floor_cells = keep[0]
	main.stairs = keep[1]
	main.shop = keep[2]
	main.well = keep[3]

	# At a 0% chance there's none, but a cleared boss floor always gets one.
	main.hook_chance = 0.0
	main.well_chance = 0.0
	main._new_floor()
	clear_enemies(main)
	main._floor_cleared()
	check(main.hook == main.NOWHERE, "with a 0% chance no hook appears")
	main.depth = 5
	main._new_floor()
	clear_enemies(main)
	main._floor_cleared()
	check(main.is_boss_floor() and main.hook != main.NOWHERE, "a cleared boss floor always gets a light hook")

	# Stepping on it takes you up to your base, with everything you had.
	main.wishes = {"challenge": 1}
	Cards.apply(player, card("tough_hide"))
	player.equip(card("sword"))
	player.coins = 17
	player.poison_turns = 2
	var max_hp: int = player.max_hp
	player.hp = max_hp / 2
	var level: int = player.level
	var stacks: Dictionary = player.card_stacks.duplicate()
	var skills: Array = player.skills.map(func(s): return s.id)
	var turn_before: int = main.turn
	main.carried = {"stone": 2, "obsidian": 1}  # picked up on the way
	hook = main.hook
	player.place(hook + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	var start := Vector2i(-1, -1)
	for y in Base.LAYOUT.size():
		var x: int = Base.LAYOUT[y].find("@")
		if x >= 0:
			start = Vector2i(x, y)
	check(main.in_base() and main.return_depth == 6, "the light hook takes you up to your base (depth %d, back to %d)" % [main.depth, main.return_depth])
	check(player.grid_pos == start and main.enemies.is_empty() and main.stairs != main.NOWHERE, "you arrive on the @, with the portal there and no enemies")
	check(player.level == level and player.card_stacks == stacks and player.weapon.get("id", "") == "sword" and player.skills.map(func(s): return s.id) == skills, "you keep your level, cards, weapon and skills")
	check(player.coins == 17 and main._wish("challenge") == 1 and player.max_hp == max_hp, "you keep your coins, wishes and max HP")
	check(player.hp >= max_hp / 2 and player.hp <= max_hp / 2 + 1, "the hook doesn't heal you (%d of %d)" % [player.hp, max_hp])
	check(player.poison_turns == 0, "poison is gone at home")
	check(main.turn == turn_before + 1, "grabbing the hook uses your step (turn %d)" % main.turn)
	check(main.materials == {stone = 2, steel = 0, obsidian = 1} and main.carried.is_empty(), "the materials you carried are in your base now (%s)" % main.materials)
	check(Base.load_changes(main.base_save_path).materials == main.materials, "and they're saved with it")
	check(main.log_lines[0] == "The light hook pulls you up to your base with 2 stone and 1 obsidian. Your run waits for you.", "the log says what you brought home (%s)" % main.log_lines[0])
	main._refresh_hud()
	check(main._hud.text.begins_with("Your base   Wood %d   Stone 2   Obsidian 1   Portal to depth 6" % main.wood), "the bar shows your materials and says where the portal goes")
	check(main.log_lines.back() == "Walk into the portal to go back down to depth 6.", "the log says how to get back (%s)" % main.log_lines.back())

	# The portal takes you back down to the next depth, and the run goes on.
	player.place(main.stairs + Vector2i.LEFT)
	turn_before = main.turn
	var hp_before: int = player.hp
	press(main, KEY_RIGHT)
	check(main.depth == 6 and not main.in_base() and main.return_depth == 0, "the portal takes you back down to depth 6 (%d)" % main.depth)
	check(main.turn == turn_before + 1, "the turns keep counting (turn %d)" % main.turn)
	check(not main.enemies.is_empty() and player.coins == 17 and main._wish("challenge") == 1, "depth 6 has enemies, and you still have your coins and wishes")
	check(player.hp >= mini(max_hp, hp_before + ceili(max_hp * main.DESCEND_HEAL)), "the way down heals like the stairs (%d)" % player.hp)
	check(main.log_lines.has("You step through the portal to depth 6."), "the log says where you are")
	main._descend()
	check(main.depth == 7, "the stairs go on from there")

	# On a big floor the hook is marked on the map and minimap once the floor is clear.
	main.big_floor_chance = 1.0
	main.hook_chance = 1.0
	main.depth = 3
	main._new_floor()
	clear_enemies(main)
	main.seen_cells.clear()
	main._floor_cleared()
	check(main.hook != main.NOWHERE and main.seen_cells.has(main.hook), "the light hook is marked on a big floor")
	await process_frame  # draw the minimap with the hook on it
	main.big_floor_chance = 0.0
	main.hook_chance = 0.0
	main.wishes.clear()
	player.coins = 0
	player.equip({})
	main.state = main.State.PLAYER_TURN


## Changing keys: each key does one thing, the game follows your keys, and
## they're saved for next time. Puts the default keys back at the end.
func check_keybind_rules(main) -> void:
	var player = main.player
	Keybinds.reset()
	check(Keybinds.keys("move_up") == [KEY_W, KEY_UP] and Keybinds.keys("wait") == [KEY_SPACE, KEY_PERIOD] and Keybinds.keys("skill_1") == [KEY_1], "the default keys")
	check(Keybinds.is_default() and Keybinds.action_of(KEY_D) == "move_right" and Keybinds.action_of(KEY_ESCAPE) == "", "the keys start as the defaults")
	check(Keybinds.hint() == "W A S D (or arrows) move & attack, Space waits, 1 2 3 use skills, E eats.", "the controls line with the default keys (%s)" % Keybinds.hint())

	# A free key goes in the slot you picked, in place of the key that was there.
	check(Keybinds.bind("move_up", 0, KEY_I) == "", "a free key isn't taken from anything")
	check(Keybinds.keys("move_up") == [KEY_I, KEY_UP] and Keybinds.action_of(KEY_W) == "" and Keybinds.action_of(KEY_I) == "move_up", "I moves you up instead of W")
	check(not Keybinds.is_default(), "changed keys aren't the defaults")
	# A key that does something else comes off it.
	check(Keybinds.bind("move_up", 1, KEY_S) == "move_down", "S comes off Move down")
	check(Keybinds.keys("move_up") == [KEY_I, KEY_S] and Keybinds.keys("move_down") == [KEY_DOWN], "S moves you up now, and only Down moves you down (%s, %s)" % [Keybinds.keys("move_up"), Keybinds.keys("move_down")])
	# The same key again in its own slot changes nothing; in the other slot it moves there.
	check(Keybinds.bind("move_up", 0, KEY_I) == "" and Keybinds.keys("move_up") == [KEY_I, KEY_S], "the same key in the same slot changes nothing")
	Keybinds.bind("move_up", 0, KEY_S)
	check(Keybinds.keys("move_up") == [KEY_S], "a key moved to the other slot leaves its old slot empty (%s)" % [Keybinds.keys("move_up")])
	# Clearing a key: the one after it moves up.
	Keybinds.bind("wait", 1, KEY_Q)
	Keybinds.unbind("wait", 0)
	check(Keybinds.keys("wait") == [KEY_Q] and Keybinds.action_of(KEY_SPACE) == "", "clearing a key moves the next one up")
	# An action can lose its last key.
	check(Keybinds.bind("skill_3", 1, KEY_1) == "skill_1" and Keybinds.keys("skill_1").is_empty() and Keybinds.keys("skill_3") == [KEY_3, KEY_1], "Skill 1 can lose its only key")
	check(Keybinds.label("skill_1") == "-" and Keybinds.label("move_up") == "S", "a key's name, or - for none")
	check(Keybinds.hint() == "S A Down D move & attack, Q waits, - 2 3 use skills, E eats.", "the controls line shows your keys (%s)" % Keybinds.hint())

	# Saved, and loaded again next time you play.
	var before := {}
	for a in Keybinds.ACTIONS:
		before[a.id] = Keybinds.keys(a.id)
	Keybinds.reset(false)
	check(Keybinds.is_default(), "back to the defaults without saving")
	Keybinds.load_saved()
	for a in Keybinds.ACTIONS:
		check(Keybinds.keys(a.id) == before[a.id], "%s's keys are saved for next time (%s)" % [a.name, Keybinds.keys(a.id)])

	# A save with odd things in it: they're skipped, and a key only does one
	# thing. An action missing from the file keeps its defaults, minus keys
	# the file gives to other actions.
	var f := FileAccess.open(Keybinds.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 1, keys = {move_up = [KEY_D, KEY_ESCAPE, KEY_D, 0, "x", -5], wait = [KEY_D, KEY_SPACE, KEY_PERIOD], skill_2 = "odd"}}))
	f.close()
	Keybinds.reset(false)
	Keybinds.load_saved()
	check(Keybinds.keys("move_up") == [KEY_D], "odd keys in the save are skipped (%s)" % [Keybinds.keys("move_up")])
	check(Keybinds.keys("wait") == [KEY_SPACE, KEY_PERIOD], "a key already used in the save is skipped (%s)" % [Keybinds.keys("wait")])
	check(Keybinds.keys("move_right") == [KEY_RIGHT] and Keybinds.keys("skill_2") == [KEY_2], "an action missing from the save keeps its defaults, minus the saved ones")
	FileAccess.open(Keybinds.save_path, FileAccess.WRITE).store_string("[1, 2, 3]")
	Keybinds.reset(false)
	Keybinds.load_saved()
	check(Keybinds.is_default(), "a broken save leaves the default keys")

	# The game follows the keys: moving, waiting and skills.
	Keybinds.reset()
	main.depth = 1
	main._new_floor()
	main.state = main.State.PLAYER_TURN
	player.pending_levels = 0
	clear_enemies(main)
	var start := Vector2i(-1, -1)
	for c in main.floor_cells:
		var spots: Array = [main.stairs, main.shop, main.well, main.hook]
		if start.x < 0 and main.floor_cells.has(c + Vector2i.RIGHT) and c + Vector2i.RIGHT not in spots and c not in spots:
			start = c
	player.place(start)
	Keybinds.bind("move_right", 0, KEY_L)
	var turn_before: int = main.turn
	press(main, KEY_D)
	check(player.grid_pos == start and main.turn == turn_before, "D does nothing once L moves you right")
	press(main, KEY_L)
	check(player.grid_pos == start + Vector2i.RIGHT and main.turn == turn_before + 1, "L moves you right")
	Keybinds.bind("wait", 0, KEY_K)
	press(main, KEY_SPACE)
	check(main.turn == turn_before + 1, "Space doesn't wait once K does")
	press(main, KEY_K)
	check(player.grid_pos == start + Vector2i.RIGHT and main.turn == turn_before + 2, "K waits a turn")
	check(Keybinds.direction(KEY_L) == Vector2i.RIGHT and Keybinds.direction(KEY_D) == Vector2i.ZERO, "a move key's direction")
	var wall := Vector2i(-1, -1)
	for c in main.floor_cells:
		if wall.x < 0 and c != main.shop and not main.floor_cells.has(c + Vector2i.RIGHT) and main._can_break(c + Vector2i.RIGHT):
			player.place(c)
			wall = c + Vector2i.RIGHT
	main.breaking = true
	check(not main._aim_break_wall(KEY_D) and not main.breaking and not main.floor_cells.has(wall) and main.log_lines.back() == "Break Wall cancelled.", "a key that doesn't move you cancels Break Wall")
	main.breaking = true
	check(main._aim_break_wall(KEY_L) and main.floor_cells.has(wall), "Break Wall aims with your move keys")
	if not player.skills.is_empty():
		Keybinds.bind("skill_1", 0, KEY_Z)
		main._refresh_hud()
		check(main._hud.text.contains("[Z] %s" % player.skills[0].name), "the bar shows the skill's new key")
	# A new game starts with your keys in the log.
	var fresh = load("res://scenes/main.tscn").instantiate()
	fresh.base_save_path = main.base_save_path
	fresh.farmer_chance = 0.0
	root.add_child(fresh)
	check(fresh.log_lines.any(func(l): return l.begins_with("W A S L (or arrows) move & attack, K waits, ")), "a new game's log shows your keys (%s)" % [fresh.log_lines])
	fresh.free()
	main._camera.make_current()
	Keybinds.reset()
	check(Keybinds.is_default(), "Default keys puts every key back")


## Options: changing a key with its buttons, and resetting the base, which
## only works after the 5-second wait.
func check_options_rules() -> void:
	var options = OptionsUI.new()
	options.base_save_path = "user://feature_test_base.json"
	root.add_child(options)
	options.open()
	check(options.visible and options._slots[0][0].text == "W" and options._slots[0][1].text == "Up" and options._slots[5][1].text == "-", "Options shows the keys")
	check(options._defaults_button.disabled, "Default keys can't be pressed while the keys are the defaults")

	# Click Move up's first key, then press I.
	options._listen(0, 0)
	check(options._slots[0][0].text == "press a key" and options._hint.text.contains("Move up"), "a clicked key waits for the new one")
	press_first(options, KEY_I)
	check(Keybinds.keys("move_up") == [KEY_I, KEY_UP] and options._slots[0][0].text == "I", "pressing a key puts it there")
	check(not options._defaults_button.disabled, "Default keys works once a key is changed")
	options._listen(0, 1)
	press_first(options, KEY_ESCAPE)
	check(options.visible and Keybinds.keys("move_up") == [KEY_I, KEY_UP] and options._slots[0][1].text == "Up", "Esc stops changing a key, and Options stays open")
	options._listen(0, 1)
	press_first(options, KEY_S)
	check(Keybinds.keys("move_up") == [KEY_I, KEY_S] and options._status.text == "Moved S here from Move down.", "Options says where a key came from (%s)" % options._status.text)
	options._listen(1, 0)
	press_first(options, KEY_BACKSPACE)
	check(Keybinds.keys("move_down").is_empty() and options._slots[1][0].text == "-" and options._status.text == "Move down has no key now.", "Backspace clears a key (%s)" % options._status.text)
	options._listen(5, 0)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	options._input(click)
	check(options._waiting.x < 0 and options._slots[5][0].text == "1", "a click somewhere else stops waiting for a key")
	options._on_defaults()
	check(Keybinds.is_default() and options._slots[0][0].text == "W" and options._defaults_button.disabled, "Default keys puts every key back")

	# Reset base progress: asks first, and Yes only works after 5 seconds.
	var path: String = options.base_save_path
	var f := FileAccess.open(path, FileAccess.WRITE)
	var open_rows := []
	for y in Base.PLOT.y:
		open_rows.append(".".repeat(Base.PLOT.x))
	f.store_string(JSON.stringify({version = 3, chopped = [[0, 0]], removed = [[4, 2]], filled = [[4, 12]], wood = 7,
		built = [{cell = [5, 4], kind = "wall", tier = "steel"}], materials = {stone = 3, steel = 2, obsidian = 1}, spawn = [8, 5], portal = [20, 10],
		plots = {"0,-1": open_rows}, enemies = [{kind = "Rat", depth = 1, elite = false, hp = 4, cell = [5, -5]}]}))
	f.close()
	check(Base.load_changes(path).plots.size() == 1 and Base.load_changes(path).enemies.size() == 1, "a base with land loads")
	options._open_confirm()
	check(options._confirm.visible and options._yes.disabled and options._yes.text == "Yes, reset (5)", "the reset asks first, and Yes waits (%s)" % options._yes.text)
	options._reset_base()
	check(Base.load_changes(path).wood == 7, "Yes does nothing before the wait is over")
	options._process(4.2)
	check(options._yes.disabled and options._yes.text == "Yes, reset (1)", "a second to go (%s)" % options._yes.text)
	options._process(1.0)
	check(not options._yes.disabled and options._yes.text == "Yes, reset my base", "after 5 seconds Yes works")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	options._unhandled_input(esc)
	check(not options._confirm.visible and options.visible and Base.load_changes(path).wood == 7, "Esc closes the box and keeps your base")
	options._open_confirm()
	check(options._yes.disabled, "the wait starts again each time")
	options._process(5.1)
	options._yes.pressed.emit()
	var base: Dictionary = Base.load_changes(path)
	check(FileAccess.file_exists(path) and base.wood == 0 and base.chopped.is_empty() and base.built.is_empty() and base.removed.is_empty() and base.filled.is_empty(), "the base is back to the start (%s)" % [base])
	check(base.materials == {stone = 0, steel = 0, obsidian = 0} and base.spawn == null and base.portal == null, "with no materials, and the portal and the spot you appear on where they started")
	check(base.plots.is_empty() and base.enemies.is_empty(), "and the land you bought is gone")
	check(not options._confirm.visible and options._status.text == "Your base is back to the start.", "Options says the base was reset")
	options._unhandled_input(esc)
	check(not options.visible, "Esc leaves Options")
	options.free()
	DirAccess.remove_absolute(path)


## Save codes: one line with your base, run, stats and keys in it, that loads
## them all back. A code that was changed or cut off doesn't load. Then the
## Save code box in Options: your code to copy, pasting one in, and asking
## before it's loaded.
func check_save_code_rules() -> void:
	var base_path := "user://feature_test_base.json"
	var run_text := FileAccess.get_file_as_string(RunSave.save_path) if FileAccess.file_exists(RunSave.save_path) else ""
	var f := FileAccess.open(base_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 4, wood = 12, materials = {stone = 3, steel = 0, obsidian = 1}}))
	f.close()
	var stats: Dictionary = Stats.START.duplicate(true)
	stats.runs = 3
	stats.kills = 41
	Stats.save(stats)
	Keybinds.bind("wait", 0, KEY_Q)
	RunSave.save({main = {depth = 7, turn = 90}, player = {level = 9}, ground = {}, floor = {}})
	var files := {}
	for part in SaveCode.PARTS:
		files[part] = FileAccess.get_file_as_string(SaveCode.paths(base_path)[part])
	var code := SaveCode.make(base_path)
	check(code.begins_with(SaveCode.PREFIX) and not code.contains("wood") and not code.contains(" "), "a save code is one line that doesn't show what's in it (%s...)" % code.left(30))
	var got := SaveCode.read(code)
	check(got.get("files") == files, "it has your base, run, stats and keys in it")
	check(SaveCode.describe(got.files) == "A run on depth 7 at level 9.", "and says what run it holds (%s)" % SaveCode.describe(got.files))
	var spaced := code.left(20) + " \n " + code.substr(20, 30) + "\n" + code.substr(50)
	check(SaveCode.read(spaced).get("files") == files, "spaces and line breaks in a pasted code don't matter")

	# Changed or cut off, it doesn't load.
	var i := code.length() / 2
	var changed := code.left(i) + ("A" if code[i] != "A" else "B") + code.substr(i + 1)
	check(SaveCode.read(changed).get("error") == SaveCode.BROKEN, "a code with one letter changed doesn't load")
	check(SaveCode.read(code.left(code.length() - 6)).get("error") == SaveCode.BROKEN, "a code that's cut off doesn't load")
	check(SaveCode.read(code + "AAAA").get("error") == SaveCode.BROKEN, "nor one with more on the end")
	check(SaveCode.read("hello there").get("error") == "That isn't a save code from this game.", "something else entirely isn't a save code")
	check(SaveCode.read(SaveCode.PREFIX + "!!!").get("error") == SaveCode.BROKEN, "odd letters in it are a broken code")
	check(SaveCode.read("  \n").get("error") == "Paste a save code in the box first.", "an empty box asks for a code")
	var forged := {}
	for part in SaveCode.PARTS:
		forged[part] = files[part]
	forged.base = JSON.stringify({version = 4, wood = 99999})
	var packed := var_to_bytes(forged).compress(FileAccess.COMPRESSION_DEFLATE)
	check(SaveCode.read(SaveCode.PREFIX + Marshalls.raw_to_base64(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]) + packed)).get("error") == SaveCode.BROKEN, "a code made without the game's secret doesn't load")

	# Loading one puts it all back.
	Base.reset_save(base_path)
	Stats.save(Stats.START.duplicate(true))
	Keybinds.reset()
	RunSave.clear()
	check(SaveCode.apply(got.files, base_path), "a code loads")
	check(Base.load_changes(base_path).wood == 12 and Base.load_changes(base_path).materials.obsidian == 1, "your base is back")
	check(Stats.load_saved().runs == 3 and Stats.load_saved().kills == 41, "your stats are back")
	check(Keybinds.keys("wait")[0] == KEY_Q, "your keys are back")
	check(RunSave.load_saved().get("main", {}).get("depth") == 7, "and so is your run")
	var empty := {}
	for part in SaveCode.PARTS:
		empty[part] = ""
	check(SaveCode.apply(empty, base_path) and not RunSave.exists() and Base.load_changes(base_path).wood == 0 and Keybinds.is_default() and Stats.load_saved().runs == 0, "a code from a new game starts everything over")
	check(SaveCode.describe(empty) == "No run in progress.", "and has no run in it")

	# The Save code box in Options.
	SaveCode.apply(got.files, base_path)
	var options = OptionsUI.new()
	options.base_save_path = base_path
	root.add_child(options)
	options.open()
	check(options._code_button.text == "Save code" and options._code_button.get_parent() == options._reset_button.get_parent(), "Options has a Save code button next to Reset base progress")
	options._code_button.pressed.emit()
	check(options._codes.visible and options._code_mode == "show" and options._code_box.code() == SaveCode.make(base_path), "it shows your code")
	check(not options._code_box._edit.editable and options._code_box._edit.has_selection(), "picked out, ready to copy, and it can't be changed")
	options._copy_code()
	check(options._code_status.text == "Copied!", "Copy copies it (%s)" % options._code_status.text)
	options._show_codes("load")
	check(options._code_mode == "load" and options._code_box.code() == "" and options._code_box._edit.editable, "Load a code empties the box to paste one in")
	options._code_box._edit.text = "not a code"
	options._check_code()
	check(options._code_mode == "load" and options._code_status.text == "That isn't a save code from this game.", "a bad code says what's wrong and isn't loaded (%s)" % options._code_status.text)
	options._code_box._edit.text = changed
	options._check_code()
	check(options._code_mode == "load" and options._code_status.text == SaveCode.BROKEN, "nor is a broken one")
	options._code_box._edit.text = spaced
	options._check_code()
	check(options._code_mode == "confirm" and options._code_text.text.begins_with("A run on depth 7 at level 9.") and not options._code_box.visible, "a good one asks first, and says what's in it (%s)" % options._code_text.text)
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	options._unhandled_input(esc)
	check(options._code_mode == "load" and options._code_box.code() == spaced, "Esc goes back, with the code still in the box")
	options._check_code()
	Base.reset_save(base_path)
	Keybinds.reset()
	options._load_code()
	check(Base.load_changes(base_path).wood == 12 and Keybinds.keys("wait")[0] == KEY_Q, "Yes loads it")
	check(options._code_mode == "show" and options._code_status.text == "Loaded! Go back and press Continue to carry on." and options._slots[4][0].text == "Q", "and Options says so, with the code's keys (%s)" % options._code_status.text)
	options._loading = empty
	options._load_code()
	check(not RunSave.exists() and options._code_status.text == "Loaded! It has no run in it, so Play starts a new one.", "a code with no run in it says Play starts a new one")
	options._unhandled_input(esc)
	check(not options._codes.visible and options.visible, "Esc closes the box, and Options stays open")
	options.free()
	Keybinds.reset()
	for path in [base_path, Stats.save_path]:
		DirAccess.remove_absolute(path)
	RunSave.clear()
	if run_text != "":
		f = FileAccess.open(RunSave.save_path, FileAccess.WRITE)
		f.store_string(run_text)
		f.close()


## The title screen: Options sits between Play and Credits, Back returns to
## the menu, and Play reads Continue while there's a saved run.
func check_title_rules() -> void:
	var run_text := FileAccess.get_file_as_string(RunSave.save_path) if FileAccess.file_exists(RunSave.save_path) else ""
	RunSave.clear()
	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	title._options.base_save_path = "user://feature_test_base.json"
	await process_frame
	var names: Array = title._buttons.get_children().map(func(b): return b.text)
	check(names == ["Play", "Options", "Credits", "Exit"], "the title menu reads Play, Options, Credits, Exit (%s)" % [names])
	RunSave.save({main = {depth = 2}, player = {level = 3}, ground = {}, floor = {}})
	title._on_options()
	title._options._close()
	check(title._play_button.text == "Continue", "with a saved run, Play reads Continue (%s)" % title._play_button.text)
	var again = load("res://scenes/title.tscn").instantiate()
	root.add_child(again)
	check(again._play_button.text == "Continue", "and it does when the title screen opens")
	again.free()
	RunSave.clear()
	title._on_options()
	check(title._options.visible and not title._menu.visible, "Options opens from the title screen")
	title._options._close()
	check(not title._options.visible and title._menu.visible and title._options_button.has_focus(), "Back goes back to the menu, on Options")
	title._on_credits()
	title._on_back()
	check(title._credits_button.has_focus(), "Back from the credits lands on Credits")
	title.free()
	if run_text != "":
		var f := FileAccess.open(RunSave.save_path, FileAccess.WRITE)
		f.store_string(run_text)
		f.close()


## A game that loads the saved run, like pressing Play: it carries on from it.
func load_game(main):
	var game = load("res://scenes/main.tscn").instantiate()
	game.base_save_path = main.base_save_path
	game.farmer_chance = 0.0
	root.add_child(game)
	return game


## Every enemy on the floor, the way a saved run keeps it, in the same order
## for two games with the same enemies.
func enemy_list(main) -> Array:
	var list: Array = main.enemies.map(main._enemy_save)
	list.sort_custom(func(a, b): return a.vars.grid_pos < b.vars.grid_pos)
	return list


## The bar at the bottom without the log.
func hud_top(main) -> String:
	main._refresh_hud()
	return "\n".join(main._hud.text.split("\n").slice(0, 3))


## Saving your run: Play carries on from it just as it was, on a dungeon
## floor (with its enemies, a boss winding up, coins, materials, a trap, the
## shop and the well), on a big floor, in your base and in a raid. Leaving,
## the stairs, a light hook and every 10 turns save it, dying clears it, and
## a broken save is skipped.
func check_run_save(main) -> void:
	var player = main.player
	main.big_floor_chance = 0.0
	main.state = main.State.PLAYER_TURN
	main.depth = 4
	main.return_depth = 0
	main._new_floor()
	clear_enemies(main)
	var you: Vector2i = player.grid_pos
	var spots: Array = main.floor_cells.keys().filter(func(c): return main._dist(c, you) >= 3 and main._dist(c, you) <= 6)
	spots.sort()
	check(spots.size() >= 6, "room for the test (%d spots)" % spots.size())
	if spots.size() < 6:
		return
	var goblin = add_goblin(main, spots[0])
	goblin.hp = 3
	var orc := Enemy.new()
	orc.setup(Enemy.kind_named("Orc"), 4)
	orc.make_elite()
	orc.held = 2
	main._add_enemy(orc, spots[2])
	var cow := Cow.new()
	cow.setup_boss(4)
	main._add_enemy(cow, spots[4])
	cow.plan_line(main)
	cow.plan_turns = 3  # not this turn
	main.coins[spots[1]] = 4
	main.loot[spots[3]] = {stone = 2, obsidian = 1}
	main.traps[spots[5]] = true
	var shop_spots: Array = main.floor_cells.keys().filter(func(c): return main._good_shop_spot(c) and main._enemy_at(c) == null and not main.traps.has(c))
	shop_spots.sort()
	if shop_spots.size() >= 2:
		main.shop = shop_spots[0]
		main.shop_stock = main._roll_shop_stock()
		main.shop_stock[0].sold = true
		main.astar.set_point_solid(main.shop, true)
		main.well = shop_spots.back()
		main.well_used = true
		main.astar.set_point_solid(main.well, true)
	player.level = 6
	player.xp = 7
	player.xp_to_next = 1000
	player.pending_levels = 0
	player.coins = 23
	player.max_hp = 31
	player.hp = 11
	player.poison_turns = 2
	player.revives = 0
	Cards.apply(player, card("sword"))
	Cards.apply(player, card("sharpened_blade"))
	Cards.apply(player, card("fireball"))
	player.skills[0].ready_in = 2
	main.wishes = {challenge = 1}
	main.carried = {stone = 2}
	main.food = Farm.none(Farm.FOODS)
	main.food.bread = 2
	main.eat_wait = 3
	main.turn = 57
	main.run_kills = 9
	main._update_fov()
	var far: Array = main.floor_cells.keys().filter(func(c): return main._dist(c, you) > 2 * main.SIGHT)
	if not far.is_empty():
		main.seen_cells[far[0]] = true  # somewhere you saw earlier, out of sight now
	main._log("Testing the save.")
	main._save_run()
	check(not RunSave.load_saved().is_empty(), "the run is saved")

	# Play carries on from it.
	var game = load_game(main)
	check(game.depth == 4 and game.turn == 57 and game.state == game.State.PLAYER_TURN, "Play carries on at the same depth and turn (%d, %d)" % [game.depth, game.turn])
	check(RunSave.unit_vars(game.player) == RunSave.unit_vars(player), "you're just as you were: HP, level, XP, coins, cards, weapon, skills, poison, where you stand")
	check(game.player.position == player.position, "and you're drawn there")
	check(game.floor_cells == main.floor_cells and game.map_rect() == main.map_rect() and game.rooms == main.rooms, "the floor's tiles are the same")
	check(game.seen_cells == main.seen_cells and not game.seen_cells.is_empty(), "and so are the places you've seen")
	check(enemy_list(game) == enemy_list(main), "the enemies are the same: where they are, how hurt, elite, stuck in the trap")
	var boss = game._boss()
	check(boss != null and boss.plan == Cow.Plan.LINE and boss.plan_turns == 3 and boss.danger == cow.danger and not boss.danger.is_empty(), "the Cow is still winding up its line blast, on the same tiles")
	check(game.coins == main.coins and game.loot == main.loot and game.traps == main.traps, "coins, materials and the bear trap are still on the ground")
	check(game.shop == main.shop and game.shop_stock == main.shop_stock and game.well == main.well and game.well_used, "the shopkeeper with the same cards (one sold), and the used well")
	check(main.shop == main.NOWHERE or (game.astar.is_point_solid(game.shop) and game.astar.is_point_solid(game.well)), "enemies still walk round the shopkeeper and the well")
	check(game.wishes == main.wishes and game.carried == main.carried and game.food == main.food and game.eat_wait == 3 and game.run_kills == 9, "your wishes, the materials and food you carry, the wait to eat and your kills")
	check(hud_top(game) == hud_top(main), "the bar reads the same (%s)" % hud_top(game))
	check(game.log_lines.has("Testing the save.") and game.log_lines.back().begins_with("Welcome back!"), "the log says welcome back (%s)" % [game.log_lines])

	# It plays on the same: enemies walk the same way, the Cow's attack gets closer.
	press(main, KEY_SPACE)
	press(game, KEY_SPACE)
	check(enemy_list(game) == enemy_list(main) and game.player.hp == player.hp and game.turn == main.turn, "a turn later both games are still the same")

	# Leaving saves it.
	game.free()
	main._camera.make_current()
	var saved := RunSave.load_saved()
	check(not saved.is_empty() and saved.main.turn == 58, "going back to the menu saves the run (turn %s)" % saved.get("main", {}).get("turn"))
	var again = load_game(main)
	check(again.log_lines.filter(func(line): return line.begins_with("Welcome back!")).size() == 1 and again.log_lines.count(Keybinds.hint()) == 1, "coming back a second time doesn't say it all twice (%s)" % [again.log_lines])
	again.free()
	main._camera.make_current()

	# Every 10 turns, without leaving.
	main.turn = 69
	RunSave.clear()
	check(RunSave.load_saved().is_empty() and not RunSave.exists(), "a cleared save has no run")
	press(main, KEY_SPACE)
	check(RunSave.load_saved().get("main", {}).get("turn") == 70, "the run is saved on turn 70")
	press(main, KEY_SPACE)
	check(RunSave.load_saved().get("main", {}).get("turn") == 70, "but not on every turn")
	check(not main._idle_save.is_stopped() and main._idle_save.wait_time == RunSave.IDLE_SAVE, "it waits for you to stop moving")
	main._idle_save.timeout.emit()
	check(RunSave.load_saved().get("main", {}).get("turn") == 71 and main._idle_save.is_stopped(), "then saves, so closing the game (or the browser tab) loses nothing")

	# A big floor.
	main.big_floor_chance = 1.0
	main.depth = 3
	main._new_floor()
	main.big_floor_chance = 0.0
	main._save_run()
	game = load_game(main)
	check(game.is_big_floor() and game.floor_cells == main.floor_cells and enemy_list(game) == enemy_list(main) and game._minimap.visible, "a big floor comes back too, with its minimap")
	game.free()
	main._camera.make_current()

	# The stairs save it, once that step's turn is over (the enemies there have moved).
	clear_enemies(main)
	main.big_floor_chance = 0.0
	RunSave.clear()
	main._descend()
	check(not RunSave.exists(), "not halfway through the step down")
	main._end_player_turn()
	saved = RunSave.load_saved()
	check(saved.get("main", {}).get("depth") == 4 and saved.main.turn == main.turn, "taking the stairs saves the run on the new floor")

	# A light hook saves it, and in your base you carry on where you stood.
	RunSave.clear()
	main._hook_up()
	main._end_player_turn()
	saved = RunSave.load_saved()
	check(saved.get("main", {}).get("depth") == 0 and saved.main.return_depth == 5 and not saved.has("floor"), "a light hook saves the run in your base, without a floor")
	var stand := Vector2i(-1, -1)
	for c in main.floor_cells.keys():
		if main._can_land(c) and c != main.spawn_point and main._dist(c, main.spawn_point) <= 3:
			stand = c
			break
	if stand.x >= 0:
		player.place(stand)
	player.pending_levels = 1
	main._save_run()
	game = load_game(main)
	check(game.in_base() and game.return_depth == 5 and game.player.grid_pos == player.grid_pos, "in your base you're back where you stood, and the portal still goes to depth 5")
	check(game.state == game.State.LEVEL_UP and game._level_ui.visible, "a level-up you hadn't picked a card for is waiting")
	check(hud_top(game).contains("Portal to depth 5"), "the bar says where the portal goes")
	game.free()
	main._camera.make_current()
	player.pending_levels = 0

	# A raid carries on: the same wave, its raiders, the damage to your walls.
	main._start_raid()
	clear_enemies(main)
	var ring: Array = main._raid_ring.keys()
	ring.sort()
	var raider = add_raider(main, ring[0])
	raider.hp = 2
	add_raider(main, ring[ring.size() / 2])
	var wall := Vector2i(-1, -1)
	for y in main.H:
		for x in main.W:
			if wall.x < 0 and main._breakable(Vector2i(x, y)):
				wall = Vector2i(x, y)
	main.wall_damage[wall] = 3
	main._save_run()
	game = load_game(main)
	check(game.raid_wave == main.raid_wave and game.raid_heat == main.raid_heat and game.wall_damage == main.wall_damage, "a raid carries on: the same wave and heat, and the damage to your wall")
	check(enemy_list(game) == enemy_list(main) and game.enemies.all(func(e): return e.raider), "its raiders are back where they were, as hurt")
	check(hud_top(game).contains("Raid: wave 1/"), "the bar shows the raid (%s)" % hud_top(game))
	game.free()
	main._camera.make_current()
	kill_raiders(main)
	main._end_raid()
	clear_enemies(main)

	# Dying clears it, and a dead run isn't saved again.
	main.depth = 2
	main._new_floor()
	main._save_run()
	check(RunSave.exists(), "the run is saved before you die")
	player.revives = 0
	player.take_damage(player.hp)
	check(main.state == main.State.DEAD and not RunSave.exists(), "dying clears the saved run")
	main._save_run()
	check(not RunSave.exists(), "and leaving after it doesn't save it again")
	game = load_game(main)
	check(game.in_base() and game.player.level == 1 and game.turn == 1, "so Play starts a new run in your base")
	game.free()
	main._camera.make_current()

	# A broken save is skipped, and a floor that doesn't add up is a new one.
	var f := FileAccess.open(RunSave.save_path, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	check(RunSave.load_saved().is_empty(), "a broken save has no run")
	main.state = main.State.PLAYER_TURN
	player.hp = 20
	player.level = 4
	main.depth = 3
	main._new_floor()
	var run: Dictionary = main._run_save()
	run.version = RunSave.VERSION + 1
	check(RunSave.read(JSON.stringify(JSON.from_native(run))).is_empty(), "a save from another version doesn't load")
	run = main._run_save()
	run.floor.tiles = ["..#"]
	RunSave.save(run)
	game = load_game(main)
	check(game.depth == 3 and game.player.level == 4 and not game.floor_cells.is_empty() and not game.enemies.is_empty(), "a floor that doesn't add up: you carry on at the same depth on a new floor")
	game.free()
	main._camera.make_current()
	run = main._run_save()
	run.main.depth = "deep"
	RunSave.save(run)
	check(RunSave.load_saved().is_empty(), "an odd depth means no run")
	run = main._run_save()
	run.player.hp = "lots"
	run.player.level = 9
	RunSave.save(run)
	game = load_game(main)
	check(game.player.hp == 20 and game.player.level == 9, "an odd value is skipped, the rest loads (%d HP)" % game.player.hp)
	game.free()
	main._camera.make_current()
	RunSave.clear()
	player.level = 1


## What a player's cards add up to, to compare before and after burning one.
## HP is left out: healing a card gave you stays.
func card_effects(p) -> Dictionary:
	return {
		max_hp = p.max_hp, attack = p.attack, lifesteal = p.lifesteal, thorns = p.thorns,
		crit = snappedf(p.crit_chance, 0.001), regen = p.regen_every, xp = snappedf(p.xp_mult, 0.001),
		armor = p.armor, berserk = snappedf(p.berserk, 0.001), kill_heal = p.kill_heal, revives = p.revives,
		night_vision = p.night_vision, coin_magnet = p.coin_magnet, weapon = p.weapon.get("id", ""),
		stacks = p.card_stacks.duplicate(), skills = p.skills.map(func(s): return [s.id, s.cooldown]),
	}


## Burning a card undoes it. For every card: take it up to 3 times, then burn
## the copies one by one, and you're back where you were each time.
func check_card_removal() -> void:
	for c in Cards.POOL:
		var p = Player.new()
		var before := [card_effects(p)]
		var copies := 1 if c.type == "weapon" else (3 if c.max_stacks < 0 else mini(c.max_stacks, 3))
		for n in copies:
			Cards.apply(p, c)
			before.append(card_effects(p))
		for n in copies:
			before.pop_back()
			Cards.remove(p, c)
			check(card_effects(p) == before.back(), "burning %s undoes it (%d left): %s, not %s" % [c.name, before.size() - 1, card_effects(p), before.back()])
		check(CampfireUI.held_cards(p).is_empty(), "nothing's left after burning every %s" % c.name)
		p.free()


## The campfire in your base: walking into it opens it without a turn passing.
## Stories shows your stats, which are counted as you play and saved. Burning
## cards takes them away for wood. Esc goes back, then closes it.
func check_campfire_rules(main) -> void:
	var player = main.player
	var ui = main._campfire_ui
	main.state = main.State.PLAYER_TURN
	player.pending_levels = 0
	player.revives = 0
	main.wishes = {}

	# Stats are counted as you play: runs, kills, bosses, coins, depths.
	var stats: Dictionary = main.stats
	main.depth = 0
	main.return_depth = 0
	main.run_depth = 0  # a run that hasn't started yet
	main.run_regions = 0
	main._new_floor()
	var runs: int = stats.runs
	main._descend()
	check(main.depth == 1 and stats.runs == runs + 1, "going down the portal starts a new run (%d runs)" % stats.runs)
	main.depth = 2
	main._new_floor()
	clear_enemies(main)
	var kills: int = stats.kills
	var run_kills: int = main.run_kills
	var bosses: int = stats.bosses
	var rat := Enemy.new()
	rat.setup(Enemy.KINDS[0], 2)
	main._add_enemy(rat, player.grid_pos + Vector2i.RIGHT)
	var cow := Cow.new()
	cow.setup_boss(5)
	main._add_enemy(cow, player.grid_pos + Vector2i.LEFT)
	cow.take_damage(cow.hp)
	check(stats.kills == kills + 1 and main.run_kills == run_kills + 1 and stats.bosses == bosses + 1, "kills and bosses are counted (%d, %d)" % [stats.kills, stats.bosses])
	check(stats.best_kills >= main.run_kills and stats.best_level >= player.level, "this run counts toward the bests")
	var coins: int = stats.coins
	main.coins[player.grid_pos + Vector2i.DOWN] = 2
	main._pick_up_coins(player.grid_pos + Vector2i.DOWN)
	check(stats.coins == coins + 2, "coins you pick up are counted")
	runs = stats.runs
	main._descend()
	check(main.depth == 3 and main.run_depth >= 3 and stats.best_depth >= 3 and stats.runs == runs, "the deepest depth is counted, and going down the stairs isn't a new run")
	check(Stats.load_saved().best_depth == stats.best_depth, "the stats are saved on the way down")

	# Dying writes down how the run ended, and what killed you.
	clear_enemies(main)
	rat = Enemy.new()
	rat.setup(Enemy.KINDS[0], 3)
	main._add_enemy(rat, player.grid_pos + Vector2i.RIGHT)
	player.hp = 1
	player.shield_turns = 0
	player.armor = 0
	main._hit(rat, player, 5, "hit")
	check(main.state == main.State.DEAD, "the rat finished you off")
	var last: Dictionary = Stats.load_saved().last
	check(last.get("depth") == 3 and last.get("level") == player.level and last.get("kills") == main.run_kills and last.get("turns") == main.turn and last.get("by") == rat.display_name, "your death is saved (%s)" % [last])
	check(Stats.last_run(stats) == "Died on depth 3 at level %d, killed by a %s. %s in %s." % [player.level, rat.display_name, Stats.count(main.run_kills, "kill"), Stats.count(main.turn, "turn")], "the last run in words (%s)" % Stats.last_run(stats))
	check(Stats.load_saved().best_turns >= main.turn, "the run's turns count toward the most turns")
	main.state = main.State.PLAYER_TURN
	player.hp = 1
	player.poison_turns = 1
	clear_enemies(main)
	main._end_player_turn()
	check(main.state == main.State.DEAD and Stats.last_run(stats).contains("killed by poison"), "poison can kill you too (%s)" % Stats.last_run(stats))
	check(Stats.killer("Orc") == "an Orc" and Stats.killer("Elite Rat") == "an Elite Rat" and Stats.killer("Cow") == "a Cow", "a or an")
	var f := FileAccess.open(Stats.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({kills = "lots", runs = 4.0, last = {depth = 2}, best_level = -3}))
	f.close()
	var odd: Dictionary = Stats.load_saved()
	check(odd.kills == 0 and odd.runs == 4 and odd.last.is_empty() and odd.best_level == 1, "odd things in the stats file are skipped (%s)" % [odd])
	Stats.save(stats)

	# A light-hook visit home: walking into the campfire opens it, and no turn passes.
	player.hp = player.max_hp
	main.state = main.State.PLAYER_TURN
	main.return_depth = 4
	main.depth = 0
	main._new_floor()
	var fire := Vector2i(-1, -1)
	for c in main.base_props:
		if main.base_props[c] == "campfire":
			fire = c
	var stand := Vector2i(-1, -1)
	for d in main.DIRS:
		if stand.x < 0 and main.floor_cells.has(fire + d):
			stand = fire + d
	player.place(stand)
	var turn_before: int = main.turn
	press(main, ARROW_KEYS[fire - stand])
	check(main.state == main.State.CAMPFIRE and ui.visible and main.turn == turn_before and player.grid_pos == stand, "walking into the campfire opens it, and no turn passes")
	check(texts(ui._row).has("Stories") and texts(ui._row).has("Burn cards") and texts(ui._row).has("Base upgrades"), "the campfire offers Stories, Burn cards and Base upgrades")
	check(ui._row.get_child(2).focus_mode != Control.FOCUS_NONE and texts(ui._row).has("Buy the land around your base. The next plot costs 50 wood."), "Base upgrades says what the next plot costs")
	ui._pick(2)
	check(ui._page == "land" and ui._title.text == "Base upgrades", "Base upgrades opens the map of your land")
	press(ui, KEY_ESCAPE)
	check(ui._page == "", "Esc goes back from the map")

	# Stories: this run, your best run, all your runs, and how the last one ended.
	ui._pick(0)
	var lines: Array = texts(ui._stories)
	check(ui._page == "stories" and lines.has("This run") and lines.has("Best run") and lines.has("All runs"), "Stories shows this run, the best run and all runs")
	check(lines.has(str(stats.kills)) and lines.has(str(main.run_kills)) and lines.has("Last run: " + Stats.last_run(stats)), "Stories shows the numbers (%s)" % [lines])
	press(ui, KEY_ESCAPE)
	check(ui.visible and ui._page == "" and ui._title.text == "Campfire", "Esc goes back to the three cards")

	# Burn cards: pick some, burn them, and they're gone, for wood.
	for c in CampfireUI.held_cards(player):
		Cards.remove(player, c)
	check(CampfireUI.held_cards(player).is_empty() and player.skills.is_empty() and player.weapon.is_empty(), "every card can be burned")
	player.equip(card("sword"))
	Cards.apply(player, card("tough_hide"))
	Cards.apply(player, card("tough_hide"))
	Cards.apply(player, card("fireball"))
	Cards.apply(player, card("fireball"))
	Cards.apply(player, card("mend"))
	var held: Array = CampfireUI.held_cards(player).map(func(c): return c.id)
	check(held == ["sword", "fireball", "fireball", "mend", "tough_hide", "tough_hide"], "your cards, one for each copy (%s)" % [held])
	press(ui, KEY_2)
	check(ui._page == "burn" and ui._burn_grid.get_child_count() == 6 and ui._burn_button.disabled, "the burn page shows every copy, and nothing's picked yet")
	for i in [0, 1, 3, 4, 5]:
		ui._pick(i)
	ui._pick(5)  # changed your mind
	check(ui._burn_button.text == "Burn 4 cards for 6 wood" and not ui._burn_button.disabled, "4 cards picked for 6 wood (%s)" % ui._burn_button.text)
	var wood: int = main.wood
	var attack: int = player.attack
	var max_hp: int = player.max_hp
	var cooldown: int = player.find_skill("fireball").cooldown
	var burned: int = stats.burned
	ui._burn_button.pressed.emit()
	check(main.wood == wood + 6 and Base.load_changes(main.base_save_path).wood == main.wood, "burning gives wood, and it's saved (%d)" % main.wood)
	check(player.weapon.is_empty() and player.attack == attack - 2, "the sword is gone")
	check(player.card_stacks.get("tough_hide") == 1 and player.max_hp == max_hp - 5, "one Tough Hide is gone")
	check(player.find_skill("fireball").cooldown == cooldown + 1 and player.find_skill("mend").is_empty(), "Fireball loses an upgrade, and Mend is gone")
	check(stats.burned == burned + 4 and main.log_lines.back() == "You burn 4 cards. +6 wood.", "the burned cards are counted (%s)" % main.log_lines.back())
	check(ui._burn_grid.get_child_count() == 2 and ui._note.text.contains("6 wood"), "the burn page shows what's left")
	press(ui, KEY_ESCAPE)
	press(ui, KEY_ESCAPE)
	check(not ui.visible and main.state == main.State.PLAYER_TURN, "Esc twice leaves the campfire")

	# With no cards, there's nothing to burn.
	var nobody = Player.new()
	ui.open(nobody, stats, {}, 0)
	ui._pick(1)
	check(ui._page == "" and ui._row.get_child(1).focus_mode == Control.FOCUS_NONE, "with no cards, Burn cards can't be picked")
	ui._close()
	nobody.free()
	main.state = main.State.PLAYER_TURN


## Walks up to the campfire in the base and into it, which opens it.
func sit_by_fire(main) -> void:
	var fire := Vector2i(-1, -1)
	for c in main.base_props:
		if main.base_props[c] == "campfire":
			fire = c
	for d in main.DIRS:
		if main.floor_cells.has(fire + d) and main._enemy_at(fire + d) == null:
			main.player.place(fire + d)
			press(main, ARROW_KEYS[-d])
			return


## Plot rows where every tile is open ground.
func open_plot() -> Array:
	var rows := []
	for y in Base.PLOT.y:
		rows.append(".".repeat(Base.PLOT.x))
	return rows


## Buying the land around your base at the campfire: new plots, their
## enemies, the bigger map, and saving it all.
func check_land_rules(main) -> void:
	var player = main.player
	var ui = main._campfire_ui
	var north := Vector2i(0, -1)
	DirAccess.remove_absolute(main.base_save_path)
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp
	main.depth = 0
	main.return_depth = 0
	main._new_floor()
	check(main.land.is_empty() and main.map_rect() == Rect2i(0, 0, main.W, main.H) and not main._minimap.visible, "a new base is one screen, with no land around it")
	check(Base.tile(Vector2i(-1, 5)) == "" and Base.tile(Vector2i(5, 5)) == Base.LAYOUT[5][5], "land you don't own has no tiles")

	# A new plot: trees, ponds away from its sides, forest along the edge of
	# your land, and no water cutting any ground off.
	for p in Base.PLOT_NAMES:
		var rows: Array = Base.make_plot(p)
		var count := {}
		var shore_dry := true
		for y in rows.size():
			for x in rows[y].length():
				var ch: String = rows[y][x]
				count[ch] = count.get(ch, 0) + 1
				if ch == "~" and (x < Base.SHORE or y < Base.SHORE or x >= Base.PLOT.x - Base.SHORE or y >= Base.PLOT.y - Base.SHORE):
					shore_dry = false
		var shape_ok: bool = rows.size() == Base.PLOT.y and rows.all(func(r): return r.length() == Base.PLOT.x)
		check(shape_ok and count.keys().all(func(ch): return ch in [".", "T", "~", "R", "I"]), "a new plot is %s tiles of ground, trees, water, rocks and ore (%s)" % [Base.PLOT, count])
		check(count.get("T", 0) >= 60 and count.get("~", 0) >= 4 and shore_dry, "a new plot has trees, and ponds away from its sides (%s)" % [count])
		check(count.get("R", 0) >= 3 and count.get("R", 0) <= Base.PLOT_ROCKS and count.get("I", 0) >= 1 and count.get("I", 0) <= Base.PLOT_ORE, "and rocks and ore (%s)" % [count])
		var grid := rows.map(func(r): return Array(r.split("")))
		check(Base._all_connected(grid), "no water cuts off any ground on the %s plot" % Base.PLOT_NAMES[p])
		var edge_row: String = rows[0] if p.y == -1 else rows[Base.PLOT.y - 1] if p.y == 1 else ""
		if edge_row != "":
			check(edge_row.count("T") >= Base.PLOT.x / 3, "forest along the edge of your land (%s)" % edge_row)
	var spawns: Array = Base.plot_spawns(open_plot(), Base.PLOT_ENEMIES)
	var apart := true
	for a in spawns:
		for b in spawns:
			if a != b and maxi(absi(a.x - b.x), absi(a.y - b.y)) < 3:
				apart = false
	var appear := Vector2i.ZERO  # the @ in LAYOUT, where you appear
	for y in Base.LAYOUT.size():
		if Base.LAYOUT[y].contains("@"):
			appear = Vector2i(Base.LAYOUT[y].find("@"), y)
	for p in Base.PLOT_NAMES:
		var inner := Base.inner_rect(p)
		var closest := appear.clamp(inner.position, inner.end - Vector2i.ONE)
		check(inner.size == Base.PLOT - Vector2i(Base.SHORE, Base.SHORE) * 2 and main._dist(closest, appear) > Enemy.AGGRO_RANGE, "enemies put back inside the %s land are too far off to notice you where you appear" % Base.PLOT_NAMES[p])
	check(spawns.size() == Base.PLOT_ENEMIES and apart and spawns.all(func(c): return Rect2i(Vector2i(Base.SHORE, Base.SHORE), Base.PLOT - Vector2i(Base.SHORE, Base.SHORE) * 2).has_point(c)), "enemies start away from the plot's sides and each other (%s)" % [spawns])

	# Prices, and which plots are for sale.
	var three := {Vector2i(0, -1): [], Vector2i(1, 0): [], Vector2i(0, 1): []}
	var all_eight := {}
	for p in Base.PLOT_NAMES:
		all_eight[p] = []
	check(Base.price({}) == 50 and Base.price({north: []}) == 100 and Base.price(three) == 500 and Base.price(all_eight) == -1, "plots cost 50, 100, 250, 500... wood")
	check(Base.can_buy(north, {}) and Base.can_buy(Vector2i(-1, 0), {}) and not Base.can_buy(Vector2i(-1, -1), {}) and not Base.can_buy(Base.HOME, {}), "at first only the land beside your base is for sale")
	check(Base.can_buy(Vector2i(-1, -1), {north: []}) and Base.can_buy(Vector2i(1, -1), {north: []}) and not Base.can_buy(north, {north: []}), "then the corners next to it")

	# The campfire's map of your land.
	main.wood = 30
	sit_by_fire(main)
	press(ui, KEY_3)
	var labels: Array = texts(ui._land_grid)
	check(ui._page == "land" and ui._land_grid.get_child_count() == 9, "Base upgrades shows the 9 plots")
	check(labels.has("Your base") and labels.count("For sale\n50 wood") == 4 and labels.count("Locked") == 4, "your base in the middle, the 4 plots beside it for sale and the corners locked (%s)" % [labels])
	check(ui._land_grid.get_child(4).get_child(0) is TextureRect, "your base has a picture")
	ui._pick_plot(Vector2i(-1, -1))
	check(ui._note.text == "You can only buy land next to land you own." and ui._chosen == ui.NO_PLOT, "a corner can't be bought yet")
	ui._pick_plot(north)
	check(ui._chosen == north and ui._plot_rings[north].visible and ui._buy_button.disabled and ui._buy_button.text == "You need 50 wood", "30 wood isn't enough (%s)" % ui._buy_button.text)
	check(ui._note.text.contains("you need 20 more"), "it says how much more you need (%s)" % ui._note.text)
	ui._buy_chosen()
	check(main.land.is_empty() and main.wood == 30 and ui._note.text.contains("you need 20 more"), "so nothing is bought")
	press(ui, KEY_ESCAPE)
	press(ui, KEY_ESCAPE)
	main.wood = 72
	sit_by_fire(main)
	press(ui, KEY_3)
	ui._pick_plot(north)
	check(ui._buy_button.text == "Buy the land to the north for 50 wood" and not ui._buy_button.disabled, "with 72 wood it can be bought (%s)" % ui._buy_button.text)
	var level: int = player.level
	var turn_before: int = main.turn
	ui._buy_button.pressed.emit()
	check(main.wood == 22 and main.land.has(north) and main.turn == turn_before, "the land to the north costs 50 wood, and no turn passes")
	check(main.map_rect() == Rect2i(0, -main.H, main.W, main.H * 2) and main.astar.region == main.map_rect(), "the base's map grows north (%s)" % main.map_rect())
	check(main._camera.limit_top == -main.H * main.TILE and main._camera.limit_bottom == main.H * main.TILE + main.HUD_H + main.BuildBar.HEIGHT, "the camera can go north now")
	check(main._minimap.visible and main._minimap.size == Vector2(main.W, main.H * 2) * main.BASE_MINIMAP_TILE and main._land_tex != null, "a base bigger than the screen gets a minimap")
	check(main.visible_cells.size() == main.W * main.H * 2 and main.visible_cells.has(Vector2i(3, -3)), "the new land is lit")
	var on_north: Array = main.enemies.filter(func(e): return Base.plot_of(e.grid_pos) == north)
	check(on_north.size() == Base.PLOT_ENEMIES and main.enemies.size() == Base.PLOT_ENEMIES, "%d enemies live on the new land (%d)" % [Base.PLOT_ENEMIES, on_north.size()])
	check(on_north.all(func(e): return e.stat_depth == level and main.floor_cells.has(e.grid_pos) and e.plot == north), "they're as strong as on depth %d, your level, and belong to that land" % level)
	var saved: Dictionary = Base.load_changes(main.base_save_path)
	check(saved.plots.get(north) == main.land[north] and saved.wood == 22 and saved.enemies.size() == Base.PLOT_ENEMIES, "the new land and its enemies are saved")
	labels = texts(ui._land_grid)
	check(labels.has("%d enemies" % Base.PLOT_ENEMIES) and labels.count("For sale\n100 wood") == 5 and ui._land_grid.get_child(1).get_child(0) is TextureRect, "the map shows the new land, and the next plots cost 100 wood (%s)" % [labels])
	check(ui._note.text == "You bought the land to the north for 50 wood, and you have 22 wood left. Watch out for the %d enemies there." % Base.PLOT_ENEMIES, "it says what you bought (%s)" % ui._note.text)
	check(main.log_lines.back() == "You bought the land to the north for 50 wood. Its enemies are as strong as on depth %d." % level, "the log says so too (%s)" % main.log_lines.back())
	main._refresh_hud()
	check(main._hud.text.contains("Enemies %d" % Base.PLOT_ENEMIES), "the bar counts the enemies on your land")
	press(ui, KEY_ESCAPE)
	press(ui, KEY_ESCAPE)
	check(not ui.visible and main.state == main.State.PLAYER_TURN, "back to playing")
	main.wood = 1000
	main._on_land_bought(Vector2i(1, 1))
	check(not main.land.has(Vector2i(1, 1)) and main.wood == 1000, "land that isn't next to yours isn't sold")
	main.wood = 22

	# Enemies on your land come after you anywhere on it.
	clear_enemies(main)
	var x := -1
	for cx in range(1, main.W - 1):
		if x < 0 and range(0, 3).all(func(y): return main.floor_cells.has(Vector2i(cx, y))):
			x = cx
	for y in [-2, -1]:
		main.base_props.erase(Vector2i(x, y))
		main.floor_cells[Vector2i(x, y)] = true
		main.astar.set_point_solid(Vector2i(x, y), false)
	var goblin := Enemy.new()
	goblin.setup(Enemy.KINDS[2], 1)
	goblin.plot = north
	main._add_enemy(goblin, Vector2i(x, -2))
	player.place(Vector2i(x, 2))
	for i in 3:
		press(main, KEY_SPACE)
	check(goblin.grid_pos == Vector2i(x, 1), "an enemy follows you off its land, into the middle of your base (%s)" % goblin.grid_pos)
	var summary: Dictionary = main._land_summary()
	check(summary.plots[north].enemies == 1 and summary.plots[Base.HOME].enemies == 0, "the campfire's map counts it with the land it came with")

	# Enemies are saved as hurt as they were. Back in your base, one that
	# stayed on its land is where it was, and one that followed you is back on
	# its own land.
	var elite := Enemy.new()
	elite.setup(Enemy.KINDS[4], 4)
	elite.make_elite()
	elite.plot = north
	var deep: Vector2i = main._free_spots(Base.inner_rect(north)).front()
	main._add_enemy(elite, deep)
	var elite_hp: int = elite.max_hp
	goblin.hp = 3
	player.place(main.stairs + Vector2i.LEFT)
	press(main, KEY_RIGHT)  # through the portal, which saves them
	check(main.depth == 1, "the portal still leads down")
	var saved_plots: Array = Base.load_changes(main.base_save_path).enemies.map(func(v): return v.plot)
	check(saved_plots == [north, north], "each enemy is saved with the land it came with (%s)" % [saved_plots])
	main.depth = 0
	main._new_floor()
	var back: Array = main.enemies.map(func(e): return [e.kind_name, e.stat_depth, e.elite, e.hp, e.plot])
	check(back == [["Orc", 4, true, elite_hp, north], ["Goblin", 1, false, 3, north]], "enemies on your land come back as hurt as they were (%s)" % [back])
	check(main.enemies[0].grid_pos == deep, "one that stayed on its land is where it was (%s)" % main.enemies[0].grid_pos)
	var home_again: Vector2i = main.enemies[1].grid_pos
	check(Base.inner_rect(north).has_point(home_again) and main.floor_cells.has(home_again), "one that followed you is back on its own land, far from where you appear (%s)" % home_again)
	var portal: Vector2i = main.stairs
	main.enemies[0].take_damage(main.enemies[0].hp)
	check(Base.load_changes(main.base_save_path).enemies.size() == 1 and not main.log_lines.has("The land to the north is safe now."), "a killed enemy is gone for good")
	main.enemies[0].place(Vector2i(x, 1))  # it followed you into the middle of your base
	main.enemies[0].take_damage(main.enemies[0].hp)
	check(main.enemies.is_empty() and Base.load_changes(main.base_save_path).enemies.is_empty(), "killed enemies are gone for good")
	check(main.stairs == portal and main.log_lines.has("The land to the north is safe now."), "clearing your land doesn't move the portal (%s)" % [main.log_lines])
	sit_by_fire(main)
	press(ui, KEY_3)
	ui._pick_plot(north)
	check(ui._note.text == "The land to the north is yours, and its enemies are all dead.", "the campfire says so (%s)" % ui._note.text)
	press(ui, KEY_ESCAPE)
	press(ui, KEY_ESCAPE)

	# Chopping and building on the new land is saved too.
	var tree := Vector2i(-1, -1)
	var stand := Vector2i(-1, -1)
	for c in main.base_props:
		for d in main.DIRS:
			if tree.x < 0 and Base.plot_of(c) == north and main.base_props[c] == "tree" and main.floor_cells.has(c + d) and Base.plot_of(c + d) == north:
				tree = c
				stand = c + d
	player.place(stand)
	player.pending_levels = 0  # the kills above may have levelled you up
	press(main, ARROW_KEYS[tree - stand])
	check(main.floor_cells.has(tree) and Base.load_changes(main.base_save_path).chopped.has(tree), "a tree chopped on the new land is saved (%s)" % tree)
	var spot := stand + (stand - tree)
	if not main.floor_cells.has(spot) or Base.plot_of(spot) != north:
		spot = tree
	check(main._build_at(spot) and Base.load_changes(main.base_save_path).built.has(spot), "a wall built on the new land is saved")
	main._build_at(spot)
	var rat := Enemy.new()
	rat.setup(Enemy.KINDS[0], 1)
	rat.plot = north
	main._add_enemy(rat, spot)
	check(not main._build_at(spot), "you can't build on an enemy")
	check(not main._build_at(Vector2i(-1, 5)) and not main._can_break(Vector2i(-1, 5)) and not main._can_break(Vector2i(x, -main.H - 1)), "or on land you don't own, or break into it")
	main.floor_cells.erase(Vector2i(x, -2))
	check(main._can_break(Vector2i(x, -2)), "a wall on your new land can break")
	main.floor_cells[Vector2i(x, -2)] = true
	main._save_base()  # as leaving through the portal does
	main._new_floor()
	check(not main.base_props.has(tree) and main.floor_cells.has(tree) and main.enemies.size() == 1, "the new land loads back as you left it")

	# Dying on your land.
	var orc := Enemy.new()
	orc.setup(Enemy.KINDS[4], 1)
	main._add_enemy(orc, main.enemies[0].grid_pos)
	main.enemies[0].free()
	main.enemies.remove_at(0)
	player.hp = 1
	player.revives = 0
	player.shield_turns = 0
	main._hit(orc, player, 5, "hit")
	check(main.state == main.State.DEAD and Stats.last_run(main.stats).begins_with("Died in your base at level %d, killed by an Orc." % player.level), "you can die in your base (%s)" % Stats.last_run(main.stats))
	check(main.log_lines.back().begins_with("You died in your base"), "and the log says where")
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp

	# Odd things in the save are skipped; all 8 plots make a 3 x 3 screen base.
	var f := FileAccess.open(main.base_save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 2, wood = 5, plots = {"0,-1": ["...."], "5,5": open_plot(), "0,0": open_plot(), "1,0": open_plot()},
		enemies = [{kind = "Bat", depth = 2, hp = 3, cell = [5, 5], plot = [1, 0]}, {kind = "Dragon", depth = 2, hp = 9, cell = [35, 5]},
			{kind = "Rat", depth = 2, hp = 3, cell = [-5, 5]}, {kind = "Rat", depth = 2, hp = 3, cell = [40, 8], plot = [0, -1]}, {kind = "Rat", depth = 2, hp = 3, cell = [35, 5]}]}))
	f.close()
	main._new_floor()
	var found: Array = main.enemies.map(func(e): return [e.kind_name, e.plot])
	check(main.land.keys() == [Vector2i(1, 0)] and found == [["Rat", Vector2i(1, 0)], ["Bat", Vector2i(1, 0)]], "odd plots and enemies in the save are skipped (%s, %s)" % [main.land.keys(), found])
	check(main.enemies[0].grid_pos == Vector2i(35, 5) and Base.inner_rect(Vector2i(1, 0)).has_point(main.enemies[1].grid_pos), "an enemy saved without its land belongs to the land it's on, and one in the middle of your base goes back to its own")
	var forest := []  # all trees but one open tile
	for y in Base.PLOT.y:
		forest.append("T".repeat(Base.PLOT.x))
	forest[5] = "TTTTT." + "T".repeat(Base.PLOT.x - 6)
	f = FileAccess.open(main.base_save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 2, plots = {"1,0": forest},
		enemies = [{kind = "Rat", depth = 1, hp = 3, cell = [5, 5], plot = [1, 0]}, {kind = "Orc", depth = 1, hp = 9, cell = [35, 5], plot = [1, 0]}]}))
	f.close()
	main._new_floor()
	check(main.enemies.size() == 1 and main.enemies[0].kind_name == "Orc" and main.enemies[0].grid_pos == Vector2i(35, 5), "one that stayed on its land keeps its spot before the ones that wandered off are put back (%s)" % [main.enemies.map(func(e): return e.kind_name)])
	var full := {}
	for p in Base.PLOT_NAMES:
		full["%d,%d" % [p.x, p.y]] = open_plot()
	f = FileAccess.open(main.base_save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 2, wood = 5, plots = full}))
	f.close()
	main._new_floor()
	check(main.map_rect() == Rect2i(-main.W, -main.H, main.W * 3, main.H * 3) and main._camera.limit_left == -main.W * main.TILE, "with all 8 plots your base is 3 x 3 screens (%s)" % main.map_rect())
	sit_by_fire(main)
	press(ui, KEY_3)
	check(ui._buy_button.text == "You own all the land" and ui._buy_button.disabled and texts(ui._land_grid).count("Locked") == 0, "and there's no more land to buy")
	press(ui, KEY_ESCAPE)
	press(ui, KEY_ESCAPE)

	# Tiles left and above your base's corner are real tiles now: no shop,
	# well or light hook hides at (-1, -1).
	check(main.shop == main.NOWHERE and main.well == main.NOWHERE and main.hook == main.NOWHERE, "there's no shop, well or light hook in your base")
	player.place(Vector2i(0, -1))
	press(main, KEY_LEFT)
	check(player.grid_pos == Vector2i(-1, -1) and main.state == main.State.PLAYER_TURN and main.depth == 0 and not main._shop_ui.visible and not main._well_ui.visible,
		"the north-west land's corner tile is just ground, with no hidden shop (%s)" % [player.grid_pos])
	var near_you := Enemy.new()
	near_you.setup(Enemy.KINDS[0], 1)
	main._add_enemy(near_you, Vector2i(1, -1))
	var far_west := Enemy.new()
	far_west.setup(Enemy.KINDS[0], 1)
	main._add_enemy(far_west, Vector2i(-6, -2))
	check(main._nearest_enemy(3, Vector2i(-5, -2)) == far_west and main._nearest_enemy(3) == near_you, "chain lightning finds the nearest enemy on the west side of your land too")
	clear_enemies(main)

	DirAccess.remove_absolute(main.base_save_path)
	main._new_floor()
	check(main.land.is_empty() and main.enemies.is_empty(), "back to a base with no land")


## A depth 1 Goblin at `cell`, as if it came with your base's own land, so it
## isn't saved with the base.
func add_goblin(main, cell: Vector2i):
	var goblin := Enemy.new()
	goblin.setup(Enemy.KINDS[2], 1)
	main._add_enemy(goblin, cell)
	return goblin


## Building in your base: the build bar, what each thing does and costs,
## soil, moving the portal and where you appear, rocks and ore, materials
## from the dungeon (carried until a light hook takes them home, lost if you
## die), and saving it all.
func check_building_rules(main) -> void:
	var player = main.player
	var bar = main._build_bar
	DirAccess.remove_absolute(main.base_save_path)
	main.state = main.State.PLAYER_TURN
	main.depth = 0
	main.return_depth = 0
	main.carried.clear()
	player.pending_levels = 0
	var xp_to_next: int = player.xp_to_next
	player.xp_to_next = 1000000  # no level-up screens in the way
	player.revives = 0
	player.shield_turns = 0
	player.poison_turns = 0
	player.equip({})
	player.hp = player.max_hp
	main._new_floor()
	var start := Base.layout_cell("@")
	var portal := Base.layout_cell("O")
	var row := 10  # open ground from x = 1 to 29 in LAYOUT
	check(Base.LAYOUT[row].substr(1) == ".".repeat(main.W - 1), "row %d of LAYOUT is open ground, for these checks" % row)
	check(main.spawn_point == start and player.grid_pos == start and main.stairs == portal, "you appear on the @ in LAYOUT, and the portal is on its O")
	check(bar.visible and bar.kind == "wall" and bar.tier == "wood", "your base has the build bar, with wooden walls picked")
	check(bar._kind_buttons.keys() == Builds.KINDS.keys() and bar._tier_buttons.keys() == Builds.TIERS, "it has every buildable and the 4 materials")
	check(bar._kind_buttons.values().all(func(b): return b.focus_mode == Control.FOCUS_NONE), "its buttons don't take the arrow keys")
	for b in bar._kind_buttons.values() + bar._tier_buttons.values():
		var was: bool = b.button_pressed
		b.set_pressed_no_signal(false)
		var unpicked: Vector2 = b.get_minimum_size()
		b.set_pressed_no_signal(true)
		check(b.get_minimum_size() == unpicked, "a picked %s button needs no more room, so its name isn't cut off" % b.text)
		b.set_pressed_no_signal(was)
	check(main._map_bottom() == 720 - main.HUD_H - main.BuildBar.HEIGHT and main._camera.limit_bottom == main.H * main.TILE + main.HUD_H + main.BuildBar.HEIGHT, "the camera can show the bottom row above the build bar")
	check(main.materials == {stone = 0, steel = 0, obsidian = 0}, "a new base has no materials")
	main._build_hover = start
	main._off_map()
	check(main._build_hover == main.NOWHERE, "no build outline while the mouse is on the bars")
	check(Builds.list({stone = 1, steel = 2, obsidian = 3}) == "1 stone, 2 steel and 3 obsidian" and Builds.verb("wall", "obsidian") == "build an obsidian wall", "materials and things to build are named right")

	# Picking on the bar: what it is and what it costs goes in the log.
	bar._kind_buttons.campfire.pressed.emit()
	check(bar.kind == "campfire" and bar._kind_buttons.campfire.button_pressed and not bar._kind_buttons.wall.button_pressed, "a click on the bar picks what to build")
	check(main.log_lines.back() == "Campfire (10 wood): another campfire to sit by (20 HP).", "the log says what it is and what it costs (%s)" % main.log_lines.back())
	check(bar._tier_buttons.values().all(func(b): return b.disabled), "a campfire is always made of wood")
	bar.pick_tier("stone")
	check(bar.tier == "wood", "so no material can be picked for it")
	bar._kind_buttons.gate.pressed.emit()
	bar._tier_buttons.steel.pressed.emit()
	check(bar.kind == "gate" and bar.tier == "steel" and bar._tier_buttons.steel.button_pressed and not bar._tier_buttons.steel.disabled, "then a steel gate")
	check(main.log_lines.back() == "Steel gate (2 steel): you walk through it, enemies can't (80 HP).", "the log says what that is (%s)" % main.log_lines.back())
	check(Builds.describe("spikes", "obsidian") == "Obsidian spikes (2 obsidian): hurt enemies that step on them (12 damage). You can walk on them.", "spikes say how much they hurt")
	main.wood = 12
	main.materials = {stone = 3, steel = 0, obsidian = 1}
	main._refresh_hud()
	check(bar._tier_buttons.wood.text == "Wood 12" and bar._tier_buttons.stone.text == "Stone 3" and bar._tier_buttons.steel.text == "Steel 0", "the bar shows how much of each material you have")
	check(main._hud.text.begins_with("Your base   Wood 12   Stone 3   Obsidian 1   HP"), "and so does the bottom bar (%s)" % main._hud.text.get_slice("\n", 0))

	# Things cost their material, and give all of it back when taken down.
	# No turn passes.
	var turn_before: int = main.turn
	bar.pick_kind("wall")
	bar.pick_tier("stone")
	var a := Vector2i(12, row)
	var b := Vector2i(13, row)
	check(main._build_at(a) and main.built[a] == {kind = "wall", tier = "stone"} and not main.floor_cells.has(a) and main.astar.is_point_solid(a), "a click builds a stone wall")
	check(main.materials.stone == 2 and main.wood == 12, "for 1 stone")
	bar.pick_tier("steel")
	check(not main._can_afford() and not main._build_at(b) and main.floor_cells.has(b) and not main.built.has(b), "no steel, no steel wall")
	check(main.log_lines.back() == "You need 1 steel to build a steel wall. You have 0.", "the log says what's missing (%s)" % main.log_lines.back())
	bar.pick_tier("obsidian")
	check(main._build_at(b) and main.built[b].tier == "obsidian" and main.materials.obsidian == 0, "an obsidian wall takes your last obsidian")
	check(main._build_action(a) == "remove" and main._build_at(a) and main.floor_cells.has(a) and not main.built.has(a) and main.materials.stone == 3, "a click on a wall takes it down and gives its stone back, whatever is picked")
	check(main._take_down_at(b) and main.materials.obsidian == 1 and main.floor_cells.has(b) and not main.astar.is_point_solid(b), "so does a right click")
	check(not main._take_down_at(b) and not main.built.has(b), "a right click never builds")
	check(main.turn == turn_before, "building doesn't use a turn")
	main.coins[b] = 1
	main.loot[a] = {stone = 1}
	check(main._build_action(b) == "" and main._build_action(a) == "", "nothing goes on coins or materials lying on the ground")
	main.coins.clear()
	main.loot.clear()

	# Walls stop arrows. Barricades stop walking, but arrows fly over them.
	main.wood = 100
	main.materials = {stone = 10, steel = 10, obsidian = 10}
	player.place(Vector2i(3, row))
	var goblin = add_goblin(main, Vector2i(8, row))
	var mid := Vector2i(5, row)
	bar.pick_kind("barricade")
	bar.pick_tier("stone")
	check(main._build_at(mid) and not main.floor_cells.has(mid) and main.astar.is_point_solid(mid), "a stone barricade blocks walking")
	check(main._line_of_sight(player.grid_pos, goblin.grid_pos) and main._clear_line(goblin.grid_pos, player.grid_pos), "but arrows fly over it, both ways")
	player.equip(card("bow"))
	check(main._can_shoot(goblin), "so your bow can shoot over it")
	main._build_at(mid)
	bar.pick_kind("wall")
	main._build_at(mid)
	check(main.built[mid] == {kind = "wall", tier = "stone"} and not main._line_of_sight(player.grid_pos, goblin.grid_pos) and not main._clear_line(goblin.grid_pos, player.grid_pos) and not main._can_shoot(goblin), "a wall stops arrows")
	player.equip({})
	clear_enemies(main)
	main._build_at(mid)
	bar.pick_kind("barricade")
	main._build_at(mid)
	player.place(Vector2i(4, row))
	press(main, KEY_RIGHT)
	check(player.grid_pos == Vector2i(4, row), "you can't walk through a barricade")
	main._build_at(mid)

	# Gates: you walk through them, enemies can't.
	bar.pick_kind("gate")
	bar.pick_tier("wood")
	var gate := mid
	var wood_before: int = main.wood
	check(main._build_at(gate) and main.floor_cells.has(gate) and main.astar.is_point_solid(gate) and main.wood == wood_before - 2, "a wooden gate costs 2 wood, and enemies can't walk through it")
	check(not main._free_spots(Rect2i(gate, Vector2i.ONE)).has(gate), "no enemy is put on a gate")
	press(main, KEY_RIGHT)
	check(player.grid_pos == gate, "you walk into your gate")
	var guard = add_goblin(main, Vector2i(9, row))
	for i in 8:
		if main._dist(guard.grid_pos, gate) == 1:
			break
		press(main, KEY_SPACE)
	check(guard.grid_pos != gate and main._dist(guard.grid_pos, gate) == 1, "an enemy can't come into the gate, but comes right up to it (%s)" % guard.grid_pos)
	press(main, KEY_SPACE)
	check(main.log_lines.any(func(l): return l.begins_with("Goblin hit You")), "and hits you there (%s)" % [main.log_lines])
	clear_enemies(main)

	# Spikes hurt enemies that step on them, but not you.
	bar.pick_kind("spikes")
	var spikes := Vector2i(17, row)
	check(main._build_at(spikes) and main.floor_cells.has(spikes) and not main.astar.is_point_solid(spikes) and main.wood == wood_before - 4, "wooden spikes cost 2 wood, and can be walked on")
	player.place(Vector2i(14, row))
	var walker = add_goblin(main, Vector2i(19, row))
	press(main, KEY_SPACE)
	press(main, KEY_SPACE)
	check(walker.grid_pos == spikes and walker.hp == walker.max_hp - Builds.SPIKE_DAMAGE.wood, "an enemy stepping on wooden spikes takes %d damage (%d of %d HP)" % [Builds.SPIKE_DAMAGE.wood, walker.hp, walker.max_hp])
	check(main.log_lines.has("Goblin steps on the wooden spikes for 2."), "the log says so (%s)" % [main.log_lines])
	bar.pick_tier("obsidian")
	var sharp := Vector2i(16, row)
	main._build_at(sharp)
	press(main, KEY_SPACE)
	check(not main.enemies.has(walker) and main.log_lines.has("Goblin steps on the obsidian spikes for 12."), "obsidian spikes kill it (%s)" % [main.log_lines])
	var hp_before: int = player.hp
	press(main, KEY_RIGHT)
	press(main, KEY_RIGHT)
	check(player.grid_pos == sharp and player.hp >= hp_before, "you walk over your spikes unhurt")

	# A campfire you build works like the first one, and comes down again.
	bar.pick_kind("campfire")
	var fire := Vector2i(20, row)
	wood_before = main.wood
	check(main._build_at(fire) and main.base_props.get(fire) == "campfire" and not main.floor_cells.has(fire) and main.wood == wood_before - 10, "a campfire costs 10 wood")
	player.place(fire + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.state == main.State.CAMPFIRE and main._campfire_ui.visible, "walking into it sits you by it")
	main._campfire_ui._close()
	check(main.state == main.State.PLAYER_TURN and main._build_at(fire) and not main.base_props.has(fire) and main.floor_cells.has(fire) and main.wood == wood_before, "taking it down gives the wood back")
	var first_fire := Vector2i(Base.LAYOUT[11].find("f"), 11)
	check(main.base_props.get(first_fire) == "campfire" and main._build_action(first_fire) == "" and not main._build_at(first_fire), "the first campfire stays")

	# Soil turns water into ground, and back again.
	bar.pick_kind("soil")
	var pond := Vector2i(Base.LAYOUT[12].find("~"), 12)
	wood_before = main.wood
	check(main._build_action(fire) == "", "soil only goes on water")
	check(main._build_at(pond) and main.floor_cells.has(pond) and not main.base_props.has(pond) and not main.astar.is_point_solid(pond) and main.wood == wood_before - 2, "soil turns water into ground for 2 wood")
	check(main._build_action(pond) == "remove", "with Soil picked, a click on it turns it back into water")
	bar.pick_kind("wall")
	check(main._build_action(pond) == "build", "it's ground, so a wall can go on it")
	bar.pick_kind("soil")
	main._build_at(pond)
	check(main.base_props.get(pond) == "water" and not main.floor_cells.has(pond) and main.wood == wood_before, "back to water, with the wood back")
	main._build_at(pond)

	# Moving the spot you appear on, and the portal.
	bar.pick_kind("spawn")
	var spot := Vector2i(22, row)
	wood_before = main.wood
	check(main._build_action(portal) == "" and main._build_action(start) == "" and main._build_action(pond + Vector2i.RIGHT) == "", "not onto the portal, where it is already, or water")
	check(main._build_at(spot) and main.spawn_point == spot and main.wood == wood_before - 10, "moving where you appear costs 10 wood")
	check(main.log_lines.back() == "You'll appear here when you come home.", "the log says so")
	bar.pick_kind("portal")
	var gateway := Vector2i(26, row)
	check(main._build_action(spot) == "", "the portal can't go where you appear")
	check(main._build_at(gateway) and main.stairs == gateway and main.wood == wood_before - 20 and main.log_lines.back() == "The portal moves here.", "moving the portal costs 10 wood")
	bar.pick_kind("wall")
	check(main._build_action(spot) == "" and main._build_action(gateway) == "", "nothing can be built on the new spots")
	check(main._build_action(start) == "build" and main._build_action(portal) == "build", "the old ones are open ground now")

	# All of it is saved, and loads back.
	var saved: Dictionary = Base.load_changes(main.base_save_path)
	check(saved.spawn == spot and saved.portal == gateway and saved.filled == [pond], "the new spots and the soil are saved (%s, %s, %s)" % [saved.spawn, saved.portal, saved.filled])
	check(saved.built == main.built and saved.materials == main.materials and saved.wood == main.wood, "and what you built, and your materials (%s)" % [saved.built])
	var built_before: Dictionary = main.built.duplicate(true)
	main._new_floor()
	check(player.grid_pos == spot and main.stairs == gateway and main.floor_cells.has(pond) and not main.base_props.has(pond), "back home you appear on the new spot, with the portal and the soil where you left them")
	check(main.built == built_before and main.astar.is_point_solid(gate) and main.floor_cells.has(gate) and main.floor_cells.has(spikes), "and what you built (%s)" % [main.built])
	player.place(gateway + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.depth == 1 and not bar.visible, "the moved portal leads down, and the build bar stays home")

	# The dungeon: deeper floors drop better materials, and bosses always drop obsidian.
	var found := {1: {}, 5: {}, 10: {}}
	for d in found:
		for i in 2000:
			var drop: Dictionary = Builds.roll_drop(d)
			for m in drop:
				found[d][m] = found[d].get(m, 0) + drop[m]
	check(found[1].size() == 1 and found[1].get("stone", 0) > 400 and found[1].get("stone", 0) < 600, "on depth 1 a quarter of the enemies drop stone (%s of 2000)" % [found[1]])
	check(found[5].has("steel") and not found[5].has("obsidian") and found[5].stone > found[5].steel, "steel from depth 5 (%s)" % [found[5]])
	check(found[10].has("obsidian") and found[10].steel > found[10].obsidian, "obsidian from depth 10 (%s)" % [found[10]])
	clear_enemies(main)
	var cow := Cow.new()
	cow.setup_boss(5)
	var lair: Vector2i = main.floor_cells.keys().filter(func(c): return c != player.grid_pos)[0]
	main._add_enemy(cow, lair)
	cow.take_damage(cow.hp)
	check(main.loot.get(lair) == {obsidian = Builds.BOSS_OBSIDIAN}, "a boss drops %d obsidian (%s)" % [Builds.BOSS_OBSIDIAN, main.loot.get(lair)])
	main.loot.clear()

	# What you pick up in the dungeon you carry: it's lost if you die.
	var here: Vector2i = player.grid_pos
	var dir := Vector2i.ZERO
	for d in main.DIRS:
		if dir == Vector2i.ZERO and main.floor_cells.has(here + d) and here + d != main.stairs:
			dir = d
	var home_materials: Dictionary = Base.load_changes(main.base_save_path).materials
	main.loot[here + dir] = {stone = 2, steel = 1}
	main._carry_hint = false
	press(main, ARROW_KEYS[dir])
	check(main.carried == {stone = 2, steel = 1} and main.loot.is_empty(), "you pick up materials by walking over them (%s)" % [main.carried])
	check(main.log_lines.back() == "You pick up 2 stone and 1 steel. Take a light hook home to keep it: if you die first, it's lost.", "the log says to take them home (%s)" % main.log_lines.back())
	check(main._hud.text.get_slice("\n", 0).ends_with("Carrying 2 stone and 1 steel"), "the bar says what you carry (%s)" % main._hud.text.get_slice("\n", 0))
	player.revives = 1
	player.take_damage(player.hp)
	check(main.state == main.State.PLAYER_TURN and main.carried == {stone = 2, steel = 1}, "Phoenix Heart keeps what you carry")
	player.take_damage(player.hp)
	check(main.state == main.State.DEAD and main.carried.is_empty() and main.log_lines.has("You lost the 2 stone and 1 steel you were carrying."), "dying loses what you carry (%s)" % [main.log_lines])
	check(Base.load_changes(main.base_save_path).materials == home_materials, "it never reached your base")
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp

	# At home, what you pick up goes straight into your base.
	main.depth = 0
	main._new_floor()
	var obsidian: int = main.materials.obsidian
	main.loot[spot + Vector2i.LEFT] = {obsidian = 2}
	press(main, KEY_LEFT)
	check(main.materials.obsidian == obsidian + 2 and main.carried.is_empty() and Base.load_changes(main.base_save_path).materials.obsidian == obsidian + 2, "at home, what you pick up is yours right away")

	# Break Wall smashes what you built, and what it was made of is lost.
	if player.find_skill("break_wall").is_empty():
		player.skills.clear()
		main._gain_card(card("break_wall"))
	bar.pick_kind("barricade")
	bar.pick_tier("steel")
	main.materials.steel = 1
	var target := Vector2i(10, row)
	main._build_at(target)
	player.place(target + Vector2i.LEFT)
	main.breaking = true
	check(main._can_break(target) and main._aim_break_wall(KEY_RIGHT) and main.floor_cells.has(target) and not main.built.has(target) and main.materials.steel == 0, "Break Wall smashes a steel barricade, and the steel is lost")
	check(not Base.load_changes(main.base_save_path).built.has(target), "and it's saved that way")

	# Rocks and ore on your land: walk into them for stone and steel. An enemy
	# saved right where you appear goes back onto its land, out of your way.
	var rows := open_plot()
	rows[5] = "R....I" + ".".repeat(Base.PLOT.x - 6)
	var east := Vector2i(1, 0)
	var corner := Base.plot_rect(east).position
	var f := FileAccess.open(main.base_save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 3, plots = {"1,0": rows}, spawn = [corner.x + 7, 9],
		enemies = [{kind = "Rat", depth = 1, hp = 3, cell = [corner.x + 8, 9], plot = [1, 0]}]}))
	f.close()
	main._new_floor()
	check(player.grid_pos == Vector2i(corner.x + 7, 9), "you appear where you moved the spot to, on the land to the east")
	check(main.enemies.size() == 1 and Base.inner_rect(east).has_point(main.enemies[0].grid_pos) and main._dist(main.enemies[0].grid_pos, player.grid_pos) > main.aggro_range(),
		"an enemy that was right there is back on its land, too far off to notice you (%s)" % [main.enemies.map(func(e): return e.grid_pos)])
	clear_enemies(main)
	var rock := corner + Vector2i(0, 5)
	var ore := corner + Vector2i(5, 5)
	check(main.base_props.get(rock) == "rock" and main.base_props.get(ore) == "ore" and main.astar.is_point_solid(rock), "rocks and ore stand in your way")
	player.place(rock + Vector2i.DOWN)
	press(main, KEY_UP)
	check(not main.base_props.has(rock) and main.floor_cells.has(rock) and main.materials.stone == Base.STONE_PER_ROCK and main.log_lines.back() == "You break the rock. +2 stone.", "walking into a rock breaks it for 2 stone (%s)" % main.log_lines.back())
	player.place(ore + Vector2i.DOWN)
	press(main, KEY_UP)
	check(not main.base_props.has(ore) and main.materials.steel == Base.STEEL_PER_ORE and main.log_lines.back() == "You mine the ore. +2 steel.", "walking into ore mines it for 2 steel (%s)" % main.log_lines.back())
	check(Base.load_changes(main.base_save_path).chopped == [rock, ore], "both are saved as gone")
	main._new_floor()
	check(main.floor_cells.has(rock) and main.floor_cells.has(ore) and main.materials == {stone = 2, steel = 2, obsidian = 0}, "and stay gone")

	# Odd things in the save are skipped.
	f = FileAccess.open(main.base_save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 3, spawn = [Base.LAYOUT[12].find("~"), 12], portal = "here", materials = {stone = -4, steel = "lots", obsidian = 2.0},
		built = [{cell = [12, row], kind = "wall", tier = "gold"}, {cell = [13, row], kind = "tower", tier = "wood"}, {cell = [14, row], kind = "spawn"},
			{cell = [15, row], kind = "gate", tier = "steel"}, {cell = [pond.x, pond.y], kind = "wall", tier = "stone"}, {cell = [start.x, start.y], kind = "wall", tier = "wood"},
			{cell = [-5, 5], kind = "wall", tier = "wood"}, "wall", {cell = [16, row], kind = "campfire", tier = "obsidian"}]}))
	f.close()
	main._new_floor()
	check(main.built == {Vector2i(15, row): {kind = "gate", tier = "steel"}, Vector2i(16, row): {kind = "campfire", tier = ""}}, "only the steel gate and the campfire load: no gold walls, towers, walls on water, where you appear or off your land (%s)" % [main.built])
	check(main.spawn_point == start and player.grid_pos == start and main.stairs == portal and main.floor_cells.has(start), "a spot you appear on in the water doesn't count (%s)" % main.spawn_point)
	check(main.materials == {stone = 0, steel = 0, obsidian = 2}, "odd amounts of materials are skipped (%s)" % [main.materials])

	DirAccess.remove_absolute(main.base_save_path)
	main._new_floor()
	check(main.built.is_empty() and main.materials == {stone = 0, steel = 0, obsidian = 0} and main.spawn_point == start, "back to a new base")
	bar.pick_kind("wall")
	bar.pick_tier("wood")
	player.xp_to_next = xp_to_next
	main.wood = 0


## A depth 1 Goblin raider at `cell`, as if a raid brought it.
func add_raider(main, cell: Vector2i):
	var raider = add_goblin(main, cell)
	raider.raider = true
	raider.plot = main.NOWHERE
	return raider


## Kills every raider, as if you did, then that turn ends.
func kill_raiders(main) -> void:
	for e in main.enemies.duplicate():
		if e.raider:
			e.take_damage(e.hp)
	main._refresh_hud()


## The first line of the bar at the bottom.
func hud_line(main) -> String:
	return main._hud.text.get_slice("\n", 0)


## How many materials a "Wave 2 beaten! +10 coins and 3 stone and 1 steel."
## line gave.
func prize_count(line: String) -> int:
	var n := 0
	for word in line.get_slice(" coins and ", 1).get_slice(". ", 0).split(" "):
		if word.is_valid_int():
			n += int(word)
	return n


## True if the raiders' map of the base (where they can go, and what each
## tile costs them) is up to date with what's on it.
func raid_map_ok(main) -> bool:
	var area: Rect2i = main.map_rect().grow(1)
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var c := Vector2i(x, y)
			var cost: float = main._raid_cost(c)
			if main._raid_astar.is_point_solid(c) != (cost == 0.0):
				return false
			if cost > 0.0 and main._raid_astar.get_point_weight_scale(c) != cost:
				return false
	return true


## Raids: a totem you build calls one, and they never start on their own.
## Raiders come in from just outside your land, wave after wave, straight at
## you, and break the walls in their way. Beating a wave pays, the last one
## patches your walls up, and dying in a raid ends the run.
func check_raid_rules(main) -> void:
	var player = main.player
	var bar = main._build_bar
	DirAccess.remove_absolute(main.base_save_path)
	main.state = main.State.PLAYER_TURN
	main.depth = 0
	main.return_depth = 0
	player.pending_levels = 0
	var xp_to_next: int = player.xp_to_next
	player.xp_to_next = 1000000  # no level-up screens in the way
	var thorns: int = player.thorns
	player.thorns = 0  # raiders only die when these checks say
	player.revives = 0
	player.poison_turns = 0
	player.equip({})
	player.hp = player.max_hp
	main._new_floor()
	clear_enemies(main)
	var row := 10  # open ground from x = 1 to 29 in LAYOUT
	main.wood = 100
	main.materials = {stone = 20, steel = 20, obsidian = 20}

	# Raiders come in on the ring of tiles just outside your land.
	var ring: Dictionary = Raids.ring({}, main.map_rect())
	check(ring.size() == 2 * (main.W + 2) + 2 * main.H, "the ring is the tiles just outside your base (%d)" % ring.size())
	check(ring.has(Vector2i(-1, -1)) and ring.has(Vector2i(main.W, main.H)) and ring.has(Vector2i(5, -1)) and not ring.has(Vector2i.ZERO) and not ring.has(Vector2i(-2, 5)), "corners and all, but not your land, nor further out")
	var with_east: Dictionary = Raids.ring({Vector2i(1, 0): open_plot()}, Rect2i(0, 0, 2 * main.W, main.H))
	check(with_east.has(Vector2i(2 * main.W, 5)) and with_east.has(Vector2i(40, -1)) and not with_east.has(Vector2i(main.W, 5)), "it goes round land you bought")
	var all_land := {}
	for p in Base.PLOT_NAMES:
		all_land[p] = open_plot()
	var outside: Dictionary = Raids.ring(all_land, Rect2i(-main.W, -main.H, 3 * main.W, 3 * main.H))
	check(outside.size() == 2 * (3 * main.W + 2) + 2 * 3 * main.H and outside.has(Vector2i(-main.W - 1, -main.H - 1)) and not outside.has(Vector2i(main.W, -1)), "with all 9 pieces of land, they come from outside its edge (%d)" % outside.size())

	# What raiders break, and how much it takes.
	check(Builds.max_hp("wall", "wood") == 20 and Builds.max_hp("wall", "obsidian") == 160 and Builds.max_hp("gate", "steel") == 80 and Builds.max_hp("barricade", "stone") == 20, "walls and gates have 20, 40, 80 and 160 HP by material, barricades half")
	check(Builds.max_hp("totem", "") == 20 and Builds.max_hp("campfire", "") == 20 and Builds.max_hp("spikes", "obsidian") == 0, "totems and campfires you build have 20, and raiders walk over spikes")
	var house_wall := Vector2i(Base.LAYOUT[2].find("#"), 2)
	check(main._breakable(house_wall) and main._wall_max_hp(house_wall) == 20 and main._wall_name(house_wall) == "wooden wall", "the base's own walls are wooden walls to raiders")
	var first_fire := Vector2i(Base.LAYOUT[11].find("f"), 11)
	var a_tree := Vector2i(Base.LAYOUT[0].find("T"), 0)
	check(not main._breakable(first_fire) and not main._breakable(a_tree) and not main._breakable(Vector2i(5, row)), "but not the first campfire, trees or open ground")

	# The totem: 10 wood, and raids only ever start from it.
	check(bar._kind_buttons.has("totem") and Builds.describe("totem", "wood") == "Totem (10 wood): walk into it to call a raid on your base (20 HP).", "the totem is on the build bar (%s)" % Builds.describe("totem", "wood"))
	bar.pick_kind("totem")
	var totem := Vector2i(15, row)
	check(main._build_at(totem) and main.built[totem] == {kind = "totem", tier = ""} and not main.floor_cells.has(totem) and main.astar.is_point_solid(totem) and main.wood == 90, "a totem costs 10 wood and stands in the way")
	check(main._land_color(totem) == Builds.COLORS.wood and main._land_summary().plots[Base.HOME].picture != null, "it's on the campfire's map of your land")
	player.place(totem + Vector2i.LEFT)
	for i in 30:
		press(main, KEY_SPACE)
	check(main.raid_wave == 0 and main.enemies.is_empty(), "raids never start on their own")
	var turn_before: int = main.turn
	press(main, KEY_RIGHT)
	check(main.raid_wave == 0 and main.log_lines.back().begins_with("Walk into the totem again to call a raid: 3 waves"), "walking into the totem once says what it does (%s)" % main.log_lines.back())
	press(main, KEY_SPACE)
	press(main, KEY_RIGHT)
	check(main.raid_wave == 0, "after a turn in between, it asks again")
	turn_before = main.turn
	player.shield_turns = 1000  # nothing hurts you while these checks run
	press(main, KEY_RIGHT)
	check(main.raid_wave == 1 and main.turn == turn_before and main.raid_strength == player.level, "walking into it again calls a raid, with no turn used")
	var raiders: Array = main.enemies.filter(func(e): return e.raider)
	check(raiders.size() == Raids.wave_size(1, 0) and raiders.all(func(e): return Base.tile(e.grid_pos, main.land) == "" and main._raid_ring.has(e.grid_pos)), "wave 1 is %d raiders, just outside your land (%s)" % [Raids.wave_size(1, 0), raiders.map(func(e): return e.grid_pos)])
	main._update_fov()  # as after a turn: they show outside your land too
	check(raiders.all(func(e): return main._dist(e.grid_pos, player.grid_pos) >= Raids.SPAWN_DIST and e.stat_depth == player.level and e.visible), "far from you, as strong as on the depth of your level, and shown")
	check(main.log_lines.back() == "The totem roars! Wave 1 of 3: 3 raiders are coming from outside your land.", "the log says so (%s)" % main.log_lines.back())
	check(hud_line(main).contains("   Raid: wave 1/3, 3 left"), "and the bar (%s)" % hud_line(main))
	press(main, KEY_RIGHT)
	check(main.log_lines.back() == "The raid is already on." and main.enemies.size() == Raids.wave_size(1, 0), "the totem calls one raid at a time")
	main._save_base()
	check(Base.load_changes(main.base_save_path).enemies.is_empty(), "raiders aren't saved with your base")
	var stood: Vector2i = player.grid_pos
	var strength: int = main.raid_strength
	player.place(Vector2i(1, row))  # by the west edge, where lots of the ring is close
	main.raid_strength = 20
	var more := []
	for i in 10:
		var had: int = main.enemies.size()
		main._spawn_wave()
		more.append_array(main.enemies.slice(had))
	check(more.size() == 10 * Raids.wave_size(1, 0) and more.all(func(e): return main._dist(e.grid_pos, player.grid_pos) >= Raids.SPAWN_DIST), "they come in at least %d steps away, even when you're by the edge" % Raids.SPAWN_DIST)
	check(more.any(func(e): return e.elite), "and from level 9 some are elites")
	for e in more:
		main.enemies.erase(e)
		e.free()
	player.place(stood)
	main.raid_strength = strength

	# They know where you are, and come straight at you.
	var far := 0
	for e in raiders:
		far += main._dist(e.grid_pos, player.grid_pos)
	for i in 6:
		press(main, KEY_SPACE)
	var near := 0
	for e in raiders:
		near += main._dist(e.grid_pos, player.grid_pos)
	check(near < far - 6, "raiders come straight at you from far away (%d steps to go, from %d)" % [near, far])
	for i in 40:
		if raiders.all(func(e): return Base.tile(e.grid_pos, main.land) != ""):
			break
		press(main, KEY_SPACE)
	check(raiders.all(func(e): return Base.tile(e.grid_pos, main.land) != ""), "and come onto your land (%s)" % [raiders.map(func(e): return e.grid_pos)])

	# No campfire and no portal in a raid, and building takes a turn.
	var fire := first_fire
	var portal: Vector2i = main.stairs
	for e in main.enemies:  # none in the way of these checks
		if e.grid_pos in [fire + Vector2i.LEFT, portal, portal + Vector2i.LEFT]:
			e.place(Vector2i(main.W, row))
	player.place(fire + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.state == main.State.PLAYER_TURN and not main._campfire_ui.visible and main.log_lines.back() == "No time to sit by the fire: it's a raid!", "no sitting by the fire in a raid")
	player.place(portal + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.depth == 0 and player.grid_pos == portal + Vector2i.LEFT and main.log_lines.back() == "The portal won't open during a raid.", "and no going down the portal")
	bar.pick_kind("wall")
	bar.pick_tier("wood")
	var spot := Vector2i(26, 12)
	turn_before = main.turn
	check(main._build_at(spot) and main.turn == turn_before + 1, "building takes a turn in a raid")
	check(raid_map_ok(main), "and raiders know about it")
	check(main._build_at(spot) and main.turn == turn_before + 2 and main.floor_cells.has(spot), "and so does taking it down")

	# A raider killed outside your land drops nothing there: it's yours.
	var out_there = add_raider(main, Vector2i(-1, row))
	out_there.make_elite()  # always a coin
	var coins: int = player.coins
	out_there.take_damage(out_there.hp)
	check(player.coins == coins + 1 and not main.coins.has(Vector2i(-1, row)) and not main.loot.has(Vector2i(-1, row)), "a raider killed outside your land drops its coin straight to you")
	var had_stock: int = main.materials.values().reduce(func(a, b): return a + b)
	for i in 100:  # until one drops something
		out_there = add_raider(main, Vector2i(-1, row))
		out_there.take_damage(out_there.hp)
		if main.materials.values().reduce(func(a, b): return a + b) > had_stock or main.loot.has(Vector2i(-1, row)):
			break
	check(main.materials.values().reduce(func(a, b): return a + b) > had_stock and not main.loot.has(Vector2i(-1, row)), "and the materials it drops go straight into your base")

	# Beating a wave pays, then the next one comes after a break.
	coins = player.coins
	var stock: int = main.materials.values().reduce(func(a, b): return a + b)
	kill_raiders(main)
	check(main.raid_break == Raids.BREAK and player.coins == coins + Raids.COINS and main.materials.values().reduce(func(a, b): return a + b) == stock + Raids.MATERIALS, "wave 1 beaten: +%d coins and %d materials (%d coins, %s)" % [Raids.COINS, Raids.MATERIALS, player.coins, main.materials])
	check(main.log_lines.back().begins_with("Wave 1 beaten! +5 coins and ") and main.log_lines.back().ends_with(". Wave 2 comes in 5 turns."), "the log says what you got (%s)" % main.log_lines.back())
	check(Base.load_changes(main.base_save_path).materials == main.materials, "the materials are saved")
	check(hud_line(main).contains("   Raid: wave 2/3 in 5 turns"), "the bar counts down to the next wave (%s)" % hud_line(main))
	press(main, KEY_SPACE)  # the turn they were beaten on
	check(hud_line(main).contains("in 5 turns"), "it starts counting on the next turn (%s)" % hud_line(main))
	for i in Raids.BREAK - 1:
		press(main, KEY_SPACE)
	check(main.raid_wave == 1 and main.enemies.is_empty() and hud_line(main).contains("   Raid: wave 2/3 in 1 turn   "), "nobody comes during the break (%s)" % hud_line(main))
	press(main, KEY_SPACE)
	raiders = main.enemies.filter(func(e): return e.raider)
	check(main.raid_wave == 2 and main.raid_break == 0 and raiders.size() == Raids.wave_size(2, 0) and main.log_lines.back() == "Wave 2 of 3: 5 raiders are coming!", "then wave 2 comes: %d raiders (%s)" % [Raids.wave_size(2, 0), main.log_lines.back()])
	kill_raiders(main)
	check(main.log_lines.back().begins_with("Wave 2 beaten! +10 coins and ") and prize_count(main.log_lines.back()) == 2 * Raids.MATERIALS, "wave 2 gives %d materials (%s)" % [2 * Raids.MATERIALS, main.log_lines.back()])
	for i in Raids.BREAK + 1:
		press(main, KEY_SPACE)
	check(main.raid_wave == 3 and main.enemies.size() == Raids.wave_size(3, 0), "and wave 3: %d raiders" % Raids.wave_size(3, 0))
	coins = player.coins
	var held: int = main.stats.raids
	main.wall_damage[house_wall] = 7
	kill_raiders(main)
	var paid: int = player.coins - coins  # the raid's coins, and the raiders' own (killed outside your land, they're yours)
	check(main.raid_wave == 0 and paid >= 3 * Raids.COINS and paid <= 3 * Raids.COINS + Raids.wave_size(3, 0) and main.wall_damage.is_empty() and main.stats.raids == held + 1, "beating the last wave ends the raid, pays %d coins and patches the walls up (%d)" % [3 * Raids.COINS, paid])
	check(main.log_lines.back().begins_with("You held off the raid! +15 coins and ") and main.log_lines.back().ends_with(". Your walls are patched up."), "the log says so (%s)" % main.log_lines.back())
	check(prize_count(main.log_lines.back()) == 3 * Raids.MATERIALS, "wave 3 gives %d materials" % (3 * Raids.MATERIALS))
	check(Stats.load_saved().raids == held + 1, "Stories counts the raids you held off")
	check(not hud_line(main).contains("Raid"), "and the bar stops showing it")

	# Raiders break what's in their way, the weakest way in: here a wooden
	# gate rather than the stone walls round you. What they break is lost.
	var you := Vector2i(5, row)
	player.place(you)
	main.coins.clear()  # what the raiders dropped, so nothing's in the way of building
	main.loot.clear()
	bar.pick_tier("stone")
	for c in [you + Vector2i.LEFT, you + Vector2i.UP, you + Vector2i.DOWN]:
		check(main._build_at(c), "a stone wall next to you at %s" % c)
	bar.pick_kind("gate")
	bar.pick_tier("wood")
	var gate := you + Vector2i.RIGHT
	check(main._build_at(gate), "and a wooden gate")
	main._start_raid()
	clear_enemies(main)
	var raider = add_raider(main, you + Vector2i(4, 0))
	var wood: int = main.wood
	var map_ok := true
	for i in 30:
		if not main.built.has(gate):
			break
		press(main, KEY_SPACE)
		map_ok = map_ok and raid_map_ok(main)
	check(not main.built.has(gate) and main.floor_cells.has(gate) and not main.astar.is_point_solid(gate), "a raider breaks a wooden gate in its way")
	check(map_ok, "every hit makes it quicker to break, for raiders' paths, until it's gone")
	check(main.log_lines.has("Goblin breaks the wooden gate!") and main.wood == wood, "the log says so, and its wood is lost (%s)" % [main.log_lines])
	check([you + Vector2i.LEFT, you + Vector2i.UP, you + Vector2i.DOWN].all(func(c): return main.built.has(c) and not main.wall_damage.has(c)), "the stone walls weren't touched")
	check(not Base.load_changes(main.base_save_path).built.has(gate), "the broken gate is saved")
	press(main, KEY_SPACE)
	press(main, KEY_SPACE)
	check(raider.grid_pos == gate and main.log_lines.any(func(l): return l.begins_with("Stone Skin blocks Goblin")), "then it comes at you (%s)" % [main.log_lines])

	# A wall that's quick to walk round, they walk round. A hit wall shows its
	# HP, and taking it down still gives all of it back.
	clear_enemies(main)
	player.place(Vector2i(20, row))
	var wall := Vector2i(17, row)
	bar.pick_kind("wall")
	main._build_at(wall)
	raider = add_raider(main, Vector2i(14, row))
	for i in 8:
		press(main, KEY_SPACE)
	check(main.wall_damage.is_empty() and main._dist(raider.grid_pos, player.grid_pos) == 1, "a raider walks round a wall with a way round it (%s)" % raider.grid_pos)
	main.wall_damage[wall] = 5
	check(main._wall_hp(wall) == 15, "a hit wall has HP left (%d)" % main._wall_hp(wall))
	wood = main.wood
	main._build_at(wall)
	check(not main.built.has(wall) and not main.wall_damage.has(wall) and main.wood == wood + 1, "taking it down gives all its wood back")

	# Raiders walk over spikes, which hurt them, and wait behind each other.
	clear_enemies(main)
	bar.pick_kind("spikes")
	bar.pick_tier("stone")
	var spikes := Vector2i(18, row)
	check(main._build_at(spikes) and not main._breakable(spikes), "raiders don't break spikes")
	raider = add_raider(main, spikes + Vector2i.LEFT)
	var behind = add_raider(main, spikes + Vector2i(-2, 0))
	var hp: int = raider.hp
	press(main, KEY_SPACE)
	check(raider.grid_pos == spikes and raider.hp == hp - Builds.SPIKE_DAMAGE.stone, "they walk over spikes, and get hurt (%d of %d HP)" % [raider.hp, hp])
	check(behind.grid_pos == spikes + Vector2i(-2, 0) or behind.grid_pos == spikes + Vector2i.LEFT, "one at a time")
	clear_enemies(main)
	player.place(Vector2i(20, row))
	var front = add_raider(main, Vector2i(21, row))
	behind = add_raider(main, Vector2i(22, row))
	press(main, KEY_SPACE)
	check(behind.grid_pos == Vector2i(22, row) and front.grid_pos == Vector2i(21, row), "a raider waits behind another rather than stepping onto it")

	# Archers shoot only from your land: outside it, they walk in first. But a
	# raider right next to you hits you, even from outside your land.
	clear_enemies(main)
	var edge := Vector2i(0, 4)  # open ground on the west edge of LAYOUT
	check(Base.LAYOUT[4].begins_with("...."), "open ground along the west edge, for these checks")
	player.place(edge + Vector2i(3, 0))
	var archer := Enemy.new()
	archer.setup(Enemy.KINDS.filter(func(k): return k.name == "Archer")[0], 1)
	archer.raider = true
	archer.plot = main.NOWHERE
	main._add_enemy(archer, edge + Vector2i.LEFT)
	press(main, KEY_SPACE)
	check(archer.grid_pos == edge, "an archer outside your land walks in rather than shooting (%s)" % archer.grid_pos)
	main.log_lines.clear()
	press(main, KEY_SPACE)
	check(archer.grid_pos == edge and main.log_lines.any(func(l): return l.contains("Archer")), "then shoots from there (%s)" % [main.log_lines])
	clear_enemies(main)
	player.place(edge)
	add_raider(main, edge + Vector2i.LEFT)
	main.log_lines.clear()
	press(main, KEY_SPACE)
	check(main.log_lines.any(func(l): return l.contains("Goblin")), "a raider next to you hits you from outside your land (%s)" % [main.log_lines])

	# Dying in a raid ends the run, like any death.
	player.shield_turns = 0
	player.take_damage(player.hp)
	check(main.state == main.State.DEAD and main.log_lines.back().begins_with("You died in a raid on your base"), "dying in a raid ends your run (%s)" % main.log_lines.back())
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp
	main._new_floor()
	check(main.raid_wave == 0 and main.enemies.is_empty() and main.wall_damage.is_empty(), "back home, the raid is gone")

	DirAccess.remove_absolute(main.base_save_path)
	main._new_floor()
	bar.pick_kind("wall")
	bar.pick_tier("wood")
	player.xp_to_next = xp_to_next
	player.thorns = thorns
	main.wood = 0


## Heat: Bad Omen wishes and the raids already called this run make a raid
## harder, with more waves, more and tougher raiders and a Cow in every wave
## after the 3rd, and make it pay more. Bad Omen gives no XP.
func check_raid_heat(main) -> void:
	var player = main.player
	var bar = main._build_bar
	DirAccess.remove_absolute(main.base_save_path)
	main.state = main.State.PLAYER_TURN
	main.depth = 0
	main.return_depth = 0
	player.pending_levels = 0
	var xp_to_next: int = player.xp_to_next
	player.xp_to_next = 1000000  # no level-up screens in the way
	var thorns: int = player.thorns
	player.thorns = 0  # raiders only die when these checks say
	player.revives = 0
	player.poison_turns = 0
	player.equip({})
	player.hp = player.max_hp
	var wishes: Dictionary = main.wishes.duplicate()
	main.wishes.clear()
	main.raids_called = 0
	main._new_floor()
	clear_enemies(main)
	var row := 10  # open ground from x = 1 to 29 in LAYOUT
	main.wood = 100
	main.materials = {stone = 20, steel = 20, obsidian = 20}

	# The numbers.
	check(Raids.heat(2, 1) == 3 and Raids.wave_count(0) == 3 and Raids.wave_count(3) == 6, "each heat adds a wave to the 3")
	check(Raids.wave_size(1, 0) == 3 and Raids.wave_size(3, 0) == 7 and Raids.wave_size(1, 2) == 5 and Raids.wave_size(6, 3) == 16, "waves of 3, 5, 7..., and each heat adds a raider to every wave")
	check(Raids.bosses(3) == 0 and Raids.bosses(4) == 1 and Raids.bosses(9) == 1, "a boss comes in each wave after the 3rd")
	check(Raids.toughness(0) == 1.0 and Raids.toughness(2) == 1.5, "each heat gives raiders +25% HP and attack")
	var paid: Dictionary = Raids.reward(2, 1, 2)
	check(paid.coins == 15 and paid.materials.values().reduce(func(a, b): return a + b) == 6, "and +25%% coins and materials (%s)" % paid)

	# Bad Omen is a 4th wish at the well. It's for this run, gives no XP, and
	# heats up raids.
	var omen: Dictionary = Wishes.POOL.filter(func(w): return w.id == Wishes.BAD_OMEN)[0]
	check(Wishes.POOL.size() == 4 and Wishes.POOL.back() == omen and omen.name == "Bad Omen", "Bad Omen is the 4th wish at the well")
	main._on_wish_made(omen)
	check(main._wish(Wishes.BAD_OMEN) == 1 and main.wish_count() == 0 and main.log_lines.back() == "You wish for Bad Omen. Your next raid will be harder.", "making it adds no XP (%s)" % main.log_lines.back())
	main._refresh_hud()
	check(main._hud.text.contains("\nWishes: Bad Omen x1\n"), "the bar lists it, with no XP")
	check(Wishes.xp_count({challenge = 2, bad_omen = 3}) == 2, "only the other wishes count for XP")
	check(Base.load_changes(main.base_save_path).get("omens") == null, "and it isn't saved with your base")

	# The totem says what's coming.
	bar.pick_kind("totem")
	var totem := Vector2i(15, row)
	check(main._build_at(totem), "a totem")
	player.place(totem + Vector2i.LEFT)
	player.shield_turns = 1000  # nothing hurts you while these checks run
	press(main, KEY_RIGHT)
	var said: Array = main.log_lines.slice(-2)
	check(said[0].begins_with("Walk into the totem again to call a raid: 4 waves") and said[1] == "Heat 1, from 1 Bad Omen: raiders get +25% HP and attack, a boss comes in each wave after the 3rd, and waves pay 25% more.", "the totem tells you the heat (%s)" % [said])
	press(main, KEY_RIGHT)
	var raiders: Array = main.enemies.filter(func(e): return e.raider)
	check(main.raid_wave == 1 and main.raid_heat == 1 and main.raids_called == 1 and raiders.size() == Raids.wave_size(1, 1), "a raid at heat 1: wave 1 is %d raiders (%d)" % [Raids.wave_size(1, 1), raiders.size()])
	var plain := Enemy.new()
	var first = raiders[0]
	plain.setup(Enemy.kind_named(first.kind_name), first.stat_depth)
	if first.elite:
		plain.make_elite()
	check(first.max_hp == ceili(plain.max_hp * 1.25) and first.attack == ceili(plain.attack * 1.25), "raiders get +25%% HP and attack (%d/%d HP, %d/%d attack)" % [first.max_hp, plain.max_hp, first.attack, plain.attack])
	plain.free()
	check(hud_line(main).contains("   Raid: wave 1/4, 4 left, heat 1"), "the bar shows the heat (%s)" % hud_line(main))

	# Waves pay 25% more, and wave 4 brings a Cow.
	kill_raiders(main)
	check(main.log_lines.back().begins_with("Wave 1 beaten! +6 coins and ") and prize_count(main.log_lines.back()) == 3, "wave 1 pays 6 coins and 3 materials (%s)" % main.log_lines.back())
	for wave in [2, 3]:
		for i in Raids.BREAK + 1:
			press(main, KEY_SPACE)
		check(main.raid_wave == wave and main.enemies.size() == Raids.wave_size(wave, 1) and not main.enemies.any(func(e): return e.has_method("boss_turn")), "wave %d: %d raiders, no boss" % [wave, Raids.wave_size(wave, 1)])
		kill_raiders(main)
	for i in Raids.BREAK + 1:
		press(main, KEY_SPACE)
	var cows: Array = main.enemies.filter(func(e): return e.has_method("boss_turn"))
	check(main.raid_wave == 4 and main.enemies.size() == Raids.wave_size(4, 1) + 1 and cows.size() == 1, "wave 4: %d raiders and a Cow (%d)" % [Raids.wave_size(4, 1), main.enemies.size()])
	check(main.log_lines.back() == "A Cow comes with them!", "the log says so (%s)" % main.log_lines.back())
	var cow = cows[0]
	check(cow.raider and cow.display_name == "Cow" and cow.max_hp == ceili((20 + 8 * maxi(player.level, Raids.BOSS_MIN_DEPTH)) * 1.25) and cow.attack == ceili((maxi(player.level, Raids.BOSS_MIN_DEPTH) - 1) * 1.25), "it's a raider, at least as strong as the depth-5 Cow, and heated up (%d HP, %d attack)" % [cow.max_hp, cow.attack])
	check(hud_line(main).contains("Raid: wave 4/4, %d left, heat 1" % (Raids.wave_size(4, 1) + 1)), "the bar counts it (%s)" % hud_line(main))
	var held: int = main.stats.raids
	var bosses: int = main.stats.bosses
	kill_raiders(main)
	check(main.raid_wave == 0 and main.stats.raids == held + 1 and main.stats.bosses == bosses + 1, "beating wave 4 ends the raid, and the Cow counts as a boss beaten")
	check(main.log_lines.back().begins_with("You held off the raid! +25 coins and ") and prize_count(main.log_lines.back()) == 10, "the last wave pays 25 coins and 10 materials (%s)" % main.log_lines.back())

	# Every raid called this run heats up the next one, on top of Bad Omen.
	player.place(totem + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	said = main.log_lines.slice(-2)
	check(said[0].contains(": 5 waves") and said[1].begins_with("Heat 2, from 1 Bad Omen and 1 raid already this run: raiders get +50% HP and attack"), "the next raid is hotter (%s)" % [said])
	main.wishes.erase(Wishes.BAD_OMEN)
	main.raids_called = 3
	main._totem_asked = false
	press(main, KEY_RIGHT)
	check(main.log_lines.back().begins_with("Heat 3, from 3 raids already this run: "), "raids called this run count without Bad Omen too (%s)" % main.log_lines.back())
	main._new_floor()  # home again on a light hook: the run goes on
	check(main.raids_called == 3 and main.raid_wave == 0, "the count lasts the whole run")

	# A raid Cow comes straight for you and breaks through, like a raider. Its
	# charge stops at gates.
	main.raids_called = 0
	clear_enemies(main)
	var you := Vector2i(5, row)
	player.place(you)
	main.coins.clear()
	main.loot.clear()
	bar.pick_kind("wall")
	bar.pick_tier("stone")
	for c in [you + Vector2i.LEFT, you + Vector2i.UP, you + Vector2i.DOWN]:
		check(main._build_at(c), "a stone wall next to you at %s" % c)
	bar.pick_kind("gate")
	bar.pick_tier("wood")
	var gate := you + Vector2i.RIGHT
	check(main._build_at(gate), "and a wooden gate")
	main._start_raid()
	clear_enemies(main)
	cow = Cow.new()
	cow.setup_boss(5)
	cow.raider = true
	cow.plot = main.NOWHERE
	cow.special_in = 1000  # no big attacks: just walking
	main._add_enemy(cow, you + Vector2i(4, 0))
	check(cow._charge_path(main, you).is_empty(), "a Cow can't charge through a gate")
	for i in 40:
		if not main.built.has(gate):
			break
		press(main, KEY_SPACE)
	check(not main.built.has(gate) and main.log_lines.has("Cow breaks the wooden gate!"), "a raid Cow breaks the gate in its way (%s)" % [main.log_lines])

	player.shield_turns = 0
	main.wishes = wishes
	main.raids_called = 0
	DirAccess.remove_absolute(main.base_save_path)
	main._new_floor()
	bar.pick_kind("wall")
	bar.pick_tier("wood")
	player.xp_to_next = xp_to_next
	player.thorns = thorns
	main.wood = 0


## A row of `n` open floor tiles going right from the tile returned, with
## nothing on them (no shopkeeper, well, stairs or light hook).
func open_row(main, n: int) -> Vector2i:
	var busy := [main.shop, main.well, main.stairs, main.hook]
	for c in main.floor_cells:
		var ok := true
		for i in n:
			var t: Vector2i = c + Vector2i.RIGHT * i
			if not main.floor_cells.has(t) or t in busy or main.astar.is_point_solid(t):
				ok = false
				break
		if ok:
			return c
	return main.NOWHERE


## The commons and rares added together: Scavenger, Prospector, Lumberjack,
## Antidote, Quick Feet, Deep Breath, Thick Skull, Bully, Lucky Coin,
## Executioner, Dash and Bear Trap.
func check_more_cards(main) -> void:
	var player = main.player
	var saved := {stacks = player.card_stacks.duplicate(), skills = player.skills.duplicate(true), max_hp = player.max_hp,
		crit = player.crit_chance, berserk = player.berserk, thorns = player.thorns, armor = player.armor,
		lifesteal = player.lifesteal, weapon = player.weapon, revives = player.revives, magnet = player.coin_magnet,
		regen = player.regen_every, kill_heal = player.kill_heal, coins = player.coins}
	player.card_stacks.clear()
	player.skills.clear()
	player.equip({})
	player.crit_chance = 0.0
	player.berserk = 0.0
	player.thorns = 0
	player.armor = 0
	player.lifesteal = 0
	player.revives = 0
	player.coin_magnet = false
	player.regen_every = 0
	player.kill_heal = 0
	player.shield_turns = 0
	player.poison_turns = 0
	player.max_hp = 20
	player.hp = 20
	main.state = main.State.PLAYER_TURN

	var count := {}
	for c in Cards.POOL:
		count[c.rarity] = count.get(c.rarity, 0) + 1
	check(count.common == 16 and count.rare == 13, "16 commons and 13 rares (%s)" % count)

	# Lumberjack: +1 wood from every tree, up to 3 times.
	check(main.in_base(), "these checks start in the base")
	var tree: Vector2i = main.NOWHERE
	var stand: Vector2i = main.NOWHERE
	for c in main.base_props:
		for d in main.DIRS:
			if tree == main.NOWHERE and main.base_props[c] == "tree" and main.floor_cells.has(c + d) and main._enemy_at(c + d) == null:
				tree = c
				stand = c + d
	Cards.apply(player, card("lumberjack"))
	Cards.apply(player, card("lumberjack"))
	player.place(stand)
	var wood: int = main.wood
	press(main, ARROW_KEYS[tree - stand])
	check(main.wood == wood + Base.WOOD_PER_TREE + 2 and main.log_lines.back() == "You chop down the tree. +%d wood." % (Base.WOOD_PER_TREE + 2), "2 Lumberjacks: a tree gives 2 more wood (%s)" % main.log_lines.back())
	Cards.apply(player, card("lumberjack"))
	check(not Cards.can_offer(player, card("lumberjack")), "Lumberjack stops at 3")
	DirAccess.remove_absolute(main.base_save_path)

	main.depth = 3
	main._new_floor()
	clear_enemies(main)
	main.coins.clear()
	main.loot.clear()
	var row: Vector2i = open_row(main, 6)
	check(row != main.NOWHERE, "a row of open floor to test on")

	# Scavenger: +10% coin chance each. With all 9, even a Rat (18%) always drops one.
	var rat = Enemy.new()
	rat.setup(Enemy.kind_named("Rat"), 1)
	main._add_enemy(rat, row + Vector2i.RIGHT * 5)
	check(rat.coin_chance() + Cards.SCAVENGER * (card("scavenger").max_stacks - 1) < 1.0 and rat.coin_chance() + Cards.SCAVENGER * card("scavenger").max_stacks >= 1.0, "Scavenger stops once a Rat always drops a coin")
	for i in card("scavenger").max_stacks:
		Cards.apply(player, card("scavenger"))
	check(not Cards.can_offer(player, card("scavenger")), "Scavenger stops at %d" % card("scavenger").max_stacks)
	for i in 20:
		main._drop_coin(rat)
	check(main.coins.get(rat.grid_pos, 0) == 20, "with every Scavenger, a Rat always drops a coin (%d of 20)" % main.coins.get(rat.grid_pos, 0))

	# Prospector: +10% material chance each, 8 of them make it 100%.
	check(Builds.DROP_CHANCE + Cards.PROSPECTOR * (card("prospector").max_stacks - 1) < 1.0 and Builds.DROP_CHANCE + Cards.PROSPECTOR * card("prospector").max_stacks >= 1.0, "Prospector stops once every enemy drops a material")
	for i in card("prospector").max_stacks:
		Cards.apply(player, card("prospector"))
	var got := 0
	for i in 20:
		main.loot.clear()
		main._drop_loot(rat)
		got += 1 if main.loot.has(rat.grid_pos) else 0
	check(got == 20, "with every Prospector, enemies always drop a material (%d of 20)" % got)
	main.coins.clear()
	main.loot.clear()
	clear_enemies(main)

	# Antidote: poison lasts half as long, rounded up (a Spider's 3 turns: 2).
	var spider = Enemy.new()
	spider.setup(Enemy.kind_named("Spider"), 3)
	player.place(row)
	main._add_enemy(spider, row + Vector2i.RIGHT)
	Cards.apply(player, card("antidote"))
	main._attack(spider, player)
	check(player.poison_turns == 2, "Antidote: a Spider poisons you for 2 turns, not 3 (%d)" % player.poison_turns)
	check(not Cards.can_offer(player, card("antidote")), "Antidote is taken once")

	# Quick Feet: 5% dodge each, up to 3. A dodged hit does nothing: no damage, poison or thorns.
	player.poison_turns = 0
	player.thorns = 1
	player.hp = player.max_hp
	player.card_stacks["quick_feet"] = 20  # 100%, just for this check
	main._attack(spider, player)
	check(player.hp == player.max_hp and player.poison_turns == 0 and spider.hp == spider.max_hp and main.log_lines.back() == "You dodge Spider.", "a dodged hit does nothing (%s)" % main.log_lines.back())
	player.thorns = 0
	player.card_stacks.erase("quick_feet")
	for i in 3:
		Cards.apply(player, card("quick_feet"))
	check(not Cards.can_offer(player, card("quick_feet")), "Quick Feet stops at 3")
	var dodged := 0
	for i in 400:
		player.hp = player.max_hp
		main._attack(spider, player)
		dodged += 1 if main.log_lines.back() == "You dodge Spider." else 0
	check(dodged >= 25 and dodged <= 100, "3 Quick Feet dodge about 15%% of hits (%d of 400)" % dodged)
	player.card_stacks.erase("quick_feet")
	player.poison_turns = 0
	clear_enemies(main)

	# Thick Skull: +3 max HP, and you heal to full.
	player.hp = 5
	Cards.apply(player, card("thick_skull"))
	check(player.max_hp == 23 and player.hp == 23, "Thick Skull: +3 max HP and a full heal (%d/%d)" % [player.hp, player.max_hp])

	# Bully: +2 damage to enemies with less HP than you.
	Cards.apply(player, card("bully"))
	rat = Enemy.new()
	rat.setup(Enemy.kind_named("Rat"), 1)
	main._add_enemy(rat, row + Vector2i.RIGHT)
	var goblin = Enemy.new()
	goblin.setup(Enemy.kind_named("Goblin"), 1)
	main._add_enemy(goblin, row + Vector2i.RIGHT * 2)
	player.hp = 5
	main._hit(player, rat, 1, "hit")
	main._hit(player, goblin, 1, "hit")
	check(rat.hp == rat.max_hp - 3 and goblin.hp == goblin.max_hp - 1, "Bully: +2 damage to a Rat (4 HP) when you have 5, not to a Goblin (7 HP)")
	Cards.remove(player, card("bully"))
	clear_enemies(main)

	# Executioner: double damage to enemies below 25% HP.
	Cards.apply(player, card("executioner"))
	var orc = Enemy.new()
	orc.setup(Enemy.kind_named("Orc"), 1)
	main._add_enemy(orc, row + Vector2i.RIGHT)
	orc.max_hp = 40
	orc.hp = 9
	main._hit(player, orc, 3, "hit")
	check(orc.hp == 3 and main.log_lines.back().ends_with("for 6 (executed!)."), "Executioner: double damage below 25%% HP (%s)" % main.log_lines.back())
	orc.hp = 10
	main._hit(player, orc, 3, "hit")
	check(orc.hp == 7, "but not at 25%")
	check(not Cards.can_offer(player, card("executioner")), "Executioner is taken once")
	clear_enemies(main)

	# Deep Breath: the stairs heal 10% more of your max HP each, up to all of it.
	check(is_equal_approx(main.descend_heal(), main.DESCEND_HEAL), "the stairs heal 30% without it")
	Cards.apply(player, card("deep_breath"))
	Cards.apply(player, card("deep_breath"))
	player.max_hp = 20
	player.hp = 1
	main._descend()
	check(player.hp == 11 and main.depth == 4, "2 Deep Breaths: the stairs heal 50%% (%d)" % player.hp)
	for i in card("deep_breath").max_stacks - 2:
		Cards.apply(player, card("deep_breath"))
	check(is_equal_approx(main.descend_heal(), 1.0) and not Cards.can_offer(player, card("deep_breath")), "Deep Breath stops when the stairs heal all of it")

	# Lucky Coin: 10% each that the shop's next reroll is free, up to 10.
	clear_enemies(main)
	row = open_row(main, 6)
	check(not main._lucky_reroll(), "no free rerolls without Lucky Coin")
	for i in 10:
		Cards.apply(player, card("lucky_coin"))
	check(not Cards.can_offer(player, card("lucky_coin")) and main._lucky_reroll(), "10 Lucky Coins: every reroll is free")
	main.shop = row + Vector2i.RIGHT * 5
	main.shop_stock = main._roll_shop_stock()
	main.shop_free_reroll = true
	player.coins = 0
	main._open_shop()
	check(main._shop_ui._reroll.text == "Reroll for free  [R]", "the shop says the reroll is free (%s)" % main._shop_ui._reroll.text)
	main._shop_ui._try_reroll()
	check(player.coins == 0 and main.log_lines.back() == "Rerolled the shop for free (Lucky Coin).", "a free reroll costs nothing (%s)" % main.log_lines.back())
	check(main.shop_free_reroll and main._shop_ui._reroll.text == "Reroll for free  [R]", "and the next one is rolled again: with 10, free again")
	player.card_stacks.erase("lucky_coin")
	main._shop_ui._try_reroll()
	check(not main.shop_free_reroll and main._shop_ui._reroll.text == "Reroll for %d coins  [R]" % ShopUI.REROLL_PRICE, "without Lucky Coin the next reroll costs coins again")
	main._shop_ui._close()
	main.shop = main.NOWHERE

	# Dash: a direction, then the furthest tile you can land on, up to 3
	# away, over enemies but not walls.
	Cards.apply(player, card("dash"))
	var dash_key: int = KEY_1 + player.skills.size() - 1
	var dash: Dictionary = player.find_skill("dash")
	player.place(row)
	var turn: int = main.turn
	press(main, dash_key)
	check(main.dashing and main.turn == turn, "Dash waits for a direction")
	press(main, KEY_ESCAPE)
	check(not main.dashing and dash.ready_in == 0 and main.turn == turn and main.log_lines.back() == "Dash cancelled.", "Esc cancels Dash")
	rat = Enemy.new()
	rat.setup(Enemy.kind_named("Rat"), 1)
	main._add_enemy(rat, row + Vector2i.RIGHT)
	main.coins[row + Vector2i.RIGHT * 3] = 2
	player.coins = 0
	press(main, dash_key)
	press(main, KEY_RIGHT)
	check(player.grid_pos == row + Vector2i.RIGHT * 3 and main.turn == turn + 1 and dash.ready_in > 0, "Dash jumps 3 tiles, over an enemy (%s)" % player.grid_pos)
	check(player.coins == 2 and main.log_lines.has("You dash 3 tiles."), "and picks up the coins where you land")
	clear_enemies(main)
	var wall: Vector2i = row + Vector2i.RIGHT * 2
	main.floor_cells.erase(wall)
	player.place(row)
	dash.ready_in = 0
	press(main, dash_key)
	press(main, KEY_RIGHT)
	check(player.grid_pos == row + Vector2i.RIGHT, "a wall stops a dash (%s)" % player.grid_pos)
	player.place(row + Vector2i.RIGHT)
	dash.ready_in = 0
	turn = main.turn
	press(main, dash_key)
	press(main, KEY_RIGHT)
	check(player.grid_pos == row + Vector2i.RIGHT and main.turn == turn and dash.ready_in == 0 and main.log_lines.back() == "There's no room to dash that way.", "no room: no dash, no turn (%s)" % main.log_lines.back())
	main.floor_cells[wall] = true
	rat = Enemy.new()
	rat.setup(Enemy.kind_named("Rat"), 1)
	main._add_enemy(rat, row + Vector2i.RIGHT * 3)
	player.place(row)
	press(main, dash_key)
	press(main, KEY_RIGHT)
	check(player.grid_pos == row + Vector2i.RIGHT * 2, "you don't land on an enemy (%s)" % player.grid_pos)
	clear_enemies(main)

	# Bear Trap: set where you stand; the first enemy to step on it is stuck
	# for 3 turns, and the trap is used up.
	Cards.apply(player, card("bear_trap"))
	var trap_key: int = KEY_1 + player.skills.size() - 1
	var trap: Vector2i = row + Vector2i.RIGHT * 2
	player.place(trap)
	turn = main.turn
	press(main, trap_key)
	check(main.traps.has(trap) and main.turn == turn + 1, "Bear Trap sets a trap where you stand")
	player.find_skill("bear_trap").ready_in = 0
	press(main, trap_key)
	check(main.turn == turn + 1 and main.log_lines.back() == "There's a trap here already.", "one trap to a tile")
	player.place(row)
	rat = Enemy.new()
	rat.setup(Enemy.kind_named("Rat"), 1)
	main._add_enemy(rat, trap + Vector2i.RIGHT)
	press(main, KEY_SPACE)
	check(rat.grid_pos == trap and rat.held == main.TRAP_TURNS and main.traps.is_empty() and main.log_lines.has("Rat is caught in your bear trap!"), "the Rat steps on it and is caught (%s, held %d)" % [rat.grid_pos, rat.held])
	player.place(trap + Vector2i.LEFT)  # right next to it
	player.hp = player.max_hp
	for i in main.TRAP_TURNS:
		press(main, KEY_SPACE)
	check(rat.grid_pos == trap and player.hp == player.max_hp and rat.held == 0 and main.log_lines.has("Rat breaks free of the trap."), "it can't move or attack for 3 turns")
	press(main, KEY_SPACE)
	check(player.hp < player.max_hp, "then it's free, and bites")
	clear_enemies(main)
	main.traps[trap] = true
	player.place(trap + Vector2i.LEFT * 2)
	var bat = Enemy.new()
	bat.setup(Enemy.kind_named("Bat"), 1)
	main._add_enemy(bat, trap + Vector2i.RIGHT)
	press(main, KEY_SPACE)
	check(bat.grid_pos == trap and bat.held == main.TRAP_TURNS, "a Bat caught on its first move doesn't get its second (%s)" % bat.grid_pos)
	clear_enemies(main)

	player.card_stacks = saved.stacks
	player.skills.assign(saved.skills)
	player.max_hp = saved.max_hp
	player.hp = player.max_hp
	player.crit_chance = saved.crit
	player.berserk = saved.berserk
	player.thorns = saved.thorns
	player.armor = saved.armor
	player.lifesteal = saved.lifesteal
	player.equip(saved.weapon)
	player.revives = saved.revives
	player.coin_magnet = saved.magnet
	player.regen_every = saved.regen
	player.kill_heal = saved.kill_heal
	player.coins = saved.coins


## Farming: planting seeds and how they grow on the way down, harvesting,
## saplings into trees, the crafting table, the food you carry and eat, the
## farmer who visits when you're back from the dungeon, and the base save.
func check_farming(main) -> void:
	var player = main.player
	var bar = main._build_bar
	var path: String = main.base_save_path
	DirAccess.remove_absolute(path)
	main.state = main.State.PLAYER_TURN
	main.depth = 0
	main.return_depth = 0
	main.carried.clear()
	main.farmer_chance = 0.0
	main.food = Farm.none(Farm.FOODS)
	main.eat_wait = 0
	player.pending_levels = 0
	var xp_to_next: int = player.xp_to_next
	player.xp_to_next = 1000000  # no level-up screens in the way
	var max_hp: int = player.max_hp
	player.max_hp = 40
	player.hp = 40
	player.revives = 0
	player.shield_turns = 0
	player.poison_turns = 0
	player.coins = 0
	main._new_floor()
	check(main.seeds == {wheat = 0, carrot = 0, potato = 0, sapling = 0} and main.crops == {wheat = 0, carrot = 0, potato = 0}, "a new base has no seeds and no crops")
	check(Farm.total(main.food) == 0 and main.planted.is_empty() and main.farmer == main.NOWHERE and not main.met_farmer, "no food, nothing planted, and no farmer")

	# The numbers Rihards picked.
	check(Farm.GROW == 3 and Builds.cost("crafting_table") == 50 and Farm.EAT_COOLDOWN == 5, "3 floors to grow, a 50-wood crafting table, 5 turns between meals")
	check(Farm.FOODS.bread.crop == "wheat" and Farm.FOODS.bread.needs == 3 and Farm.FOODS.bread.heal == 15, "Bread: 3 wheat, heals 15 HP")
	check(Farm.FOODS.carrot_stick.crop == "carrot" and Farm.FOODS.carrot_stick.needs == 1 and Farm.FOODS.carrot_stick.heal == 5, "Carrot Stick: 1 carrot, heals 5 HP")
	check(Farm.FOODS.hot_potato.crop == "potato" and Farm.FOODS.hot_potato.needs == 1 and Farm.FOODS.hot_potato.heal == 5, "Hot Potato: 1 potato, heals 5 HP")

	# What E eats: what heals you most without wasting more than half of it.
	var pantry := {bread = 2, carrot_stick = 1, hot_potato = 3}
	check(Farm.pick_food(pantry, 20) == "bread" and Farm.pick_food(pantry, 8) == "bread", "missing 8 HP or more, Bread")
	check(Farm.pick_food(pantry, 7) == "hot_potato" and Farm.pick_food(pantry, 2) == "hot_potato", "missing less, a small one: the one you have more of")
	check(Farm.pick_food({bread = 1, carrot_stick = 0, hot_potato = 0}, 2) == "bread" and Farm.pick_food(Farm.none(Farm.FOODS), 10) == "", "only Bread left: Bread; no food: nothing")

	# The build bar: the crafting table, and Plant with your seeds in place
	# of the materials.
	check(bar._kind_buttons.has("crafting_table") and bar._kind_buttons.has("plant") and bar._seed_buttons.keys() == Farm.SEEDS.keys(), "the build bar has the crafting table, Plant and the 4 seeds")
	check(bar._seed_buttons.values().all(func(b): return not b.visible) and bar._tier_buttons.values().all(func(b): return b.visible), "the seeds only show with Plant picked")
	bar._kind_buttons.plant.pressed.emit()
	check(bar.kind == "plant" and bar._seed_buttons.values().all(func(b): return b.visible) and bar._tier_buttons.values().all(func(b): return not b.visible), "picking Plant shows the seeds instead of the materials")
	check(main.log_lines.back() == "Plant wheat seeds: Ripe after 3 floors down in the dungeon: 3 wheat. You have 0.", "the log says what the seed grows into (%s)" % main.log_lines.back())
	bar._seed_buttons.sapling.pressed.emit()
	check(bar.seed_kind == "sapling" and bar._seed_buttons.sapling.button_pressed and not bar._seed_buttons.wheat.button_pressed, "a click picks the seed")
	check(main.log_lines.back() == "Plant saplings: Grows into a tree after 3 floors down in the dungeon. You have 0.", "and the log says what a sapling does (%s)" % main.log_lines.back())
	for b in bar._seed_buttons.values():
		var was: bool = b.button_pressed
		b.set_pressed_no_signal(false)
		var unpicked: Vector2 = b.get_minimum_size()
		b.set_pressed_no_signal(true)
		check(b.get_minimum_size() == unpicked, "a picked %s button needs no more room" % b.text)
		b.set_pressed_no_signal(was)
	bar.pick_seed("wheat")

	# Planting a seed on open ground, with no turn passing. A click with
	# Plant picked digs it up again; with anything else picked, it stays.
	var row := 10  # open ground from x = 1 to 29 in LAYOUT
	var a := Vector2i(12, row)
	var b := Vector2i(14, row)
	player.place(Vector2i(10, row))
	check(main._farmer_can_stand(a) and not main._farmer_can_stand(Vector2i(11, 9)), "the farmer can stand on open ground, but not next to a tree")
	check(not main._build_at(a) and not main.planted.has(a) and main.log_lines.back() == "You have no wheat seeds. The farmer sells them when he visits.", "no seeds, nothing to plant (%s)" % main.log_lines.back())
	main.seeds.wheat = 2
	main.seeds.sapling = 1
	main._refresh_hud()
	check(bar._seed_buttons.wheat.text == "Wheat 2" and bar._seed_buttons.sapling.text == "Sapling 1" and bar._seed_buttons.potato.text == "Potato 0", "the seed buttons show how many you have")
	var turn: int = main.turn
	check(main._build_at(a) and main.planted[a] == {seed = "wheat", grown = 0} and main.seeds.wheat == 1 and main.turn == turn, "a click plants a wheat seed, and no turn passes")
	check(main.floor_cells.has(a) and not main.astar.is_point_solid(a), "you and enemies can walk over it")
	check(main._build_action(a) == "remove" and main._build_at(a) and not main.planted.has(a) and main.seeds.wheat == 2, "a click on it digs it up, and you get the seed back")
	main._build_at(a)
	bar.pick_kind("wall")
	check(main._build_action(a) == "" and not main._build_at(a) and not main._take_down_at(a) and main.planted.has(a) and not main.built.has(a), "with something else picked, a click leaves it be, and nothing is built on it")
	check(not main._farmer_can_stand(a), "and the farmer doesn't stand on it")
	bar.pick_kind("plant")
	bar.pick_seed("sapling")
	check(main._build_at(b) and main.planted[b] == {seed = "sapling", grown = 0} and main.seeds.sapling == 0, "a sapling is planted like a seed")
	var tree: Vector2i = main.base_props.keys().filter(func(c): return main.base_props[c] == "tree")[0]
	for c in [main.spawn_point, main.stairs, player.grid_pos, tree, a]:
		check(main._build_action(c) != "build", "nothing is planted on %s" % c)
	var saved: Dictionary = Base.load_changes(path)
	check(saved.planted == {a: {seed = "wheat", grown = 0}, b: {seed = "sapling", grown = 0}} and saved.seeds.wheat == 1, "what you plant is saved, and the seeds you have left")

	# A crop that isn't ripe, you just walk over.
	player.place(a + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(player.grid_pos == a and main.planted.has(a) and main.crops.wheat == 0, "walking onto wheat that isn't ripe leaves it be")

	# It grows one stage for every floor you go down, and not at home.
	main._new_floor()
	check(main.planted[a].grown == 0 and main.planted[b].grown == 0, "nothing grows while you're at home")
	main.food = {bread = 1, carrot_stick = 0, hot_potato = 2}
	main._save_base()
	player.place(main.stairs + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.depth == 1, "down the portal")
	saved = Base.load_changes(path)
	check(saved.planted[a].grown == 1 and saved.planted[b].grown == 1, "one floor down, everything you planted grows a stage")
	check(saved.away and Farm.total(saved.food) == 0 and main.food == {bread = 1, carrot_stick = 0, hot_potato = 2}, "your food goes with you, and none is left at home")
	main._descend()
	main._descend()
	main._descend()
	saved = Base.load_changes(path)
	check(main.depth == 4 and saved.planted[a].grown == Farm.GROW and saved.planted[b].grown == Farm.GROW, "ripe after 3 floors, and it stays ripe (%d)" % saved.planted[a].grown)
	check(not Base.grow(path), "there's nothing left to grow")

	# A light hook home: the wheat is ripe, the sapling is a tree, and your
	# food is home with you.
	main._hook_up()
	check(main.in_base() and main.planted[a].grown == Farm.GROW, "home again, the wheat is ripe")
	check(not main.planted.has(b) and main.base_props.get(b) == "tree" and not main.floor_cells.has(b) and main.astar.is_point_solid(b), "and the sapling has grown into a tree")
	saved = Base.load_changes(path)
	check(main.food == {bread = 1, carrot_stick = 0, hot_potato = 2} and saved.food == main.food and not saved.away, "your food is home with you, and saved")
	check(saved.trees == [b] and saved.planted.keys() == [a], "the tree is saved as a tree")
	main._new_floor()
	check(main.base_props.get(b) == "tree" and main.planted.keys() == [a], "and loads as one")

	# Harvest: walk onto it. A tree you grew chops down like any other.
	player.place(a + Vector2i.LEFT)
	turn = main.turn
	press(main, KEY_RIGHT)
	check(player.grid_pos == a and not main.planted.has(a) and main.crops.wheat == Farm.HARVEST and main.turn == turn + 1, "walking onto ripe wheat harvests %d wheat" % Farm.HARVEST)
	check(main.log_lines.back() == "You harvest 3 wheat.", "the log says so (%s)" % main.log_lines.back())
	check(main._hud.text.get_slice("\n", 2).begins_with("Crops: Wheat 3   Food [E]: Bread 1, Hot Potato 2   Passives: "), "the bar shows your crops and food (%s)" % main._hud.text.get_slice("\n", 2))
	saved = Base.load_changes(path)
	check(saved.crops.wheat == Farm.HARVEST and saved.planted.is_empty(), "the harvest is saved")
	var wood: int = main.wood
	player.place(b + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(player.grid_pos == b + Vector2i.LEFT and not main.base_props.has(b) and main.wood == wood + Base.WOOD_PER_TREE + Cards.LUMBERJACK * player.stacks("lumberjack"), "the tree you grew chops down for wood")
	check(Base.load_changes(path).trees.is_empty(), "and it's gone from the save")
	# A click with Plant picked harvests a ripe crop too.
	bar.pick_kind("plant")
	main.planted[b] = {seed = "carrot", grown = Farm.GROW}
	check(main._build_at(b) and not main.planted.has(b) and main.crops.carrot == Farm.HARVEST, "a click on a ripe crop harvests it")

	# The crafting table: 50 wood, and walking into it opens it, with no turn.
	bar.pick_kind("crafting_table")
	var table := Vector2i(16, row)
	main.wood = 49
	check(not main._build_at(table) and main.log_lines.back() == "You need 50 wood to build a crafting table. You have 49.", "a crafting table costs 50 wood (%s)" % main.log_lines.back())
	main.wood = 50
	check(main._build_at(table) and main.built[table] == {kind = "crafting_table", tier = ""} and main.wood == 0 and not main.floor_cells.has(table), "then it's built, and stands in your way")
	check(Builds.max_hp("crafting_table", "") == Builds.HP.wood and main._breakable(table), "raiders can break it")
	main.crops.wheat = 7
	main.crops.carrot = 3
	main.crops.potato = 0
	main.food.bread = 0
	main.food.carrot_stick = 0
	main.food.hot_potato = 0
	player.place(table + Vector2i.LEFT)
	turn = main.turn
	press(main, KEY_RIGHT)
	var ui = main._crafting_ui
	check(main.state == main.State.CRAFTING and ui.visible and main.turn == turn and player.grid_pos == table + Vector2i.LEFT, "walking into it opens the crafting table, and no turn passes")
	check(texts(ui).has("Takes 3 wheat.\n\nYou have 7 wheat and 0 Bread."), "the Bread card says what it takes and what you have (%s)" % [texts(ui)])
	press(ui, KEY_1)
	check(main.crops.wheat == 4 and main.food.bread == 1, "1 cooks a Bread from 3 wheat")
	ui.cook(0, true)
	check(main.crops.wheat == 1 and main.food.bread == 2, "with Shift, as much Bread as your wheat makes")
	ui.cook(0)
	check(main.crops.wheat == 1 and main.food.bread == 2, "1 wheat isn't enough for a Bread")
	ui.cook(1, true)
	check(main.crops.carrot == 0 and main.food.carrot_stick == 3, "3 carrots make 3 Carrot Sticks")
	ui.cook(2)
	check(main.food.hot_potato == 0, "no potatoes, no Hot Potato")
	saved = Base.load_changes(path)
	check(saved.food == main.food and saved.crops == main.crops, "what you cook is saved")
	press(ui, KEY_ESCAPE)
	check(main.state == main.State.PLAYER_TURN and not ui.visible, "Esc leaves the table")
	check(main._take_down_at(table) and main.wood == 50, "taking it down gives the 50 wood back")

	# Dying at home doesn't lose your food: it's at home.
	player.hp = 1
	player.take_damage(5)
	check(main.state == main.State.DEAD and main.food.bread == 2 and Base.load_changes(path).food.bread == 2, "dying in your base keeps the food there")
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp

	# Eating in the dungeon: E eats what suits how hurt you are, and uses the
	# turn. Then you wait 5 turns.
	player.place(main.stairs + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.depth == 5 and main.food == {bread = 2, carrot_stick = 3, hot_potato = 0}, "your food comes down with you")
	clear_enemies(main)
	main.state = main.State.PLAYER_TURN
	main._refresh_hud()
	check(main._hud.text.get_slice("\n", 2).begins_with("Food [E]: Bread 2, Carrot Stick 3   Passives: "), "the bar shows your food, and not the crops at home (%s)" % main._hud.text.get_slice("\n", 2))
	turn = main.turn
	press(main, KEY_E)
	check(main.turn == turn and main.food.bread == 2 and main.log_lines.back() == "You're not hungry: your HP is full.", "nothing to eat at full HP")
	player.hp = 20
	player.natural_counter = 0
	press(main, KEY_E)
	check(main.turn == turn + 1 and main.food.bread == 1 and player.hp == 35, "missing 20 HP, E eats a Bread: +15 HP, and it uses a turn")
	check(main.log_lines.has("You eat the Bread and heal 15 HP."), "the log says so")
	check(main._hud.text.get_slice("\n", 2).begins_with("Food [E] (5): Bread 1, Carrot Stick 3"), "then the bar shows the turns until you can eat again (%s)" % main._hud.text.get_slice("\n", 2))
	for i in 4:
		press(main, KEY_SPACE)
	turn = main.turn
	press(main, KEY_E)
	check(main.turn == turn and main.food.carrot_stick == 3 and main.log_lines.back() == "You can eat again in 1 turn.", "4 turns later you can't eat yet (%s)" % main.log_lines.back())
	press(main, KEY_SPACE)
	turn = main.turn
	press(main, KEY_E)
	check(main.turn == turn + 1 and main.food.carrot_stick == 2 and main.food.bread == 1, "5 turns later you can: missing 5 HP, a Carrot Stick")
	Keybinds.bind("eat", 0, KEY_F)
	player.hp = 20
	main.eat_wait = 0
	press(main, KEY_E)
	check(main.food.bread == 1, "E does nothing once F eats")
	press(main, KEY_F)
	check(main.food.bread == 0, "F eats")
	Keybinds.reset()
	main.food = Farm.none(Farm.FOODS)
	main.eat_wait = 0
	turn = main.turn
	press(main, KEY_E)
	check(main.turn == turn and main.log_lines.back() == "You have no food. Cook some at a crafting table in your base.", "no food, nothing to eat")
	# Dying in the dungeon loses the food you carry.
	main.food = {bread = 2, carrot_stick = 0, hot_potato = 1}
	player.hp = 1
	player.take_damage(5)
	check(main.state == main.State.DEAD and Farm.total(main.food) == 0 and main.log_lines.has("You lost the 2 Bread and 1 Hot Potato you were carrying."), "dying in the dungeon loses the food you carry")
	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp

	# The farmer: he may be visiting when you're back from the dungeon.
	main.farmer_chance = 1.0
	main._hook_up()
	var at: Vector2i = main.farmer
	check(at != main.NOWHERE and main._dist(at, main.spawn_point) <= Farm.FARMER_NEAR, "at a 100%% chance he's visiting when you're back, near where you appear (%s)" % at)
	var open := true
	for x in range(at.x - 1, at.x + 2):
		for y in range(at.y - 1, at.y + 2):
			open = open and main.floor_cells.has(Vector2i(x, y))
	check(open and not main.planted.has(at) and main._cheb(at, main.stairs) > 1, "he stands with ground all around him, so he's never in the way")
	check(main.astar.is_point_solid(at) and main._raid_cost(at) == 0.0 and not main._can_land(at) and main._build_action(at) == "", "enemies and raiders can't walk through him, Dash can't land on him, and nothing is built on him")
	check(main.log_lines.back() == "The farmer is visiting! Walk into him to buy seeds and sell your crops.", "the log says he's here (%s)" % main.log_lines.back())
	check(Base.load_changes(path).farmer == at, "he's saved")
	main.farmer_chance = 0.0
	main._new_floor()
	check(main.farmer == at, "so he's still there if you quit and come back")
	# Walking into him opens his stall. The first time, he gives you seeds.
	main.seeds = Farm.none(Farm.SEEDS)
	main.crops.wheat = 4
	main.crops.carrot = 0
	player.coins = 5
	player.place(at + Vector2i.LEFT)
	turn = main.turn
	press(main, KEY_RIGHT)
	var stall = main._farmer_ui
	check(main.state == main.State.FARMER and stall.visible and main.turn == turn and player.grid_pos == at + Vector2i.LEFT, "walking into him opens his stall, and no turn passes")
	check(main.met_farmer and main.seeds == {wheat = 3, carrot = 1, potato = 1, sapling = 0}, "the first time, he gives you 3 wheat seeds, 1 carrot seed and 1 potato seed")
	check(main.log_lines.has("The farmer gives you 3 wheat seeds, 1 carrot seed and 1 potato seed to get you started."), "and says so")
	press(stall, KEY_1)
	check(main.seeds.wheat == 4 and player.coins == 3, "1 buys a wheat seed for 2 coins")
	stall.trade(3, true)
	check(main.seeds.sapling == 1 and player.coins == 0, "with Shift, as many saplings as you can pay for: 1 for 3 coins")
	stall.trade(1)
	check(main.seeds.carrot == 1 and player.coins == 0, "no coins, no seeds")
	press(stall, KEY_5)
	check(main.crops.wheat == 3 and player.coins == 1, "5 sells a wheat for 1 coin")
	stall.trade(4, true)
	check(main.crops.wheat == 0 and player.coins == 4, "with Shift, he buys all of it")
	stall.trade(5)
	check(player.coins == 4, "no carrots, nothing to sell")
	stall.trade(2, true)
	check(main.seeds.potato == 3 and player.coins == 0, "with Shift, 4 coins buy 2 potato seeds")
	saved = Base.load_changes(path)
	check(saved.seeds == main.seeds and saved.crops == main.crops and saved.met_farmer, "it's all saved")
	press(stall, KEY_ESCAPE)
	check(main.state == main.State.PLAYER_TURN and not stall.visible, "Esc leaves his stall")
	var seeds_now: Dictionary = main.seeds.duplicate()
	press(main, KEY_RIGHT)
	check(main.state == main.State.FARMER and main.seeds == seeds_now, "his seeds are a gift only once")
	stall._close()
	# He goes home when you go down the portal, and isn't always there.
	player.place(main.stairs + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	check(main.depth == 6 and Base.load_changes(path).farmer == null, "he leaves when you go down the portal")
	main._hook_up()
	check(main.farmer == main.NOWHERE, "at a 0% chance he doesn't come")

	# Building where a tree was: the campfire is still there when the base
	# loads again (and the tree doesn't come back).
	var stump: Vector2i = main.NOWHERE
	for c in main.base_props:
		if stump == main.NOWHERE and main.base_props[c] == "tree" and Base.tile(c) == "T" and main.floor_cells.has(c + Vector2i.LEFT):
			stump = c
	player.place(stump + Vector2i.LEFT)
	press(main, KEY_RIGHT)
	bar.pick_kind("campfire")
	main.wood = 10
	check(main._build_at(stump) and main.base_props.get(stump) == "campfire", "a campfire built where a tree was")
	main._new_floor()
	check(main.built.get(stump, {}).get("kind", "") == "campfire" and main.base_props.get(stump) == "campfire", "is still there when the base loads again")

	# Odd things in the save are skipped, and an older save has no farming.
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 3, wood = 5}))
	f.close()
	main._new_floor()
	check(main.wood == 5 and Farm.total(main.seeds) == 0 and main.planted.is_empty() and main.farmer == main.NOWHERE, "an older save loads with nothing planted and no seeds")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({planted = [{cell = [12, 10], seed = "banana"}, {cell = [13, 10], seed = "wheat", grown = 99}, {cell = "x", seed = "wheat"}],
		seeds = {wheat = -4, carrot = "x", potato = 2}, food = {bread = 1.0}, farmer = [1], away = "yes", trees = [[1], "x"]}))
	f.close()
	saved = Base.load_changes(path)
	check(saved.planted == {Vector2i(13, 10): {seed = "wheat", grown = Farm.GROW}} and saved.seeds == {wheat = 0, carrot = 0, potato = 2, sapling = 0}, "odd plants and seeds are skipped (%s, %s)" % [saved.planted, saved.seeds])
	check(saved.food.bread == 1 and saved.farmer == null and not saved.away and saved.trees.is_empty(), "and so are an odd farmer, trees and away")
	check(Base.reset_save(path) and Base.load_changes(path).planted.is_empty() and Farm.total(Base.load_changes(path).crops) == 0, "Reset base progress takes what you planted and your crops")

	DirAccess.remove_absolute(path)
	bar.pick_kind("wall")
	main.depth = 0
	main.return_depth = 0
	main._new_floor()
	main.state = main.State.PLAYER_TURN
	player.max_hp = max_hp
	player.hp = max_hp
	player.xp_to_next = xp_to_next


## A free tile next to `cell` (up, down, left or right) to stand on: open
## ground with no enemy on it, and not the stairs. NOWHERE if there's none.
func beside(main, cell: Vector2i) -> Vector2i:
	for d in main.DIRS:
		var n: Vector2i = cell + d
		if main.floor_cells.has(n) and main._enemy_at(n) == null and n != main.stairs:
			return n
	return main.NOWHERE


## True if two colours are the same, as far as a minimap pixel can tell.
func same_color(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01 and absf(a.a - b.a) < 0.01


## Regions of the overworld, made for arrivals on every side and in the
## corners, with and without an arena: the right size, open ground where you
## arrive, nothing cut off, structures with their guards and chests, packs
## of enemies, paths, trees, rocks, ore and ponds, and either the Cow's arena
## or a portal home far off in the open. Then where you arrive from the map
## next to it, and what's in each kind of chest.
func check_overworld_maps() -> void:
	var size: Vector2i = Overworld.SIZE
	var region := Rect2i(Vector2i.ZERO, size)
	var arrivals := [Vector2i(0, 40), Vector2i(size.x - 1, 12), Vector2i(60, 0), Vector2i(9, size.y - 1),
		Vector2i(0, 0), Vector2i(size.x - 1, size.y - 1), Vector2i(size.x - 1, 36), Vector2i(0, size.y - 1)]
	var any_water := false
	var last_rows := []
	for i in arrivals.size():
		var arrive: Vector2i = arrivals[i]
		var with_arena := i % 2 == 0
		var world := Overworld.generate(arrive, with_arena)
		var rows: Array = world.rows
		last_rows = rows
		var map := Overworld.read(rows)
		check(not map.is_empty(), "a region is %s tiles of ground, walls and things standing on it" % size)
		if map.is_empty():
			continue
		var count := {}
		for row in rows:
			for ch in row:
				count[ch] = count.get(ch, 0) + 1
		var clear := true
		for y in range(-Overworld.CLEAR, Overworld.CLEAR + 1):
			for x in range(-Overworld.CLEAR, Overworld.CLEAR + 1):
				var c := arrive + Vector2i(x, y)
				if region.has_point(c) and not map.floor.has(c):
					clear = false
		check(clear, "open ground all round where you arrive (%s)" % arrive)
		var grid := rows.map(func(r): return Array(r.split("")))
		check(Overworld._all_connected(grid, arrive), "you can reach all the ground from where you arrive at %s (clearing trees, rocks and ore on the way)" % arrive)

		# Structures: off the edges, apart, away from you, one of each at least.
		var sites: Array = world.sites
		var normal := sites.filter(func(s): return s.kind != "arena")
		check(normal.size() >= Overworld.SITE_COUNT.x and normal.size() <= Overworld.SITE_COUNT.y, "%d to %d structures in a region (%d)" % [Overworld.SITE_COUNT.x, Overworld.SITE_COUNT.y, normal.size()])
		check(Overworld.KINDS.all(func(k): return normal.any(func(s): return s.kind == k)), "a ruined tower, a bandit camp, a crypt and an overgrown farm at least (%s)" % [normal.map(func(s): return s.kind)])
		var inner := region.grow(-Overworld.EDGE)
		var placed := true
		for a in sites:
			var far := Overworld.ARENA_FROM if a.kind == "arena" else Overworld.SITE_FROM
			if not inner.encloses(a.rect) or Overworld._dist(arrive, arrive.clamp(a.rect.position, a.rect.end - Vector2i.ONE)) < far:
				placed = false
			for b in sites:
				if a != b and a.rect.grow(Overworld.GAP).intersects(b.rect):
					placed = false
		check(placed, "structures stay off the edges of the map, apart, and away from where you arrive")
		check(normal.all(func(s): return map.walls.values().has(Overworld.SITES[s.kind].wall)), "with their own walls")

		# A chest at the heart of each, and a few in the open.
		var chests: Dictionary = world.chests
		var hearts := true
		for s in normal:
			var inside: Array = chests.keys().filter(func(c): return s.rect.has_point(c))
			if inside.size() != 1 or chests[inside[0]].kind != s.kind or rows[inside[0].y][inside[0].x] != Overworld.CHEST:
				hearts = false
		check(hearts, "every structure has one chest inside")
		var wild: Array = chests.keys().filter(func(c): return chests[c].kind == "wild")
		check(wild.size() >= 1 and wild.size() <= Overworld.WILD_CHESTS and wild.all(func(c): return Overworld._dist(c, arrive) >= Overworld.CHEST_FROM), "and a few lie out in the open (%d)" % wild.size())
		check(chests.values().all(func(ch): return not ch.open) and map.chests.size() == chests.size(), "they're all shut")

		# Guards in the structures, packs in the open, no two on one tile.
		var guards: Array = world.guards
		var guarded := guards.all(func(g): return map.floor.has(g.cell) and normal.any(func(s): return s.kind == g.kind and s.rect.has_point(g.cell)))
		var crypt_elite := normal.filter(func(s): return s.kind == "crypt").all(func(s): return guards.any(func(g): return g.elite and s.rect.has_point(g.cell)))
		check(guarded and guards.size() >= normal.size() * 3 and crypt_elite, "guards stand inside every structure, with an elite in each crypt (%d)" % guards.size())
		var packs: Array = world.packs
		var roaming := packs.all(func(p): return p.size() >= 1 and p.size() <= Overworld.PACK_SIZE.y and p.all(func(c): return map.floor.has(c)) and Overworld._dist(p[0], arrive) >= Overworld.PACK_FROM)
		check(packs.size() >= Overworld.PACKS / 2 and roaming, "packs of enemies roam the open, away from where you arrive (%d)" % packs.size())
		var cells := guards.map(func(g): return g.cell)
		for p in packs:
			cells.append_array(p)
		if world.boss != Overworld.NOWHERE:
			cells.append(world.boss)
		var one_each := {}
		for c in cells:
			one_each[c] = true
		check(one_each.size() == cells.size() and not one_each.has(arrive), "no two enemies on one tile, and none where you arrive")

		# The way home.
		if with_arena:
			check(world.arena.has_area() and world.arena.has_point(world.boss) and map.floor.has(world.boss) and world.portal == Overworld.NOWHERE, "with an arena, the Cow waits in it, and there's no portal until it's beaten")
		else:
			check(not world.arena.has_area() and world.boss == Overworld.NOWHERE and map.floor.has(world.portal) and Overworld._dist(world.portal, arrive) >= Overworld.PORTAL_FROM, "without one, a portal home stands far off in the open (%d steps)" % Overworld._dist(world.portal, arrive))

		# Paths, and things to gather.
		var paths := 0
		for y in size.y:
			for x in size.x:
				if rows[y][x] == ":" and not sites.any(func(s): return s.rect.has_point(Vector2i(x, y))):
					paths += 1
		check(paths > 0, "dirt paths lead between the structures")
		check(count.get("T", 0) >= 500 and count.get("R", 0) >= Overworld.ROCKS / 2 and count.get("I", 0) >= Overworld.ORE_VEINS, "trees, rocks and ore to gather (%s)" % [count])
		any_water = any_water or count.get("~", 0) > 0
	check(any_water, "and ponds")
	check(Overworld.read(["..."]).is_empty() and Overworld.read("rows").is_empty(), "a map of the wrong size doesn't read")
	var odd := last_rows.duplicate()
	odd[5] = "?" + odd[5].substr(1)
	check(Overworld.read(odd).is_empty(), "nor one with an odd tile")

	# Where you arrive.
	var land: Rect2i = Base.all_land()
	check(land == Rect2i(-Base.PLOT, Base.PLOT * 3), "all your land is the 9 plots (%s)" % land)
	check(Overworld.arrival(Vector2i(land.end.x - 1, land.position.y), Vector2i.RIGHT, land) == Vector2i.ZERO, "off the top of your land's east edge, you arrive at the top of a region's west edge")
	check(Overworld.arrival(Vector2i(land.position.x, land.end.y - 1), Vector2i.LEFT, land) == Vector2i(size.x - 1, size.y - 1), "off the bottom of its west edge, at the bottom of the east edge")
	check(Overworld.arrival(Vector2i(land.position.x + land.size.x / 2, land.end.y - 1), Vector2i.DOWN, land) == Vector2i(size.x / 2, 0), "off the middle of its south edge, in the middle of the north edge")
	check(Overworld.arrival(Vector2i(size.x - 1, 20), Vector2i.RIGHT, region) == Vector2i(0, 20) and Overworld.arrival(Vector2i(30, 0), Vector2i.UP, region) == Vector2i(30, size.y - 1), "off a region's edge, on the far side of the next one, just as far along")
	check(Overworld.arrival(Vector2i(size.x - 1, size.y - 1), Vector2i.DOWN, region) == Vector2i(size.x - 1, 0), "and from a corner, in the corner next to it")

	# What's in the chests, in a region as strong as depth 7.
	var s := 7
	var tower := Overworld.chest_loot("tower", s)
	check(tower.coins == 4 + s and tower.card and tower.materials.is_empty(), "a ruined tower's chest: coins and a card to pick (%s)" % [tower])
	var camp := Overworld.chest_loot("camp", s)
	check(camp.coins == 3 + s / 2 and camp.materials.steel == 2 + s / 4 and camp.materials.stone in [2, 3, 4] and not camp.card, "a bandit camp's: coins, steel and stone (%s)" % [camp])
	var crypt := Overworld.chest_loot("crypt", s)
	check(crypt.coins == 3 + s / 2 and crypt.materials == {obsidian = 1 + s / 6}, "a crypt's: coins and obsidian (%s)" % [crypt])
	var farm := Overworld.chest_loot("farm", s)
	check(farm.coins in [1, 2, 3] and farm.seeds.size() == 2 and farm.seeds.values().all(func(n): return n in [2, 3]) and farm.seeds.keys().all(func(k): return Farm.SEEDS.has(k)) \
		and farm.food.size() == 1 and Farm.FOODS.has(farm.food.keys()[0]) and farm.food.values()[0] in [1, 2], "an overgrown farm's: a few coins, two kinds of seeds and some food (%s)" % [farm])
	var open := Overworld.chest_loot("wild", s)
	check(open.coins >= 2 + s / 3 and open.coins <= 4 + s / 3 and open.materials.wood in [3, 4, 5, 6] and open.materials.size() <= 2, "one in the open: coins, wood and maybe what enemies drop (%s)" % [open])
	check(Overworld.chest_place("crypt") == "the chest in the crypt" and Overworld.chest_place("wild") == "a chest lying in the open", "the log names where a chest stands")


## The overworld in play. Walking off the edge of land you bought asks
## first, then starts a run out there (not in a raid); its enemies are as
## strong as your level; trees and chests give what you carry home; a ruined
## tower's chest gives a card to pick; walking off a region's edge goes on to
## a tougher one, without healing; beating the Cow in its arena opens the
## portal home; the portal takes you home with everything, and the portal in
## your base carries the run on. Your base isn't saved while you're out.
## Saving and carrying on out there, and dying there.
func check_overworld(main) -> void:
	var player = main.player
	var stats: Dictionary = main.stats
	var ui = main._campfire_ui
	var east := Vector2i(1, 0)
	var chance: float = main.arena_chance
	var xp_to_next: int = player.xp_to_next
	var night_vision: bool = player.night_vision
	DirAccess.remove_absolute(main.base_save_path)
	RunSave.clear()
	main.state = main.State.PLAYER_TURN
	main.wishes = {}
	main.carried = {}
	main.carried_seeds = {}
	main.free_picks = 0
	main.depth = 0
	main.region = 0
	main.return_depth = 0
	main.run_depth = 0
	main.run_regions = 0
	player.level = 3
	player.xp_to_next = 100000  # no level-ups in the way
	player.max_hp = 40
	player.hp = 40
	player.revives = 0
	player.poison_turns = 0
	player.night_vision = false
	main._new_floor()
	main.wood = 100
	main._on_land_bought(east)
	clear_enemies(main)
	main.food = Farm.none(Farm.FOODS)
	main.food.bread = 2
	main._save_base()
	var edge := Vector2i(Base.plot_rect(east).end.x - 1, 9)
	main.base_props.erase(edge)  # open ground on the outer edge of your land
	main.floor_cells[edge] = true
	main.astar.set_point_solid(edge, false)
	player.place(edge)

	# Not during a raid.
	main.raid_wave = 1
	press(main, KEY_RIGHT)
	press(main, KEY_RIGHT)
	check(main.in_base() and player.grid_pos == edge and main.log_lines.back() == "You can't leave your land during a raid.", "you can't leave your land during a raid (%s)" % main.log_lines.back())
	main.raid_wave = 0

	# Walking off your land asks first.
	var turn: int = main.turn
	press(main, KEY_RIGHT)
	check(main.in_base() and player.grid_pos == edge and main.turn == turn, "walking off the edge of your land asks first, and no turn passes")
	check(main.log_lines.back() == "The overworld lies beyond your land: wild and dangerous. Walk that way again to head out. Only a portal brings you home.", "it says what's out there (%s)" % main.log_lines.back())
	press(main, KEY_SPACE)
	press(main, KEY_RIGHT)
	check(main.in_base() and main.log_lines.back().begins_with("The overworld lies beyond your land"), "after doing something else, it asks again")

	# Then out you go.
	var runs: int = stats.runs
	var regions: int = stats.regions
	press(main, KEY_RIGHT)
	var arrive: Vector2i = Overworld.arrival(edge, Vector2i.RIGHT, Base.all_land())
	check(main.in_overworld() and not main.in_base() and main.region == 1 and main.depth == 0, "walking that way again takes you out into the overworld")
	check(main.map_rect() == Rect2i(Vector2i.ZERO, Overworld.SIZE) and player.grid_pos == arrive and arrive.x == 0 and main.floor_cells.has(arrive), "you arrive on the west edge of a region, as far down it as you were on your land (%s)" % arrive)
	check(main.turn == 1 and stats.runs == runs + 1 and main.run_started() and main.run_regions == 1 and stats.regions == regions + 1, "it starts a run (turn %d), and the region counts" % main.turn)
	var foes: Array = main.enemies.filter(func(e): return not e.has_method("boss_turn"))
	check(main.ow_strength == player.level and foes.size() > 20 and foes.all(func(e): return e.stat_depth == player.level), "%d enemies, as strong as on depth %d, your level" % [foes.size(), player.level])
	check(not main.chests.is_empty() and main.is_big_floor() and main._minimap.visible, "chests, a camera that follows you and a minimap")
	var far := Vector2i(Overworld.SIZE.x - 1, arrive.y)
	check(main._ow_map.get_pixelv(arrive).a > 0 and main._ow_map.get_pixelv(far).a == 0.0, "the minimap shows what you've seen, and not the rest")
	var saved: Dictionary = Base.load_changes(main.base_save_path)
	check(saved.away and Farm.total(saved.food) == 0 and main.food.bread == 2, "your base is saved as you left it, and your food goes with you")
	check(hud_top(main).contains("Overworld region 1"), "the bar says where you are (%s)" % hud_top(main))
	check(main.log_lines.has("You head out into the overworld. Its enemies are as strong as on depth %d." % player.level) and main.log_lines.has("Walk off any edge of the map to travel on to a new region."), "the log says what's out here (%s)" % [main.log_lines.slice(-4)])
	check(main.log_lines.has("The Cow waits in an arena out here. Beat it, and a portal home opens there.") == main.arena.has_area(), "and whether the Cow's arena or a portal leads home")

	# Your base isn't saved out here.
	var base_text := FileAccess.get_file_as_string(main.base_save_path)
	clear_enemies(main)  # the rest is easier without them
	press(main, KEY_SPACE)
	main._save_base()
	check(FileAccess.get_file_as_string(main.base_save_path) == base_text, "your base isn't saved while you're out")

	# Chopping a tree: you carry the wood home.
	var tree: Vector2i = main.NOWHERE
	for c in main.base_props:
		if tree == main.NOWHERE and main.base_props[c] == "tree" and beside(main, c) != main.NOWHERE:
			tree = c
	var stand := beside(main, tree)
	player.place(stand)
	var wood_home: int = main.wood
	var chop: int = Base.YIELDS.tree[1] + Cards.LUMBERJACK * player.stacks("lumberjack")
	press(main, ARROW_KEYS[tree - stand])
	check(main.carried.get("wood", 0) == chop and main.wood == wood_home and main.floor_cells.has(tree) and not main.base_props.has(tree), "chopping a tree out here: you carry its wood home (%s)" % [main.carried])
	check(FileAccess.get_file_as_string(main.base_save_path) == base_text, "and your base isn't saved")

	# Chests.
	var chest: Vector2i = main.NOWHERE
	for c in main.chests:
		if chest == main.NOWHERE and beside(main, c) != main.NOWHERE:
			chest = c
	var at := beside(main, chest)
	var key: int = ARROW_KEYS[chest - at]
	player.place(at)
	var s: int = main.ow_strength
	main.chests[chest] = {kind = "camp", open = false}
	var coins: int = player.coins
	var opened: int = stats.chests
	turn = main.turn
	press(main, key)
	check(main.chests[chest].open and main.turn == turn + 1 and player.grid_pos == at, "walking into a chest opens it, and takes a turn")
	check(player.coins == coins + 3 + s / 2 and main.carried.get("steel", 0) == 2 + s / 4 and main.carried.get("stone", 0) in [2, 3, 4] and stats.chests == opened + 1, "a bandit camp's chest: coins, and steel and stone to carry home (%s)" % [main.carried])
	check(main.log_lines.any(func(line): return line.begins_with("You open the chest in the bandit camp: %d coins, " % (3 + s / 2))), "the log says what was in it (%s)" % [main.log_lines.slice(-2)])
	check(not main.seen_cells.has(chest) or not same_color(main._ow_map.get_pixelv(chest), Overworld.COLORS[Overworld.CHEST]), "an open chest isn't gold on the minimap")
	turn = main.turn
	press(main, key)
	check(main.turn == turn and main.log_lines.back() == "This chest is empty.", "an open chest is empty, and no turn passes")
	main.chests[chest] = {kind = "tower", open = false}
	var cards: int = player.card_stacks.values().reduce(func(a, b): return a + b, 0)
	coins = player.coins
	press(main, key)
	check(player.coins == coins + 4 + s and main.free_picks == 1 and main.state == main.State.LEVEL_UP and main._level_ui.visible and main._level_ui._title.text == "Treasure! Pick a card", "a ruined tower's chest: coins and a card to pick (%s)" % main._level_ui._title.text)
	main._level_ui._pick(0)
	check(main.free_picks == 0 and main.state == main.State.PLAYER_TURN and player.card_stacks.values().reduce(func(a, b): return a + b, 0) == cards + 1, "you pick one, and play on")
	main.chests[chest] = {kind = "farm", open = false}
	var food: int = Farm.total(main.food)
	press(main, key)
	var got: int = Farm.total(main.carried_seeds)
	check(main.carried_seeds.size() == 2 and got >= 4 and got <= 6 and Farm.total(main.food) - food in [1, 2], "an overgrown farm's chest: seeds to carry home, and food for your bag (%s)" % [main.carried_seeds])
	main.chests[chest] = {kind = "crypt", open = false}
	press(main, key)
	check(main.carried.get("obsidian", 0) == 1 + s / 6, "a crypt's chest: obsidian (%s)" % [main.carried])
	main.chests[chest] = {kind = "wild", open = false}
	var wood: int = main.carried.wood
	press(main, key)
	check(main.carried.wood - wood in [3, 4, 5, 6] and main.log_lines.any(func(line): return line.begins_with("You open a chest lying in the open: ")), "a chest in the open: wood, and maybe more (%s)" % [main.carried])

	# Night Vision lights up the whole region.
	player.night_vision = true
	main._update_fov()
	check(main.visible_cells.size() == Overworld.SIZE.x * Overworld.SIZE.y and main.seen_cells.size() == main.visible_cells.size(), "Night Vision lights up the whole region (%d tiles)" % main.visible_cells.size())
	player.night_vision = false
	main._update_fov()
	check(main.visible_cells.size() < 1000, "and without it you see what's around you")
	player.night_vision = true
	main._update_fov()
	check(main.visible_cells.size() == Overworld.SIZE.x * Overworld.SIZE.y, "lit again with it")
	player.night_vision = false
	main._update_fov()

	# Walking off a region's edge: on to a new one, a depth tougher.
	var out := Vector2i(Overworld.SIZE.x - 1, 20)
	main.base_props.erase(out)
	main.ow_walls.erase(out)
	main.chests.erase(out)
	main.floor_cells[out] = true
	player.place(out)
	player.hp = player.max_hp - 10
	player.natural_counter = 0
	player.regen_every = 0
	var hp: int = player.hp
	var carried: Dictionary = main.carried.duplicate()
	turn = main.turn
	press(main, KEY_RIGHT)
	check(main.region == 1 and main.turn == turn and main.log_lines.back() == "Walk that way again to travel on to a new region. You can't come back to this one, and the next one is tougher.", "walking off a region's edge asks first (%s)" % main.log_lines.back())
	press(main, KEY_RIGHT)
	check(main.region == 2 and main.run_regions == 2 and player.grid_pos == Vector2i(0, 20) and main.turn == turn + 1, "walking that way again: a new region, and you arrive on its west edge (%s)" % player.grid_pos)
	check(main.ow_strength == player.level + Overworld.REGION_STEP and main.log_lines.has("You travel on to region 2 of the overworld. Its enemies are as strong as on depth %d." % main.ow_strength), "its enemies are a depth stronger (%d)" % main.ow_strength)
	check(player.hp == hp and main.carried == carried and main.chests.values().all(func(c): return not c.open), "no healing on the way, you still carry what you found, and its chests are full")

	# The Cow's arena: beat it, and the portal home opens in the middle.
	main.arena_chance = 1.0
	main._new_region(Vector2i(0, 36))
	var cow = main._boss()
	check(main.arena.has_area() and cow != null and main.arena.has_point(cow.grid_pos) and main.stairs == main.NOWHERE, "a region with an arena: the Cow waits in it, and there's no portal yet")
	check(cow != null and cow.max_hp == 20 + 8 * maxi(main.ow_strength, Raids.BOSS_MIN_DEPTH), "the Cow is as strong as a raid's, as on depth %d at least" % Raids.BOSS_MIN_DEPTH)
	if cow:
		cow.take_damage(cow.hp)
	check(main.arena.has_point(main.stairs) and main.floor_cells.has(main.stairs) and Vector2(main.stairs).distance_to(main.arena.get_center()) <= 1.5, "beating it opens the portal home in the middle of the arena (%s)" % main.stairs)
	check(main.log_lines.has("The Cow is beaten! A portal home opens in the middle of the arena.") and same_color(main._ow_map.get_pixelv(main.stairs), main.LAND_COLORS.portal), "the log says so, and it's on the minimap")
	main.arena_chance = 0.0
	main._new_region(Vector2i(0, 36))
	main.arena_chance = chance
	check(not main.arena.has_area() and main._boss() == null and main.floor_cells.has(main.stairs) and Overworld._dist(main.stairs, Vector2i(0, 36)) >= Overworld.PORTAL_FROM, "a region without one: a portal home stands far off in the open")

	# The portal home: what you carried is yours now, and the run goes on.
	clear_enemies(main)
	var portal: Vector2i = main.stairs
	at = beside(main, portal)
	player.place(at)
	var seed: String = Farm.SEEDS.keys()[0]
	main.carried = {wood = 5, stone = 2}
	main.carried_seeds = {seed: 3}
	main.food = Farm.none(Farm.FOODS)
	main.food.bread = 2
	var home: Dictionary = Base.load_changes(main.base_save_path)
	runs = stats.runs
	press(main, ARROW_KEYS[portal - at])
	check(main.in_base() and main.region == 0 and main.depth == 0 and main.return_depth == 0, "the portal takes you home")
	check(main.wood == home.wood + 5 and main.materials.stone == home.materials.stone + 2 and main.seeds[seed] == home.seeds[seed] + 3 and main.carried.is_empty() and main.carried_seeds.is_empty(), "with what you carried: yours to build and plant with now")
	saved = Base.load_changes(main.base_save_path)
	check(main.food.bread == 2 and saved.food.bread == 2 and saved.wood == main.wood and saved.materials.stone == main.materials.stone and saved.seeds[seed] == main.seeds[seed] and not saved.away, "your food goes back in the larder, and your base is saved with it all")
	check(main.log_lines.has("The portal takes you home with %s, %s and %s." % [Builds.amount("wood", 5), Builds.amount("stone", 2), Farm.amount(Farm.SEEDS, seed, 3)]), "the log says what you brought (%s)" % [main.log_lines.slice(-3)])
	sit_by_fire(main)
	ui._pick(0)
	var lines: Array = texts(ui._stories)
	check(lines.has("Overworld regions") and lines.has("Regions explored") and lines.has("Chests opened") and lines.has(str(stats.chests)) and lines.has(str(stats.regions)), "Stories counts the regions and the chests (%s)" % [lines])
	press(ui, KEY_ESCAPE)
	press(ui, KEY_ESCAPE)
	turn = main.turn
	main._descend()
	check(main.depth == 1 and stats.runs == runs and main.turn == turn, "the run goes on: the portal in your base leads down to depth 1")

	# Saving: Play carries on out there just as it was.
	main.depth = 0
	main.region = 2
	main._new_region(Vector2i(0, 30))
	press(main, KEY_SPACE)
	for c in main.chests:
		if not main.chests[c].open:
			main.chests[c].open = true
			main._repaint(c)
			break
	main.carried = {stone = 2}
	main.carried_seeds = {seed: 1}
	main.free_picks = 1
	main._save_run()
	var game = load_game(main)
	check(game.in_overworld() and game.region == 2 and game.turn == main.turn and game.ow_strength == main.ow_strength and game.run_regions == main.run_regions, "Play carries on in the same region of the overworld, on the same turn")
	check(game.floor_cells == main.floor_cells and game.ow_ground == main.ow_ground and game.ow_walls == main.ow_walls and game.base_props == main.base_props, "with the same ground, walls, trees, rocks, ore, water, tents and graves")
	check(game.chests == main.chests and game.chests.values().any(func(c): return c.open) and game.stairs == main.stairs and game.arena == main.arena, "the same chests (the open one still open), and the way home where it was")
	check(game.seen_cells == main.seen_cells and game._ow_map.get_data() == main._ow_map.get_data(), "the places you've seen, on the minimap too")
	check(enemy_list(game) == enemy_list(main) and RunSave.unit_vars(game.player) == RunSave.unit_vars(player), "you and the enemies are just as you were")
	check(game.carried == main.carried and game.carried_seeds == main.carried_seeds and game.food == main.food, "and so is what you carry")
	check(game.state == game.State.LEVEL_UP and game._level_ui._title.text == "Treasure! Pick a card", "a card from a chest you hadn't picked yet is waiting")
	check(hud_top(game) == hud_top(main) and game.log_lines.back() == "Welcome back! Your run carries on in region 2 of the overworld.", "the bar reads the same, and the log says welcome back (%s)" % game.log_lines.back())
	game.free()
	main._camera.make_current()
	main._save_run()
	var code := SaveCode.make(main.base_save_path)
	var read := SaveCode.read(code)
	check(read.has("files") and SaveCode.describe(read.files) == "A run in region 2 of the overworld at level %d." % player.level, "a save code holds a run out here, and says so (%s)" % SaveCode.describe(read.get("files", {run = ""})))
	var run: Dictionary = main._run_save()
	run.overworld.rows = ["..#"]
	RunSave.save(run)
	game = load_game(main)
	check(game.in_overworld() and game.region == 2 and game.map_rect() == main.map_rect() and game.floor_cells.has(game.player.grid_pos) and not game.enemies.is_empty(), "a region that doesn't add up: you carry on in a new one")
	game.free()
	main._camera.make_current()

	# Dying out here: what you carried is lost, and the run is over.
	var stone_home: int = Base.load_changes(main.base_save_path).materials.stone
	main.carried = {stone = 3}
	main.carried_seeds = {seed: 2}
	main.free_picks = 1
	main._save_run()
	player.revives = 0
	player.take_damage(player.hp)
	check(main.state == main.State.DEAD and main.carried.is_empty() and main.carried_seeds.is_empty() and main.free_picks == 0 and Farm.total(main.food) == 0, "dying out here loses what you carried")
	check(main.log_lines.any(func(line): return line.begins_with("You died in region 2 of the overworld at level %d." % player.level)), "the log says where you died")
	check(stats.last.region == 2 and Stats.last_run(stats).begins_with("Died in the overworld at level %d" % player.level), "Stories: the last run ended in the overworld (%s)" % Stats.last_run(stats))
	check(not RunSave.exists() and Base.load_changes(main.base_save_path).materials.stone == stone_home, "the run is over, and nothing you carried reached your base")

	main.state = main.State.PLAYER_TURN
	player.hp = player.max_hp
	player.level = 1
	player.xp_to_next = xp_to_next
	player.night_vision = night_vision
	main.region = 0
	main.depth = 0
	main.return_depth = 0
	main.run_depth = 0
	main.run_regions = 0
	main.arena_chance = chance
	main.food = Farm.none(Farm.FOODS)
	DirAccess.remove_absolute(main.base_save_path)
	main._new_floor()
	RunSave.clear()
