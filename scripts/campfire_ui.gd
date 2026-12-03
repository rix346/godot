extends "res://scripts/level_up_ui.gd"
## The campfire in your base. Walk into it and pick one of three cards, with
## a click or keys 1-3:
## - Stories: your stats, from this run and every run before (see stats.gd).
## - Burn cards: pick cards you hold and burn them for wood (BURN_WOOD, by
##   rarity). main.gd takes the cards away and adds the wood.
## - Base upgrades: buying the land around your base. Not in yet.
## Esc or Back goes back to the three cards, then Esc or Leave closes it.
## Reuses the card look from level_up_ui.gd.

signal burned(cards: Array, wood: int)
signal closed

const Stats := preload("res://scripts/stats.gd")
const BURN_WOOD := {common = 1, rare = 2, epic = 3, legendary = 5}  # wood for burning a card
const SCALE := 0.7  # cards on the burn page are drawn at 70% of the level-up size
const COLUMNS := 6
const GAP := 10
const GREY := Color(0.85, 0.85, 0.85)
const WOOD := Color(0.85, 0.62, 0.36)
const FIRE := Color(1.0, 0.55, 0.3)  # cards picked to burn
## The three choices, drawn as cards. `rarity` only picks the card frame, and
## art/campfire_<id>.png is an optional picture for each.
const OPTIONS := [
	{id = "stories", name = "Stories", type = "campfire", subtitle = "YOUR RUNS", rarity = "rare",
		desc = "Think back on your runs: your levels, depths and best runs."},
	{id = "burn", name = "Burn cards", type = "campfire", subtitle = "FOR WOOD", rarity = "epic",
		desc = "Throw cards you hold into the fire for wood."},
	{id = "land", name = "Base upgrades", type = "campfire", subtitle = "MORE LAND", rarity = "legendary",
		desc = "Buy the land around your base to make it bigger. Coming soon."},
]

var _player
var _stats: Dictionary
var _run: Dictionary  # this run so far: {started, level, depth, kills, turns, coins}
var _wood := 0
var _page := ""  # "" for the three cards, or "stories" or "burn"
var _note: Label
var _stories: VBoxContainer
var _burn: VBoxContainer
var _burn_grid: GridContainer
var _burn_scroll: ScrollContainer
var _burn_button: Button
var _held := []  # the cards on the burn page, one for each copy you hold
var _marked := {}  # index in _held -> true, for the cards picked to burn
var _rings := []  # the fire-coloured frame around each card on the burn page, shown when it's picked
var _back: Button


func _ready() -> void:
	super()
	var box := _row.get_parent()
	_note = _label("", 16, GREY)
	_note.custom_minimum_size.x = 760  # wraps instead of stretching the screen
	box.add_child(_note)
	box.move_child(_note, 1)  # right under the title

	_stories = VBoxContainer.new()
	_stories.add_theme_constant_override("separation", 24)
	box.add_child(_stories)

	_burn = VBoxContainer.new()
	_burn.add_theme_constant_override("separation", 12)
	box.add_child(_burn)
	_burn_scroll = ScrollContainer.new()
	_burn_scroll.custom_minimum_size = Vector2(COLUMNS * (CARD_SIZE.x * SCALE + GAP) + 20, 470)
	_burn_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_burn_scroll.follow_focus = true
	_burn.add_child(_burn_scroll)
	_burn_grid = GridContainer.new()
	_burn_grid.columns = COLUMNS
	_burn_grid.add_theme_constant_override("h_separation", GAP)
	_burn_grid.add_theme_constant_override("v_separation", GAP)
	_burn_scroll.add_child(_burn_grid)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 48)
	box.add_child(buttons)
	_burn_button = _menu_button("", _burn_marked)
	buttons.add_child(_burn_button)
	_back = _menu_button("", _go_back)
	buttons.add_child(_back)


## Opens on the three cards. `run` is this run so far (see main.gd's
## _run_summary), and `wood` the wood you have.
func open(player, stats: Dictionary, run: Dictionary, wood: int) -> void:
	_player = player
	_stats = stats
	_run = run
	_wood = wood
	_show_page("")
	show()


## Every card you hold, one for each copy: your weapon, then your skills
## (each upgrade is a copy), then your passives.
static func held_cards(player) -> Array:
	var held := []
	if not player.weapon.is_empty():
		held.append(player.weapon)
	for type in ["skill", "passive"]:
		for c in Cards.POOL:
			if c.type == type:
				for n in player.card_stacks.get(c.id, 0):
					held.append(c)
	return held


func _can_choose(option: Dictionary) -> bool:
	match option.id:
		"stories":
			return true
		"burn":
			return not held_cards(_player).is_empty()
	return false  # base upgrades: coming soon


func _show_page(page: String) -> void:
	_page = page
	(get_child(0) as ColorRect).color.a = 0.9 if page == "burn" else 0.65  # the burn page covers the bar at the bottom too
	_row.visible = page == ""
	_stories.visible = page == "stories"
	_burn.visible = page == "burn"
	_burn_button.visible = page == "burn"
	_back.text = "Leave  [Esc]" if page == "" else "Back  [Esc]"
	match page:
		"":
			_title.text = "Campfire"
			_note.text = "The fire crackles. You have %d wood." % _wood
			_fill_options()
		"stories":
			_title.text = "Stories"
			_note.text = "You stare into the fire and think back on your runs."
			_fill_stories()
			_back.grab_focus.call_deferred()
		"burn":
			_title.text = "Burn cards"
			_note.text = "Pick the cards to burn. They're gone for the rest of this run. You have %d wood." % _wood
			_marked.clear()
			_burn_scroll.scroll_vertical = 0
			_fill_burn()
			_focus_burn_card.call_deferred(0)


func _fill_options() -> void:
	_clear(_row)
	_cards = OPTIONS
	for i in OPTIONS.size():
		var option: Dictionary = OPTIONS[i]
		var text: String = option.desc
		if option.id == "burn" and not _can_choose(option):
			text = "You have no cards to burn. Cards only last for one run, so a light hook brings them home."
		var b := _make_card(i, option, _player, 1.0, true, text)
		if not _can_choose(option):
			b.modulate = Color(0.55, 0.55, 0.55)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.focus_mode = Control.FOCUS_NONE
		_row.add_child(b)
	_focus_option.call_deferred()


## Keyboard focus on the first card you can pick, once the cards are on screen.
func _focus_option() -> void:
	if not visible or _page != "":
		return
	for b in _row.get_children():
		if b.focus_mode != Control.FOCUS_NONE and b.is_inside_tree() and not b.is_queued_for_deletion():
			b.grab_focus()
			return
	_back.grab_focus()


# --- Stories ---------------------------------------------------------------------

func _fill_stories() -> void:
	_clear(_stories)
	var columns := HBoxContainer.new()
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_theme_constant_override("separation", 56)
	_stories.add_child(columns)
	if _run.get("started", false):
		columns.add_child(_stat_column("This run", [
			["Level", _run.level], ["Deepest depth", _run.depth], ["Kills", _run.kills],
			["Turns", _run.turns], ["Coins", _run.coins]]))
	else:
		var waiting := _stat_column("This run", [])
		waiting.add_child(_text("Not started yet.\nWalk into the portal\nto begin one.", 16, GREY))
		columns.add_child(waiting)
	var s := _stats
	columns.add_child(_stat_column("Best run", [
		["Deepest depth", s.best_depth if s.best_depth > 0 else "-"], ["Highest level", s.best_level],
		["Most kills", s.best_kills], ["Most turns", s.best_turns]]))
	columns.add_child(_stat_column("All runs", [
		["Runs", s.runs], ["Enemies killed", s.kills], ["Bosses beaten", s.bosses],
		["Coins found", s.coins], ["Wishes made", s.wishes], ["Trees chopped", s.trees],
		["Cards burned", s.burned]]))
	var last := Stats.last_run(_stats)
	var line := _label("Last run: " + last if last != "" else "You haven't finished a run yet.", 16, GREY)
	line.custom_minimum_size.x = 760
	_stories.add_child(line)


## A gold heading over rows of [name, value].
func _stat_column(heading: String, rows: Array) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.add_child(_text(heading, 20, GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	for row in rows:
		var name_label := _text(row[0], 16, GREY)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(name_label)
		var value := _text(str(row[1]), 16, Color.WHITE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(value)
	column.add_child(grid)
	return column


## Text on one line (labels from _label wrap, which squeezes them in a grid).
func _text(text: String, font_size: int, col: Color) -> Label:
	var l := _label(text, font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


# --- Burn cards ------------------------------------------------------------------

func _fill_burn() -> void:
	_clear(_burn_grid)
	_held = held_cards(_player)
	_cards = _held
	_rings.clear()
	for i in _held.size():
		var card: Dictionary = _held[i]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var b := _make_card(i, card, _player, SCALE, false, card.desc)
		cell.add_child(b)
		var ring := Panel.new()
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var frame := StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = FIRE
		frame.set_border_width_all(4)
		frame.set_corner_radius_all(6)
		frame.set_expand_margin_all(4)
		ring.add_theme_stylebox_override("panel", frame)
		b.add_child(ring)
		_rings.append(ring)
		var note := _label("", 13, WOOD)
		note.custom_minimum_size.y = 18
		cell.add_child(note)
		_burn_grid.add_child(cell)
		_show_mark(i)
	_update_burn_button()


## Picks a card to burn, or puts it back.
func _toggle(i: int) -> void:
	if _marked.has(i):
		_marked.erase(i)
	else:
		_marked[i] = true
	_show_mark(i)
	_update_burn_button()


func _show_mark(i: int) -> void:
	var cell := _burn_grid.get_child(i)
	var wood: int = BURN_WOOD[_held[i].rarity]
	var marked := _marked.has(i)
	_rings[i].visible = marked
	var note := cell.get_child(1) as Label
	note.text = ("Burn for +%d wood" if marked else "+%d wood") % wood
	note.add_theme_color_override("font_color", FIRE if marked else WOOD)


## The wood the cards picked to burn give.
func _marked_wood() -> int:
	var total := 0
	for i in _marked:
		total += BURN_WOOD[_held[i].rarity]
	return total


func _update_burn_button() -> void:
	_burn_button.disabled = _marked.is_empty()
	if _marked.is_empty():
		_burn_button.text = "Pick cards to burn" if not _held.is_empty() else "No cards left to burn"
	else:
		_burn_button.text = "Burn %s for %d wood" % [Stats.count(_marked.size(), "card"), _marked_wood()]


func _burn_marked() -> void:
	if not visible or _page != "burn" or _marked.is_empty():
		return
	var cards := []
	var indexes := _marked.keys()
	indexes.sort()
	for i in indexes:
		cards.append(_held[i])
	var gained := _marked_wood()
	burned.emit(cards, gained)
	_wood += gained
	_marked.clear()
	_fill_burn()
	_note.text = "You burned %s for %d wood. You have %d wood." % [Stats.count(cards.size(), "card"), gained, _wood]
	_focus_burn_card.call_deferred(0)


## Keyboard focus on card i on the burn page (or the last one), or Back if
## there are none left.
func _focus_burn_card(i: int) -> void:
	if not visible or _page != "burn":
		return
	var cells := _burn_grid.get_children().filter(func(c): return not c.is_queued_for_deletion())
	if cells.is_empty():
		_back.grab_focus()
		return
	(cells[mini(i, cells.size() - 1)].get_child(0) as Button).grab_focus()


# --- Keys and leaving ------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_go_back()
	elif _page == "":
		super(event)  # 1-3 pick one of the three cards


## A click or key on card i: on the first page it opens that choice, on the
## burn page it picks that card to burn (or puts it back).
func _pick(i: int) -> void:
	if not visible:
		return
	if _page == "burn" and i < _held.size():
		_toggle(i)
	elif _page == "" and i < OPTIONS.size() and _can_choose(OPTIONS[i]):
		_show_page(OPTIONS[i].id)


func _go_back() -> void:
	if _page != "":
		_show_page("")
	else:
		_close()


func _close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
