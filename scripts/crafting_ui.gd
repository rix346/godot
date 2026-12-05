extends "res://scripts/level_up_ui.gd"
## The crafting table in your base: cook the crops you grew into food to take
## into the dungeon (see farm.gd). Each food is a card: click it or press
## 1-3 to cook one, and hold Shift to cook as many as your crops make. Esc or
## Leave closes it. main.gd takes the crops and adds the food.
## Reuses the card look from level_up_ui.gd.

signal cooked(food: String, count: int)
signal closed

const Farm := preload("res://scripts/farm.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const FRAMES := {bread = "rare", carrot_stick = "common", hot_potato = "common"}  # which card frame each food gets
const GREY := Color(0.85, 0.85, 0.85)

var _crops := {}  # main.gd's: crop -> how many you have
var _food := {}  # main.gd's: food -> how many you have
var _note: Label
var _leave: Button


func _ready() -> void:
	super()
	var box := _row.get_parent()
	_note = _label("", 16, GREY)
	_note.custom_minimum_size.x = 640  # wraps instead of stretching the screen
	box.add_child(_note)
	box.move_child(_note, 1)  # right under the title
	_leave = _menu_button("Leave  [Esc]", _close)
	_leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_leave)


## `crops` and `food` are main.gd's own: it changes them as you cook, and the
## cards show the new counts.
func open(crops: Dictionary, food: Dictionary) -> void:
	_crops = crops
	_food = food
	_title.text = "Crafting table"
	_note.text = "Cook your crops into food to take into the dungeon, and eat it there with %s. Hold Shift to cook all you can." % Keybinds.label("eat")
	_rebuild(0)
	show()


## The cards with the counts as they are now, and the keyboard focus on card
## `focus` (or the next one you can cook, or Leave).
func _rebuild(focus: int) -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_cards = []
	for id in Farm.FOODS:
		var f: Dictionary = Farm.FOODS[id]
		var card := {id = id, name = f.name, type = "food", rarity = FRAMES[id], subtitle = "HEALS %d HP" % f.heal}
		_cards.append(card)
		var text := "Takes %s.\n\nYou have %s and %s." % [Farm.amount(Farm.CROPS, f.crop, f.needs),
			Farm.amount(Farm.CROPS, f.crop, _crops.get(f.crop, 0)), Farm.amount(Farm.FOODS, id, _food.get(id, 0))]
		var b := _make_card(_cards.size() - 1, card, null, 1.0, true, text)
		if Farm.can_cook(_crops, id) == 0:
			b.modulate.a = 0.4
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.focus_mode = Control.FOCUS_NONE
		_row.add_child(b)
	_focus.call_deferred(focus)


func _focus(i: int) -> void:
	if not visible:
		return
	for n in _cards.size():
		var b := _row.get_child((i + n) % _cards.size()) as Button
		if b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return
	_leave.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
		return
	super(event)


## A click or a number key: cook one, or all you can with Shift held.
func _pick(i: int) -> void:
	cook(i, Input.is_key_pressed(KEY_SHIFT))


## Cooks one of food card `i`, or with `all` as many as your crops make.
## Nothing happens if you don't have the crops for one.
func cook(i: int, all := false) -> void:
	if not visible or i >= _cards.size():
		return
	var id: String = _cards[i].id
	var n := Farm.can_cook(_crops, id)
	if n == 0:
		return
	cooked.emit(id, n if all else 1)
	_rebuild(i)


func _close() -> void:
	if not visible:
		return
	hide()
	closed.emit()
