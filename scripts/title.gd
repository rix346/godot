extends Control
## Title screen: game name plus Play / Options / Credits / Exit on the scroll
## from art/menu_panel.png (see scroll.gd). Built in code like the rest of the
## UI. Options is options_ui.gd. Edit CREDITS to change the credits. Play
## reads Continue while there's a saved run to carry on (see run_save.gd).

const Scroll := preload("res://scripts/scroll.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const OptionsUI := preload("res://scripts/options_ui.gd")
const RunSave := preload("res://scripts/run_save.gd")

const GAME_SCENE := "res://scenes/main.tscn"
const TITLE := "Dungeons: To The Bottom"
const CREDITS := "Programmer & Game\nRihards Strazds\n\nArt & Game\nSvjatoslavs Boronins"

var _menu: Control  # the game's name and the scroll, hidden while Options is open
var _buttons: VBoxContainer
var _play_button: Button
var _credits: VBoxContainer
var _options_button: Button
var _credits_button: Button
var _options: OptionsUI


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Keybinds.setup()  # so Options shows your saved keys
	_build_background()

	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	_menu.add_child(Scroll.heading(TITLE, 56, 110))

	var panel := Rect2(300, 250, 360, 360)
	_menu.add_child(Scroll.make(panel))
	_buttons = _column(Scroll.inside(panel))
	_play_button = _button("Play", _on_play)
	_buttons.add_child(_play_button)
	_name_play()
	_options_button = _button("Options", _on_options)
	_buttons.add_child(_options_button)
	_credits_button = _button("Credits", _on_credits)
	_buttons.add_child(_credits_button)
	_buttons.add_child(_button("Exit", _on_exit))

	_credits = _column(Scroll.inside(panel))
	var text := Scroll.label(CREDITS, 17)
	_credits.add_child(text)
	_credits.add_child(_button("Back", _on_back))
	_credits.hide()

	_options = OptionsUI.new()
	_options.closed.connect(_on_options_closed)
	add_child(_options)

	_buttons.get_child(0).grab_focus.call_deferred()


func _build_background() -> void:
	var dark := ColorRect.new()
	dark.color = Color(0.05, 0.04, 0.06)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	if ResourceLoader.exists("res://art/wall.png"):
		var tiles := TextureRect.new()
		tiles.texture = load("res://art/wall.png")
		tiles.stretch_mode = TextureRect.STRETCH_TILE
		tiles.size = Vector2(960, 720)
		tiles.modulate = Color(0.35, 0.35, 0.4)
		add_child(tiles)


func _column(rect: Rect2) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = rect.position
	box.size = rect.size
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	_menu.add_child(box)
	return box


func _button(text: String, on_press: Callable) -> Button:
	return Scroll.button(text, 30, on_press)


## Play, or Continue when there's a saved run.
func _name_play() -> void:
	_play_button.text = "Continue" if RunSave.exists() else "Play"


func _on_play() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_options() -> void:
	_menu.hide()
	_options.open()


func _on_options_closed() -> void:
	_name_play()  # a save code you loaded can have a run in it, or none
	_menu.show()
	_options_button.grab_focus()


func _on_credits() -> void:
	_buttons.hide()
	_credits.show()
	_credits.get_child(1).grab_focus()


func _on_back() -> void:
	_credits.hide()
	_buttons.show()
	_credits_button.grab_focus()


func _on_exit() -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _credits.visible:
		_on_back()
