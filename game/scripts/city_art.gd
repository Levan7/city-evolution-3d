# SPDX-License-Identifier: GPL-2.0-or-later
extends RefCounted

const SIMULTANEOUS_LOADS := 6

var resources := PackedStringArray()
var frames: Array = []
var lighting := {}
var _textures := {}
var _pending: Array[String] = []
var _queued: Array[String] = []
var _threaded := DisplayServer.get_name() != "headless"


func initialize(engine: Object) -> bool:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	if not manifest is Dictionary:
		return false
	var counts := PackedInt32Array()
	for key: String in manifest:
		resources.append(key)
		frames.append(manifest[key])
		counts.append(manifest[key].size())
	for extra in ["Actor/coastal-bird","Actor/cable-car"]:
		resources.append(extra)
		frames.append([])
		counts.append(0)
	var lighting_data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lighting.json"))
	if lighting_data is Dictionary:
		lighting = lighting_data
	return engine.register_art(resources, counts)


func queue_all_sprites() -> void:
	if not _threaded:
		return
	for group: Array in frames:
		for frame: Array in group:
			var path: String = frame[0]
			if not _textures.has(path) and path not in _queued and path not in _pending:
				_queued.append(path)


func prioritize(paths: Array[String]) -> void:
	for i in range(paths.size() - 1, -1, -1):
		var path := paths[i]
		if not _textures.has(path) and path not in _pending:
			_queued.erase(path)
			_queued.push_front(path)


func is_ready(paths: Array[String]) -> bool:
	for path in paths:
		if not _textures.has(path):
			return false
	return true


func pump() -> void:
	for path: String in _pending.duplicate():
		var full_path := "res://assets/" + path
		var status := ResourceLoader.load_threaded_get_status(full_path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_pending.erase(path)
		_textures[path] = ResourceLoader.load_threaded_get(full_path) if status == ResourceLoader.THREAD_LOAD_LOADED else null
	while not _queued.is_empty() and _pending.size() < SIMULTANEOUS_LOADS:
		var path: String = _queued.pop_front()
		if _textures.has(path):
			continue
		var full_path := "res://assets/" + path
		if not _threaded:
			_textures[path] = load(full_path) if ResourceLoader.exists(full_path) else null
			break
		if ResourceLoader.exists(full_path) and ResourceLoader.load_threaded_request(full_path, "Texture2D") == OK:
			_pending.append(path)
		else:
			_textures[path] = null


func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var full_path := "res://assets/" + path
		if path in _pending:
			_pending.erase(path)
			_textures[path] = ResourceLoader.load_threaded_get(full_path)
		else:
			_queued.erase(path)
			_textures[path] = load(full_path) if ResourceLoader.exists(full_path) else null
	return _textures[path]


func icon(resource: int) -> Texture2D:
	if resource < 0 or resource >= frames.size() or frames[resource].is_empty():
		return null
	return texture(frames[resource][0][0])


func finish_pending() -> void:
	for path in _pending:
		ResourceLoader.load_threaded_get("res://assets/" + path)
	_pending.clear()
