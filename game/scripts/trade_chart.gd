# SPDX-License-Identifier: GPL-2.0-or-later
extends Control

var months: Array = []
var product := -1
var bucket_size := 1
const IMPORT_COLOR := Color("#f3b77c")
const EXPORT_COLOR := Color("#bcdf94")


func _draw() -> void:
	var plot := Rect2(57, 20, maxf(1, size.x - 78.0), maxf(1, size.y - 48.0))
	draw_style_box(preload("res://scripts/city_theme.gd").box(Color("#14241d"), Color("#435548"), 1, 7), Rect2(Vector2.ZERO, size))
	if months.is_empty():
		_caption(Vector2(18, size.y * 0.5), "No completed trade months in this save", Color("#b9c8ad"))
		return
	var imports := PackedFloat32Array()
	var exports := PackedFloat32Array()
	var first := int(months.front().month)
	var last := int(months.back().month)
	var bucket_count := 1 + floori(float(last - first) / bucket_size)
	imports.resize(bucket_count)
	exports.resize(bucket_count)
	var maximum := 1.0
	for month: Dictionary in months:
		var id := floori(float(int(month.month) - first) / bucket_size)
		imports[id] += float(month.imports if product < 0 else month.imported[product])
		exports[id] += float(month.exports_cents) / 100.0 if product < 0 else float(month.exported[product])
		maximum = maxf(maximum, maxf(imports[id], exports[id]))
	for i in range(4):
		var y := plot.position.y + plot.size.y * i / 3.0
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color("#40564a"), 1.0)
		_caption(Vector2(8, y + 4), _amount(maximum * (1.0 - i / 3.0)), Color("#b9c8ad"))
	_series(plot, imports, maximum, IMPORT_COLOR)
	_series(plot, exports, maximum, EXPORT_COLOR)
	_caption(Vector2(plot.position.x, size.y - 8), "Month %s" % months.front().month, Color("#b9c8ad"))
	if months.size() > 1:
		_caption(Vector2(plot.end.x - 87.0, size.y - 8), "Month %s" % months.back().month, Color("#b9c8ad"))


func _series(plot: Rect2, values: PackedFloat32Array, maximum: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in values.size():
		var x := 0.5 if values.size() == 1 else float(i) / (values.size() - 1)
		points.append(plot.position + Vector2(x * plot.size.x, (1.0 - values[i] / maximum) * plot.size.y))
	if points.size() > 1:
		draw_polyline(points, color, 2.0, true)
	else:
		draw_circle(points[0], 4.0, color)


func _amount(value: float) -> String:
	if value >= 1000000:
		return "%.1fM" % (value / 1000000.0)
	if value >= 1000:
		return "%.1fk" % (value / 1000.0)
	return str(roundi(value))


func _caption(pos: Vector2, text: String, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
