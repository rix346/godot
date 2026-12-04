extends "res://scripts/level_up_ui.gd"
## Every card in the game in one scrolling grid, then every wish. Click one
## (or arrows and Enter) to take it; the grid stays open so you can take more.
## The buttons under it add COINS coins, and wood, stone and obsidian
## (MATERIALS). Esc or Close shuts it. Cards you can't take right now are
## dimmed, with the reason.

signal taken(card: Dictionary)
signal wished(wish: Dictionary)
signal coins_added(amount: int)
signal materials_added(material: String, amount: int)
signal closed

const Wishes := preload("res://scripts/wishes.gd")
const COINS := 100
const MATERIALS := {wood = 100, stone = 50, obsidian = 10}

const SCALE := 0.8  # cards drawn at 80% of the level-up size
const COLUMNS := 5
const GAP := 12

var _player
var _scroll: ScrollContainer
var _grid: GridContainer
var _close_button: Button
var _coins_button: Button
var _wishes := {}  # main.gd's wish id -> times made, to show the counts


func _ready() -> void:
	super()
	(get_child(0) as ColorRect).color.a = 0.9  # darker than level-up: the grid covers the whole screen
	var box := _row.get_parent()
	_row.hide()  # the level-up row of 3 isn't used here
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(COLUMNS * (CARD_SIZE.x * SCALE + GAP) + 20, 560)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_scroll.add_child(_grid)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	box.add_child(buttons)
	_coins_button = _flat_button("+%d coins" % COINS)
	_coins_button.pressed.connect(_add_coins)
	buttons.add_child(_coins_button)
	for m in MATERIALS:
		var b := _flat_button("+%d %s" % [MATERIALS[m], m])
		b.pressed.connect(_add_material.bind(m))
		buttons.add_child(b)
	_close_button = Button.new()
	_close_button.text = "Close  [Esc]"
	_close_button.flat = true
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_button.add_theme_font_size_override("font_size", 20)
	_close_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	_close_button.add_theme_color_override("font_hover_color", Color(1.0, 0.84, 0.3))
	_close_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_close_button.pressed.connect(_close)
	buttons.add_child(_close_button)


func _flat_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func open(player, wishes := {}) -> void:
	_player = player
	_wishes = wishes
	_title.text = "Pick any card"
	_scroll.scroll_vertical = 0
	_rebuild()
	show()
	_focus_card.call_deferred(0)


func _rebuild() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_cards = Cards.POOL + Wishes.POOL
	for i in _cards.size():
		var card: Dictionary = _cards[i]
		var ok := _can_take(card)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var text := Wishes.describe(card, _wishes.get(card.id, 0)) if card.type == "wish" else ""
		var b := _make_card(i, card, _player, SCALE, false, text)
		cell.add_child(b)
		var note := _label("" if ok else _why_not(card), 12, Color(0.7, 0.7, 0.7))
		note.custom_minimum_size.y = 18
		cell.add_child(note)
		if not ok:
			b.modulate.a = 0.35
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.focus_mode = Control.FOCUS_NONE
		_grid.add_child(cell)


## Wishes can always be taken, as many times as you like.
func _can_take(card: Dictionary) -> bool:
	return card.type == "wish" or Cards.can_offer(_player, card)


## Why a card can't be taken right now.
func _why_not(card: Dictionary) -> String:
	if card.type == "weapon":
		return "Equipped"
	if card.type == "skill" and not _player.card_stacks.has(card.id):
		return "Skill bar full"
	return "Maxed out"


## Keyboard focus on card i, or the nearest card after it that can be taken.
func _focus_card(i: int) -> void:
	var cells := _grid.get_children()
	for n in cells.size():
		var b := cells[(i + n) % cells.size()].get_child(0) as Button
		if is_instance_valid(b) and b.is_inside_tree() and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return
	_close_button.grab_focus()


func _pick(i: int) -> void:
	if not visible or i >= _cards.size() or not _can_take(_cards[i]):
		return
	var keep := _scroll.scroll_vertical
	if _cards[i].type == "wish":
		wished.emit(_cards[i])
	else:
		taken.emit(_cards[i])
	_rebuild()
	_restore.call_deferred(i, keep)


func _restore(i: int, scroll: int) -> void:
	_scroll.scroll_vertical = scroll
	_focus_card(i)


func _add_coins() -> void:
	if visible:
		coins_added.emit(COINS)


func _add_material(m: String) -> void:
	if visible:
		materials_added.emit(m, MATERIALS[m])


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if not visible:
		return
	hide()
	closed.emit()
