extends Control
## Options, opened from the title screen. See and change the keys (see
## keybinds.gd): click a key, then press the new one. And reset your base to
## how it was on your first run: that asks first, and its Yes button only
## works after RESET_WAIT seconds, to give you time to think it over.

signal closed

const Scroll := preload("res://scripts/scroll.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const Base := preload("res://scripts/base.gd")

const RESET_WAIT := 5.0  # seconds before you can say yes to resetting your base
const FADED := Color(0.27, 0.16, 0.12, 0.7)  # Scroll.INK, see-through for hints
const HINT := "Click a key, then press the new one."

var base_save_path := Base.SAVE_PATH  # the tests use their own file

var _slots := []  # one row per Keybinds.ACTIONS entry, each with a button per slot
var _waiting := Vector2i(-1, -1)  # (action, slot) waiting for its new key, or -1s
var _hint: Label
var _status: Label
var _defaults_button: Button
var _reset_button: Button
var _confirm: Control  # "Reset your base?" on top of everything
var _yes: Button
var _cancel: Button
var _wait_left := 0.0  # seconds until the Yes button works


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Scroll.heading("Options", 44, 18))
	var panel := Rect2(160, 90, 640, 610)
	add_child(Scroll.make(panel))
	var box := _column(Scroll.inside(panel), 6)
	add_child(box)

	box.add_child(Scroll.label("Keys", 26))
	_hint = _wrapped(HINT, 15, FADED)
	box.add_child(_hint)
	var grid := GridContainer.new()
	grid.columns = 1 + Keybinds.SLOTS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)  # 9 rows of keys still leave room for Back
	box.add_child(grid)
	for i in Keybinds.ACTIONS.size():
		var action_label := Scroll.label(Keybinds.ACTIONS[i].name, 20)
		action_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		action_label.custom_minimum_size.x = 170
		grid.add_child(action_label)
		var row := []
		for s in Keybinds.SLOTS:
			var b := _key_button(_listen.bind(i, s))
			grid.add_child(b)
			row.append(b)
		_slots.append(row)
	box.add_child(_wrapped("Esc, R (after dying and in the shop) and the number keys that pick a card can't be changed.", 13, FADED))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	box.add_child(row)
	_defaults_button = Scroll.button("Default keys", 22, _on_defaults)
	row.add_child(_defaults_button)
	_reset_button = Scroll.button("Reset base progress", 22, _open_confirm)
	row.add_child(_reset_button)
	_status = _wrapped("", 15, Scroll.INK_HOVER)
	box.add_child(_status)
	var back := Scroll.button("Back", 26, _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)

	_build_confirm()
	hide()


## The "Reset your base?" box, with a dark screen behind it so nothing else
## can be clicked.
func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(dim)
	var panel := Rect2(205, 205, 550, 320)
	_confirm.add_child(Scroll.make(panel))
	var box := _column(Scroll.inside(panel), 12)
	_confirm.add_child(box)
	box.add_child(Scroll.label("Reset your base?", 28))
	box.add_child(_wrapped("Everything you built and planted, the trees, rocks and ore you cleared, your wood, stone, steel and obsidian, your seeds, crops and food, and the land you bought will be gone for good, and your base goes back to how it was on your first run.", 17, Scroll.INK))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	box.add_child(row)
	_yes = Scroll.button("", 22, _reset_base)
	_yes.custom_minimum_size.x = 230  # so the row doesn't jump when the text changes
	row.add_child(_yes)
	_cancel = Scroll.button("Cancel", 22, _close_confirm)
	row.add_child(_cancel)
	# Keep the keyboard on these two buttons while the box is open.
	for pair in [[_yes, _cancel], [_cancel, _yes]]:
		var other: NodePath = pair[0].get_path_to(pair[1])
		for side in ["focus_neighbor_left", "focus_neighbor_right", "focus_next", "focus_previous"]:
			pair[0].set(side, other)
		for side in ["focus_neighbor_top", "focus_neighbor_bottom"]:
			pair[0].set(side, NodePath("."))
	_confirm.hide()


func _column(rect: Rect2, gap: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = rect.position
	box.size = rect.size
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", gap)
	return box


## Text that wraps to the width of its column, one line high even when empty.
func _wrapped(text: String, font_size: int, col: Color) -> Label:
	var l := Scroll.label(text, font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.y = font_size + 8
	return l


## A key in the list, drawn like a key cap. Clicking it waits for a new key.
func _key_button(on_press: Callable) -> Button:
	var b := Scroll.button("", 18, on_press)
	b.flat = false
	b.custom_minimum_size = Vector2(150, 30)
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color(0.85, 0.74, 0.55)
	cap.border_color = Scroll.INK
	cap.set_border_width_all(2)
	cap.set_corner_radius_all(4)
	var lit: StyleBoxFlat = cap.duplicate()
	lit.bg_color = Color(0.95, 0.87, 0.7)
	lit.border_color = Scroll.INK_HOVER
	var ring: StyleBoxFlat = lit.duplicate()  # drawn on top while it has the keyboard
	ring.draw_center = false
	b.add_theme_stylebox_override("normal", cap)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.add_theme_stylebox_override("focus", ring)
	return b


## Shows Options with your keys as they are now.
func open() -> void:
	_waiting = Vector2i(-1, -1)
	_status.text = ""
	_confirm.hide()
	_refresh()
	show()
	(_slots[0][0] as Button).grab_focus()


## Puts the keys on the buttons, and the hint for the key you're changing.
func _refresh() -> void:
	for i in Keybinds.ACTIONS.size():
		var keys := Keybinds.keys(Keybinds.ACTIONS[i].id)
		for s in Keybinds.SLOTS:
			var b: Button = _slots[i][s]
			if _waiting == Vector2i(i, s):
				b.text = "press a key"
			else:
				b.text = Keybinds.key_name(keys[s]) if s < keys.size() else "-"
	if _waiting.x >= 0:
		_hint.text = "Press the new key for %s. Esc cancels, Backspace clears it." % Keybinds.ACTIONS[_waiting.x].name
	else:
		_hint.text = HINT
	_defaults_button.disabled = Keybinds.is_default()


## A key button was clicked: wait for the key to put there.
func _listen(i: int, s: int) -> void:
	_waiting = Vector2i(i, s)
	_status.text = ""
	_refresh()


## While a key button waits, the next key press goes here, before the buttons
## (or the arrow keys moving between them) can use it.
func _input(event: InputEvent) -> void:
	if not visible or _waiting.x < 0:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_waiting = Vector2i(-1, -1)  # a click anywhere stops waiting, then does what it does
		_refresh()
		return
	if not (event is InputEventKey and event.pressed):
		return
	get_viewport().set_input_as_handled()
	if event.echo or event.keycode == 0:
		return
	var action: Dictionary = Keybinds.ACTIONS[_waiting.x]
	var slot := _waiting.y
	_waiting = Vector2i(-1, -1)
	if event.keycode == KEY_BACKSPACE:
		Keybinds.unbind(action.id, slot)
		if Keybinds.keys(action.id).is_empty():
			_status.text = "%s has no key now." % action.name
	elif event.keycode != KEY_ESCAPE:
		var from := Keybinds.bind(action.id, slot, event.keycode)
		if from != "":
			_status.text = "Moved %s here from %s" % [Keybinds.key_name(event.keycode), Keybinds.action_name(from)]
			_status.text += ", which has no key now." if Keybinds.keys(from).is_empty() else "."
	_refresh()


func _on_defaults() -> void:
	Keybinds.reset()
	_status.text = "All keys are back to the defaults."
	_refresh()
	(_slots[0][0] as Button).grab_focus()


func _open_confirm() -> void:
	_status.text = ""
	_wait_left = RESET_WAIT
	_update_yes()
	_confirm.show()
	_cancel.grab_focus()


func _close_confirm() -> void:
	_confirm.hide()
	_reset_button.grab_focus()


## Counts down to when the Yes button works.
func _process(delta: float) -> void:
	if visible and _confirm.visible and _wait_left > 0:
		_wait_left = maxf(0.0, _wait_left - delta)
		_update_yes()


func _update_yes() -> void:
	_yes.disabled = _wait_left > 0
	_yes.text = "Yes, reset (%d)" % ceili(_wait_left) if _wait_left > 0 else "Yes, reset my base"


## The Yes button: the base goes back to Base.LAYOUT, with no wood and no land around it.
func _reset_base() -> void:
	if not _confirm.visible or _wait_left > 0:
		return
	_close_confirm()
	_status.text = "Your base is back to the start." if Base.reset_save(base_save_path) else "Couldn't reset your base."


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _confirm.visible:
			_close_confirm()
		else:
			_close()


func _close() -> void:
	_waiting = Vector2i(-1, -1)
	_confirm.hide()
	hide()
	closed.emit()
