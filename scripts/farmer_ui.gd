extends "res://scripts/level_up_ui.gd"
## The farmer, while he's visiting your base: he sells seeds and saplings for
## coins, and buys your crops (see farm.gd). Each is a card, the seeds on top
## and your crops below: click one or press 1-7 to buy or sell one, and hold
## Shift to buy as many as you can pay for, or sell all of it. Esc or Leave
## closes it. main.gd moves the coins, seeds and crops.
## Reuses the card look (and the coin row) from level_up_ui.gd.

signal bought(seed_id: String, count: int)
signal sold(crop: String, count: int)
signal closed

const Farm := preload("res://scripts/farm.gd")
const SCALE := 0.7  # the cards are drawn at 70% of the level-up size, so two rows fit
const GREY := Color(0.85, 0.85, 0.85)
const RED := Color(1.0, 0.45, 0.4)

var _player
var _seeds := {}  # main.gd's: seed -> how many you have
var _crops := {}  # main.gd's: crop -> how many you have
var _wallet: HBoxContainer
var _note: Label
var _crop_row: HBoxContainer
var _leave: Button


func _ready() -> void:
	super()
	(get_child(0) as ColorRect).color.a = 0.85  # darker: the two rows of cards reach down over the bar at the bottom
	var box := _row.get_parent()
	box.add_theme_constant_override("separation", 6)
	_row.add_theme_constant_override("separation", 16)
	_wallet = HBoxContainer.new()
	_wallet.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_wallet)
	box.move_child(_wallet, 1)  # right under the title
	_note = _label("", 15, GREY)
	_note.custom_minimum_size.x = 640  # wraps instead of stretching the screen
	box.add_child(_note)
	box.move_child(_note, 2)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_crop_row = HBoxContainer.new()
	_crop_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_crop_row.add_theme_constant_override("separation", 16)
	box.add_child(_crop_row)
	_leave = _menu_button("Leave  [Esc]", _close)
	_leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_leave)


## `seeds` and `crops` are main.gd's own: it changes them as you buy and
## sell, and the cards show the new counts. Your coins are `player`'s.
func open(player, seeds: Dictionary, crops: Dictionary) -> void:
	_player = player
	_seeds = seeds
	_crops = crops
	_title.text = "Farmer"
	_note.text = "Seeds for coins, and coins for your crops. Hold Shift to buy or sell as many as you can."
	_rebuild(0)
	show()


## The cards with your coins and counts as they are now: 1-4 the seeds he
## sells, 5-7 your crops. The keyboard focus goes on card `focus` (or the
## next one you can use, or Leave).
func _rebuild(focus: int) -> void:
	for child in _wallet.get_children() + _row.get_children() + _crop_row.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	_fill_coin_row(_wallet, "You have %d" % _player.coins, 20, GOLD)
	_cards = []
	for id in Farm.SEEDS:
		var s: Dictionary = Farm.SEEDS[id]
		var card := {id = id, name = s.name, type = "seeds", rarity = "common", subtitle = "SEEDS" if s.crop != "" else "A TREE"}
		var text := "%s\n\nYou have %d." % [Farm.grows_into(id), _seeds.get(id, 0)]
		var price := HBoxContainer.new()
		_fill_coin_row(price, str(s.price), 18, GOLD if _player.coins >= s.price else RED)
		_add_card(_row, card, text, price, _player.coins >= s.price)
	for id in Farm.CROPS:
		var c: Dictionary = Farm.CROPS[id]
		var card := {id = id, name = c.name, type = "crop", rarity = "rare", subtitle = "HE BUYS IT"}
		var text := "He pays %s for each.\n\nYou have %d." % ["1 coin" if c.price == 1 else "%d coins" % c.price, _crops.get(id, 0)]
		var price := HBoxContainer.new()
		_fill_coin_row(price, "+%d" % c.price, 18, GOLD)
		_add_card(_crop_row, card, text, price, _crops.get(id, 0) > 0)
	_focus.call_deferred(focus)


## A card in `row` with its price under it, dimmed when you can't use it.
func _add_card(row: HBoxContainer, card: Dictionary, text: String, price: HBoxContainer, usable: bool) -> void:
	_cards.append(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	var b := _make_card(_cards.size() - 1, card, null, SCALE, true, text)
	column.add_child(b)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.custom_minimum_size.y = 26
	column.add_child(price)
	if not usable:
		b.modulate.a = 0.4
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	row.add_child(column)


## The card button for card `i`, on either row.
func _button(i: int) -> Button:
	var seeds := _row.get_child_count()
	var column := _row.get_child(i) if i < seeds else _crop_row.get_child(i - seeds)
	return column.get_child(0) as Button


func _focus(i: int) -> void:
	if not visible:
		return
	for n in _cards.size():
		var b := _button((i + n) % _cards.size())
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


## A click or a number key: buy or sell one, or with Shift held as many as
## you can.
func _pick(i: int) -> void:
	trade(i, Input.is_key_pressed(KEY_SHIFT))


## Buys one of seed card `i` (or with `all`, as many as your coins pay for),
## or sells one of crop card `i` (or with `all`, all of it). Nothing happens
## if you can't pay for one, or have none to sell.
func trade(i: int, all := false) -> void:
	if not visible or i >= _cards.size():
		return
	var id: String = _cards[i].id
	if _cards[i].type == "seeds":
		var n: int = _player.coins / Farm.SEEDS[id].price
		if n == 0:
			_flash_wallet()
			return
		bought.emit(id, n if all else 1)
	else:
		var n: int = _crops.get(id, 0)
		if n == 0:
			return
		sold.emit(id, n if all else 1)
	_rebuild(i)


func _flash_wallet() -> void:
	_wallet.modulate = RED
	_wallet.create_tween().tween_property(_wallet, "modulate", Color.WHITE, 0.4)


func _close() -> void:
	if not visible:
		return
	hide()
	closed.emit()
