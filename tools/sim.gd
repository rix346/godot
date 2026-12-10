extends SceneTree
# Headless smoke test: plays random turns and auto-picks cards.
const Keybinds := preload("res://scripts/keybinds.gd")
const Stats := preload("res://scripts/stats.gd")
const RunSave := preload("res://scripts/run_save.gd")


func _initialize():
	Keybinds.save_path = "user://sim_keys.json"  # not your real keys: the bot presses the default ones
	DirAccess.remove_absolute(Keybinds.save_path)
	Stats.save_path = "user://sim_stats.json"  # and not your real stats
	RunSave.save_path = "user://sim_run.json"  # or your real run
	DirAccess.remove_absolute(RunSave.save_path)
	var main = load("res://scenes/main.tscn").instantiate()
	main.base_save_path = "user://sim_base.json"  # not your real base: the bot can walk into trees and chop them
	DirAccess.remove_absolute(main.base_save_path)
	root.add_child(main)
	await process_frame
	var keys = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2, KEY_3, KEY_SPACE]
	var picks = 0
	for i in 3000:
		if main.state == main.State.DEAD:
			print("DEAD at turn ", main.turn, " depth ", main.depth, " lvl ", main.player.level)
			break
		if main.state == main.State.LEVEL_UP:
			main._level_ui._pick(randi() % main._level_ui._cards.size()); picks += 1
			continue
		if main.state == main.State.SHOP:
			var r = randf()
			if r < 0.4 and main._shop_ui._cards.size() > 0: main._shop_ui._pick(randi() % main._shop_ui._cards.size())
			elif r < 0.6: main._shop_ui._try_reroll()
			else: main._shop_ui._close()
			continue
		if main.state == main.State.WELL:
			if randf() < 0.5: main._well_ui._pick(randi() % main._well_ui._cards.size())
			else: main._well_ui._close()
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
		var ev = InputEventKey.new(); ev.pressed = true
		# bias toward nearest enemy / stairs
		ev.keycode = keys.pick_random()
		var tgt = main.stairs if main.stairs != main.NOWHERE else (main.enemies[0].grid_pos if main.enemies.size() else main.player.grid_pos)
		if randf() < 0.7:
			var p = main.astar.get_id_path(main.player.grid_pos, tgt)
			if p.size() > 1:
				var d = p[1] - main.player.grid_pos
				ev.keycode = {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}[d]
		main._unhandled_input(ev)
	print("turn ", main.turn, " depth ", main.depth, " lvl ", main.player.level, " picks ", picks, " hp ", main.player.hp, "/", main.player.max_hp, " coins ", main.player.coins, " wishes ", main.wishes, " stacks ", main.player.card_stacks)
	print(main._hud.text)
	print("stats ", main.stats)
	var base_path: String = main.base_save_path
	main.free()  # it saves the stats as it goes, so the files are removed after
	for path in [base_path, Stats.save_path, RunSave.save_path]:
		DirAccess.remove_absolute(path)
	quit()
