extends RefCounted
## The parchment scroll that the title screen's menus sit on: art/menu_panel.png
## drawn small as a 9-patch, then scaled up so its pixels stay crisp. Only the
## plain paper in the middle of the art stretches, so the rolls and corners
## keep their drawn size on any size of scroll. A plain parchment-coloured box
## if the art is missing.

const ART := "res://art/menu_panel.png"
const SCALE := 5
const INK := Color(0.27, 0.16, 0.12)  # text on the scroll
const INK_HOVER := Color(0.62, 0.22, 0.12)  # hovered or selected text


## A scroll covering `rect` on screen. Keep its size a multiple of SCALE.
static func make(rect: Rect2) -> Control:
	if not ResourceLoader.exists(ART):
		var plain := ColorRect.new()
		plain.color = Color(0.93, 0.85, 0.68)
		plain.position = rect.position
		plain.size = rect.size
		return plain
	var bg := NinePatchRect.new()
	bg.texture = load(ART)
	bg.patch_margin_left = 8
	bg.patch_margin_right = 7
	bg.patch_margin_top = 12
	bg.patch_margin_bottom = 12
	bg.position = rect.position
	bg.size = rect.size / SCALE
	bg.scale = Vector2(SCALE, SCALE)
	return bg


## The part of a scroll at `rect` that you can write on, inside its rolled
## top and bottom edges.
static func inside(rect: Rect2) -> Rect2:
	return Rect2(rect.position + Vector2(30, 45), rect.size - Vector2(65, 90))


## Gold text with a dark outline across the screen, `y` pixels from the top.
## For the game's name and other titles above a scroll.
static func heading(text: String, font_size: int, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(960, 80)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", 12)
	return l


## A text button in the scroll's ink, red-brown when hovered or selected.
static func button(text: String, font_size: int, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", INK)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, INK_HOVER)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.35))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(on_press)
	return b


## Text in the scroll's ink.
static func label(text: String, font_size: int, col := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l
