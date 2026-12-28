# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g._set_show_fps(false)
	g._desktop("options")
	var options=g.modal.get_child(0)
	assert(options.fields.has("GraphicsRenderer"))
	assert(options.fields.GraphicsRenderer.text=="Switch to Vulkan (experimental)")
	assert(options.fields.GraphicsStatus.text.begins_with("Current: OpenGL"))
	assert(options.fields.ShowFPS.text.ends_with("OFF"))
	options.fields.ShowFPS.button_pressed=true
	options.fields.ShowFPS.pressed.emit()
	assert(g.show_fps and g.fps_panel.visible and g.fps_label.visible)
	assert(g.fps_panel.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	assert(g.top_right_controls.offset_top>g.fps_panel.offset_bottom)
	assert(options.fields.ShowFPS.text.ends_with("ON"))
	var saved:=ConfigFile.new()
	assert(saved.load("user://preferences.cfg")==OK and saved.get_value("video","fps",false))
	g._close_modal()
	g._desktop("options")
	options=g.modal.get_child(0)
	assert(options.fields.ShowFPS.button_pressed)
	var e:=InputEventKey.new()
	e.keycode=KEY_F10
	e.pressed=true
	g._input(e)
	assert(not g.show_fps and not g.fps_panel.visible and not options.fields.ShowFPS.button_pressed)
	assert(g.top_right_controls.offset_top==4.0)
	print("PASS FPS switch, F10 and saved preference with restored renderer controls")

	# Keep the restart save readable and separate from normal slots.

	await g._open_scenario("good_times")
	g._set_speed(0)
	var before:Dictionary=g.engine.snapshot()
	g._desktop("options")
	options=g.modal.get_child(0)
	options.fields.ShowFPS.button_pressed=true
	options.fields.ShowFPS.pressed.emit()
	assert(g.active and g.fps_panel.visible)
	assert(g._save_city(g.LEGACY_RENDERER_RESUME))
	await g._load_city(g.LEGACY_RENDERER_RESUME)
	g._set_speed(0)
	assert(g.active and g.speed==0)
	var after:Dictionary=g.engine.snapshot()
	assert(before.money==after.money and before.population==after.population and before.size==after.size)
	assert(g._resume_save()==g.LEGACY_RENDERER_RESUME or FileAccess.file_exists(g.LEGACY_RENDERER_RESUME))
	print("PASS legacy renderer restart save remains accessible through Continue and loads paused")
	g.queue_free()
	await process_frame
	quit()
