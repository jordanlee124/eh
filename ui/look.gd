## Colours, sizes and shapes shared by everything written over the picture.
class_name Look
extends RefCounted

const INK: Color = Color("f1ecdf")
const SOFT: Color = Color("a9aac4")
const GOLD: Color = Color("ffe08a")
const LINK: String = "a9d0ff"
const DARK: Color = Color("0b0d18")
const PAPER: Color = Color("151829f2")


static func box(c: Color, radius: int, pad: int) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	return b


static func label(size: int, c: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Labels that sit straight on the sky need an edge to stay readable.
static func over_sky(size: int, c: Color) -> Label:
	var l: Label = label(size, c)
	l.add_theme_color_override("font_outline_color", DARK)
	l.add_theme_constant_override("outline_size", 6)
	return l


## Tall enough for a thumb.
static func button(words: String, c: Color) -> Button:
	var b: Button = Button.new()
	b.text = words
	b.custom_minimum_size = Vector2(64, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 16)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, c)
	b.add_theme_color_override("font_disabled_color", Color(c, 0.45))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var strength: float = {"pressed": 0.26, "hover": 0.18, "disabled": 0.05}.get(state, 0.12)
		var shape: StyleBoxFlat = box(Color(c, strength), 22, 8)
		shape.content_margin_left = 14
		shape.content_margin_right = 14
		b.add_theme_stylebox_override(state, shape)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b
