# SPDX-License-Identifier: GPL-2.0-or-later
# Help XML rendering adapted from IronWolve's LinCity-NG Godot Port v1.
extends VBoxContainer

const UI = preload("res://scripts/city_theme.gd")
const HELP_DIR := "res://assets/help/"
var article := RichTextLabel.new()
var _back: Button
var _current := ""
var _history: Array[String] = []


func _ready() -> void:
	var actions := UI.row(self)
	_back = UI.button("Back", _previous)
	actions.add_child(_back)
	actions.add_child(UI.button("Index", show_topic.bind("index")))
	actions.add_child(UI.button("Building guide", show_topic.bind("button-index")))
	article.bbcode_enabled = true
	article.custom_minimum_size = Vector2(560, 410)
	article.add_theme_color_override("default_color", UI.TEXT)
	article.meta_clicked.connect(func(topic): show_topic(str(topic)))
	add_child(article)


func show_topic(topic: String) -> void:
	if topic == _current:
		return
	if FileAccess.file_exists(HELP_DIR + topic + ".xml"):
		if not _current.is_empty():
			_history.append(_current)
		_display(topic)


func _previous() -> void:
	if not _history.is_empty():
		_display(_history.pop_back())


func _display(topic: String) -> void:
	_current = topic
	_back.disabled = _history.is_empty()
	article.text = _render(topic)
	article.scroll_to_line(0)


func _render(topic: String) -> String:
	var parser := XMLParser.new()
	if parser.open(HELP_DIR + topic + ".xml") != OK:
		return "Could not read this help article."
	var result := ""
	var element := ""
	var style := ""
	var text := ""
	var link := false
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				match parser.get_node_name():
					"p", "li", "title":
						element = parser.get_node_name()
						style = "htitle" if element=="title" else parser.get_named_attribute_value_safe("style")
						text = ""
					"img":
						var src:=parser.get_named_attribute_value_safe("src")
						if src.begins_with("images/tiles/") and ResourceLoader.exists("res://assets/"+src):
							result+="[img=128]res://assets/"+src+"[/img]\n"
					"a":
						var target := parser.get_named_attribute_value_safe("href")
						link = not element.is_empty() and FileAccess.file_exists(HELP_DIR + target + ".xml")
						if link:
							text += "[url=%s][color=#b7e0a7]" % target
					"b":
						if not element.is_empty():
							text += "[b]"
			XMLParser.NODE_TEXT:
				if not element.is_empty():
					text += parser.get_node_data().xml_unescape().replace("[", "[lb]")
			XMLParser.NODE_ELEMENT_END:
				match parser.get_node_name():
					"a":
						if link:
							text += "[/color][/url]"
						link = false
					"b":
						if not element.is_empty():
							text += "[/b]"
					"p", "li", "title":
						result += _format(element, style, text.strip_edges())
						element = ""
	return result


func _format(element: String, style: String, text: String) -> String:
	if element == "li":
		return "  •  " + text + "\n"
	match style:
		"htitle": return "[font_size=24][b]%s[/b][/font_size]\n\n" % text
		"hsubtitle": return "\n[b]%s[/b]\n" % text
	return text + "\n\n"
