extends PanelContainer
## The build bar over the bottom of the map in your base (see main.gd). Pick
## what a click on the map builds (Builds.KINDS), and what walls, gates,
## spikes and barricades are made of (Builds.TIERS). The material buttons
## show how much of each you have. With Plant picked, the seeds you can plant
## (Farm.SEEDS) take the material buttons' place, with how many you have.
## It's mouse only: the number keys stay for your skills.

signal picked(kind: String, tier: String)
signal hovered  # the mouse came onto the bar, so it's off the map

const Builds := preload("res://scripts/builds.gd")
const Farm := preload("res://scripts/farm.gd")
const HEIGHT := 44
const ICON := 16  # the material and seed pictures on the buttons: half size, like coins on the floor
const SHORT_NAMES := {crafting_table = "Table", spawn = "Spawn"}  # names too long for their button
const GOLD := Color(1.0, 0.84, 0.3)

var kind := "wall"
var tier := "wood"
var seed_kind := "wheat"  # what Plant plants
var _kind_buttons := {}
var _tier_buttons := {}
var _seed_buttons := {}


func _init() -> void:
	# Clicks between the buttons fall through to main.gd, which skips them
	# there, so they never build on the map under the bar.
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func(): hovered.emit())
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.07, 0.06, 0.85)
	bg.border_color = Color(0.45, 0.36, 0.25)
	bg.border_width_top = 2
	bg.set_content_margin_all(5)
	bg.content_margin_left = 8
	bg.content_margin_right = 8
	add_theme_stylebox_override("panel", bg)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)  # snug, so the buttons still fit with 3-digit counts
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(row)
	var kinds := ButtonGroup.new()
	for k in Builds.KINDS:
		var b := _button(SHORT_NAMES.get(k, Builds.KINDS[k].name), kinds)
		b.pressed.connect(pick_kind.bind(k))
		row.add_child(b)
		_kind_buttons[k] = b
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(gap)
	var tiers := ButtonGroup.new()
	for t in Builds.TIERS:
		var b := _button(t.capitalize(), tiers)
		b.tooltip_text = Builds.SOURCES[t]
		var path := "res://art/%s.png" % t
		if ResourceLoader.exists(path):
			b.icon = load(path)
			b.add_theme_constant_override("icon_max_width", ICON)
		b.pressed.connect(pick_tier.bind(t))
		row.add_child(b)
		_tier_buttons[t] = b
	var seeds := ButtonGroup.new()
	for s in Farm.SEEDS:
		var b := _button(_seed_name(s), seeds)
		b.tooltip_text = "%s: %s The farmer sells them." % [Farm.SEEDS[s].name, Farm.grows_into(s)]
		var path := "res://art/seeds_%s.png" % s
		if ResourceLoader.exists(path):
			b.icon = load(path)
			b.add_theme_constant_override("icon_max_width", ICON)
		b.pressed.connect(pick_seed.bind(s))
		row.add_child(b)
		_seed_buttons[s] = b
	_show_pick()


## "Wheat", "Sapling": a seed's name on its button.
static func _seed_name(s: String) -> String:
	return Farm.SEEDS[s].name.get_slice(" ", 0)


## A toggle button in `group`. It never takes the keyboard focus, so the
## arrow keys and Space keep moving you after a click on the bar.
func _button(text: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_hover_pressed_color", GOLD)
	var on := StyleBoxFlat.new()
	on.bg_color = Color(0.22, 0.17, 0.1)
	on.border_color = GOLD
	on.set_border_width_all(2)
	# The same margins as the button's normal look: a button keeps the size it
	# had when it was made, so a wider margin would cut its text when it's picked.
	var normal := b.get_theme_stylebox("normal")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		on.set_content_margin(side, normal.get_margin(side))
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.mouse_entered.connect(func(): hovered.emit())
	return b


## Picks what a click builds. Walls, gates, spikes and barricades are made
## of the picked material; the rest always cost wood.
func pick_kind(k: String) -> void:
	kind = k
	_show_pick()
	picked.emit(kind, tier)


## Picks the material for walls, gates, spikes and barricades.
func pick_tier(t: String) -> void:
	if not Builds.KINDS[kind].tiered:
		_show_pick()
		return
	tier = t
	_show_pick()
	picked.emit(kind, tier)


## Picks the seed Plant plants.
func pick_seed(s: String) -> void:
	seed_kind = s
	_show_pick()
	picked.emit(kind, tier)


## The picked buttons pressed, the material buttons only usable for things
## made of them (the rest always cost wood), the seeds in their place while
## Plant is picked, and each button's tooltip.
func _show_pick() -> void:
	var tiered: bool = Builds.KINDS[kind].tiered
	var planting := kind == "plant"
	for k in _kind_buttons:
		_kind_buttons[k].set_pressed_no_signal(k == kind)
		_kind_buttons[k].tooltip_text = Builds.describe(k, tier)
	for t in _tier_buttons:
		_tier_buttons[t].set_pressed_no_signal(tiered and t == tier)
		_tier_buttons[t].disabled = not tiered
		_tier_buttons[t].visible = not planting
	for s in _seed_buttons:
		_seed_buttons[s].set_pressed_no_signal(s == seed_kind)
		_seed_buttons[s].visible = planting


## Shows how much of each material, and each seed, you have on its button.
func show_stock(wood: int, materials: Dictionary, seeds := {}) -> void:
	for t in _tier_buttons:
		_tier_buttons[t].text = "%s %d" % [t.capitalize(), wood if t == "wood" else materials.get(t, 0)]
	for s in _seed_buttons:
		_seed_buttons[s].text = "%s %d" % [_seed_name(s), seeds.get(s, 0)]
