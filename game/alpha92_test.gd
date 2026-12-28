# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	# Upgrade an existing Vulkan profile. Do not drop unrelated preferences
	# or city saves, and do not open another process to change the engine API.
	var old:=ConfigFile.new()
	old.set_value("video","renderer","forward_plus")
	old.set_value("video","fps",true)
	old.set_value("world","size_index",3)
	old.set_value("audio","music_volume",61)
	assert(old.save("user://preferences.cfg")==OK)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	assert(g.show_fps and g.music_volume==61)
	assert(g.config.get_value("world","size_index")==3)
	assert(not g.config.has_section_key("video","renderer"))
	var saved:=ConfigFile.new()
	assert(saved.load("user://preferences.cfg")==OK)
	assert(not saved.has_section_key("video","renderer"))
	assert(saved.get_value("audio","music_volume")==61 and saved.get_value("world","size_index")==3)
	assert(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="gl_compatibility")
	g._desktop("options")
	var options=g.modal.get_child(0)
	assert(options.fields.has("GraphicsRenderer"))
	assert(g.renderer_preference==g.RenderSettings.OPENGL)
	assert(options.fields.GraphicsStatus.text.begins_with("Current: OpenGL"))
	assert(options.fields.ShowFPS.button_pressed)
	g._save_preferences()
	assert(saved.load("user://preferences.cfg")==OK and not saved.has_section_key("video","renderer"))
	assert(saved.get_value("video",g.RenderSettings.PREF_KEY)==g.RenderSettings.OPENGL)
	print("PASS legacy Forward+ preference retired, FPS and unrelated settings preserved")

	var shader:String=g.map.models.mat.shader.code
	assert(not shader.contains(": source_color"))
	assert(shader.contains("ALBEDO=OUTPUT_IS_SRGB ? tint : srgb_to_linear(tint)"))
	assert(shader.contains("EMISSION=OUTPUT_IS_SRGB ? linear_to_srgb(emission_linear) : emission_linear"))
	var m=g.map
	m.weather=0
	m.snow=0
	m.darkness=0
	m.advance_atmosphere(0,true)
	var clear_energy:float=m.sun.light_energy+m.env.ambient_light_energy
	m.weather=4
	m.snow=1.0
	m.advance_atmosphere(0,true)
	assert(m.models.mat.get_shader_parameter("snow")==1.0)
	assert(m.sun.light_energy+m.env.ambient_light_energy<clear_energy*0.87)
	assert(m.env.fog_density>0.004 and m.env.fog_density<0.006)
	m.darkness=1
	m.advance_atmosphere(0,true)
	assert(m.models.mat.get_shader_parameter("holiday_glow")==1.0)
	print("PASS restrained winter exposure, restored winter haze and active night lights")
	g.queue_free()
	await process_frame
	quit()
