# SPDX-License-Identifier: GPL-2.0-or-later
extends RefCounted

const TEXT := Color("#edf1df")
const MUTED := Color("#b9c8ad")
const ACCENT := Color("#ecf1e7")
const BACK := Color("#172932")
const BORDER := Color("#607876")


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	t.default_font = load("res://assets/sans.ttf")
	t.set_color("font_color", "Label", TEXT)
	for kind in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		t.set_color("font_color", kind, TEXT)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, Color("#192820"))
		t.set_stylebox("normal", kind, box(Color("#24343c"), BORDER, 1, 0, 8, 5))
		t.set_stylebox("hover", kind, box(Color("#395863"), Color("#779581"), 1, 0, 8, 5))
		t.set_stylebox("pressed", kind, box(ACCENT, ACCENT, 1, 0, 8, 5))
		t.set_stylebox("disabled", kind, box(Color("#27352e"), Color("#3a4c42"), 1, 0, 8, 5))
		t.set_stylebox("focus", kind, box(Color.TRANSPARENT, Color("#e3e8bd"), 2, 6))
	t.set_stylebox("panel", "PanelContainer", box(Color("#24343cf5"), BORDER, 1, 0, 12, 10))
	t.set_stylebox("panel", "PopupMenu", box(BACK, BORDER, 1, 0, 8, 6))
	t.set_stylebox("hover", "PopupMenu", box(Color("#395863"), Color.TRANSPARENT, 0, 4, 4, 4))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_constant("v_separation", "PopupMenu", 8)
	return t


static func box(fill: Color, border: Color, width: int, radius: int, x := 0, y := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y
	return s


static func label(text: String, size := 16, color := TEXT) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func button(text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.focus_mode = Control.FOCUS_NONE
	result.pressed.connect(action)
	return result


static func row(parent: Control, space := 6) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", space)
	parent.add_child(result)
	return result


static func column(parent: Control, space := 8) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", space)
	parent.add_child(result)
	return result
