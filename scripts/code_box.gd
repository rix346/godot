extends Control
## The box a save code (see save_code.gd) sits in on the Options screen:
## your code, picked out and ready to copy, or an empty box to paste one into.
## In the browser it's a real text box from the web page, laid over the game.
## There the game itself can't always use the clipboard (on itch.io it runs
## inside another page, which can block it), but copying from and pasting
## into a text box on the page always works. Everywhere else it's a TextEdit.

const Scroll := preload("res://scripts/scroll.gd")

const FONT_SIZE := 14
const PAPER := Color(0.95, 0.89, 0.75)
## The web page's side: one text box, made the first time it's needed.
## place() takes the box's spot in the game's pixels and turns it into the
## page's, the way Godot places its own hidden text input. Esc in the box
## goes on to the game, so it still steps back.
const JS := """
window.dttbSaveCode = window.dttbSaveCode || {
	box: function () {
		var el = document.getElementById('dttb-save-code');
		if (!el) {
			el = document.createElement('textarea');
			el.id = 'dttb-save-code';
			el.spellcheck = false;
			el.setAttribute('autocomplete', 'off');
			el.setAttribute('autocorrect', 'off');
			el.setAttribute('autocapitalize', 'off');
			var s = el.style;
			s.position = 'fixed';
			s.zIndex = '10';
			s.margin = '0';
			s.padding = '6px';
			s.boxSizing = 'border-box';
			s.resize = 'none';
			s.outline = 'none';
			s.border = '2px solid #45291f';
			s.borderRadius = '4px';
			s.background = '#f2e3bf';
			s.color = '#45291f';
			s.fontFamily = 'monospace';
			s.wordBreak = 'break-all';
			s.display = 'none';
			el.addEventListener('keydown', function (e) {
				if (e.key !== 'Escape') {
					return;
				}
				var canvas = document.getElementById('canvas') || document.querySelector('canvas');
				el.blur();
				if (canvas) {
					canvas.focus();
					['keydown', 'keyup'].forEach(function (type) {
						canvas.dispatchEvent(new KeyboardEvent(type, {key: 'Escape', code: 'Escape', keyCode: 27, bubbles: true}));
					});
				}
			});
			document.body.appendChild(el);
		}
		return el;
	},
	open: function (text, editable) {
		var el = this.box();
		el.value = text;
		el.readOnly = !editable;
		el.placeholder = editable ? 'Paste your save code here' : '';
	},
	place: function (x, y, w, h, font, show) {
		var el = this.box();
		var canvas = document.getElementById('canvas') || document.querySelector('canvas');
		if (!show || !canvas || !canvas.width) {
			el.style.display = 'none';
			return;
		}
		var r = canvas.getBoundingClientRect();
		var sx = r.width / canvas.width;
		var sy = r.height / canvas.height;
		el.style.left = (r.left + x * sx) + 'px';
		el.style.top = (r.top + y * sy) + 'px';
		el.style.width = (w * sx) + 'px';
		el.style.height = (h * sy) + 'px';
		el.style.fontSize = Math.max(9, font * sy) + 'px';
		el.style.display = 'block';
	},
	focus: function (pick) {
		var el = this.box();
		el.focus();
		if (pick) {
			el.select();
			el.scrollTop = 0;
		}
	},
	value: function () {
		return this.box().value;
	},
	copy: function () {
		var el = this.box();
		el.focus();
		el.select();
		var ok = false;
		try {
			ok = document.execCommand('copy');
		} catch (e) {
			ok = false;
		}
		if (!ok && navigator.clipboard && navigator.clipboard.writeText) {
			navigator.clipboard.writeText(el.value).catch(function () {});
		}
		return ok ? 'copied' : 'picked out';
	},
	remove: function () {
		var el = document.getElementById('dttb-save-code');
		if (el) {
			el.remove();
		}
	}
};
"""

var _web := OS.has_feature("web")
var _edit: TextEdit  # everywhere but the browser
var _js_ready := false
var _placed := []  # where the web page's text box is now: [its rect in the window, shown]


func _ready() -> void:
	set_process(_web)
	if _web:
		return
	_edit = TextEdit.new()
	_edit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY  # a code has no spaces to wrap at
	_edit.add_theme_font_size_override("font_size", FONT_SIZE)
	for item in ["font_color", "font_readonly_color", "font_selected_color", "caret_color"]:
		_edit.add_theme_color_override(item, Scroll.INK)
	_edit.add_theme_color_override("font_placeholder_color", Color(Scroll.INK, 0.5))
	_edit.add_theme_color_override("selection_color", Color(Scroll.INK_HOVER, 0.3))
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.border_color = Scroll.INK
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(4)
	paper.set_content_margin_all(6)
	for item in ["normal", "focus", "read_only"]:
		_edit.add_theme_stylebox_override(item, paper)
	add_child(_edit)


## Shows `code`, picked out so it's ready to copy, or with `editable` an
## empty box (or `code`) to paste a code into.
func show_code(code: String, editable: bool) -> void:
	if _web:
		_call("open(%s, %s)" % [JSON.stringify(code), editable])
		_focus.call_deferred(not editable)  # once the Options screen has laid it out
		return
	_edit.text = code
	_edit.editable = editable
	_edit.placeholder_text = "Paste your save code here" if editable else ""
	_edit.grab_focus()
	if not editable:
		_edit.select_all()
		_edit.set_deferred("scroll_vertical", 0)  # from the start of the code


## What's in the box.
func code() -> String:
	if _web:
		var text = _call("value()")
		return text if typeof(text) == TYPE_STRING else ""
	return _edit.text


## Copies what's in the box. True if it's on the clipboard now. In the
## browser it might not be, but it's picked out, so Ctrl+C (Cmd+C on a Mac)
## copies it.
func copy() -> bool:
	if _web:
		return _call("copy()") == "copied"  # a string: Godot gets a JavaScript true back as 1
	DisplayServer.clipboard_set(_edit.text)
	_edit.select_all()
	return true


## In the browser: keeps the web page's text box on this one, as the screen
## around it moves or the window changes size.
func _process(_delta: float) -> void:
	_place()


## Puts the web page's text box over this one, the same size, or hides it
## while this one is hidden.
func _place() -> void:
	if not _web or not is_inside_tree():
		return
	var to_window := get_viewport().get_final_transform()
	var rect := to_window * get_global_transform_with_canvas() * Rect2(Vector2.ZERO, size)
	var spot := [rect, is_visible_in_tree()]
	if spot == _placed:
		return
	_placed = spot
	_call("place(%f, %f, %f, %f, %f, %s)" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y,
		FONT_SIZE * to_window.get_scale().y, spot[1]])


func _focus(pick: bool) -> void:
	_place()
	_call("focus(%s)" % pick)


func _exit_tree() -> void:
	if _web:
		_call("remove()")


func _call(what: String):
	if not _js_ready:
		JavaScriptBridge.eval(JS, true)
		_js_ready = true
	return JavaScriptBridge.eval("window.dttbSaveCode." + what, true)
