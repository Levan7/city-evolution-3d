# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
const Render=preload("res://scripts/renderer_settings.gd")

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g._desktop("options")
	var options=g.modal.get_child(0)
	assert(options.fields.GraphicsRenderer.text==Render.switch_label(Render.current()))
	assert(options.fields.GraphicsStatus.text.begins_with("Current: "+Render.active_label()))
	assert(Render.switch_label(Render.OPENGL)=="Switch to Vulkan")
	assert(Render.switch_label(Render.VULKAN)=="Switch to OpenGL")
	print("PASS action-oriented renderer settings and current-mode indicator")

	# Raw texture data must never be decoded before the snow/texture masks.
	# The shader's sole palette conversion is at the output boundary.
	var shader:String=g.map.models.mat.shader.code
	assert(not shader.contains(": source_color"))
	assert(shader.contains("ALBEDO=OUTPUT_IS_SRGB ? tint : srgb_to_linear(tint)"))
	assert(shader.contains("EMISSION=OUTPUT_IS_SRGB ? linear_to_srgb(emission_linear) : emission_linear"))
	var m=g.map
	m.weather=4
	m.snow=1.0
	m.darkness=0
	m.compatibility_lighting=true
	m.advance_atmosphere(0,true)
	var snow:float=m.models.mat.get_shader_parameter("snow")
	var gl_fog:float=m.env.fog_density
	var gl_energy:float=m.sun.light_energy
	m.compatibility_lighting=false
	m.advance_atmosphere(0,true)
	assert(m.models.mat.get_shader_parameter("snow")==snow and snow==1.0)
	assert(m.sun.light_energy>gl_energy and m.env.fog_density<gl_fog)
	assert(gl_fog<0.005)
	m.darkness=1
	m.advance_atmosphere(0,true)
	assert(m.models.mat.get_shader_parameter("holiday_glow")==1.0)
	print("PASS common raw texture/snow inputs, one output color conversion and calibrated atmosphere profiles")

	var parsed:=Render.handoff(PackedStringArray(["--ce-renderer-boot=123-456","--ce-renderer-target=forward_plus"]))
	assert(parsed.boot=="123-456" and parsed.token=="" and parsed.target==Render.VULKAN)
	assert(Render.handoff(PackedStringArray(["--ce-renderer-boot=../bad","--ce-renderer-target=forward_plus"])).boot=="")
	# Real independent headless child: check the direct-start receipt without
	# opening a GL parent window. A Vulkan mismatch must accept the available GL
	# window instead of entering another restart loop.
	if OS.has_feature("editor"):
		var token:="%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
		var path:=Render.receipt(token)
		assert(Render.write_receipt(path,"pending"))
		var args:=PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--rendering-method","forward_plus","--rendering-driver","vulkan","--quit-after","60","--","--ce-renderer-boot="+token,"--ce-renderer-target=forward_plus"])
		var output:Array=[]
		assert(OS.execute(OS.get_executable_path(),args,output,true)==0)
		assert(Render.read_receipt(path)=="ready",str(output))
		assert(str(output).count("Title ready")==1)
		DirAccess.remove_absolute(path)
		assert(Render.write_receipt(path,"pending"))
		args[args.find("forward_plus")]="gl_compatibility"
		args[args.find("vulkan")]="opengl3"
		output.clear()
		assert(OS.execute(OS.get_executable_path(),args,output,true)==0)
		assert(Render.read_receipt(path)=="ready",str(output))
		assert(str(output).count("Title ready")==1)
		DirAccess.remove_absolute(path)
		var saved:=ConfigFile.new()
		assert(saved.load("user://preferences.cfg")==OK)
		assert(saved.get_value("video","renderer","")==Render.OPENGL)
		print("PASS direct Vulkan startup receipt and native GL fallback without relaunch (headless)")
	g.queue_free()
	await process_frame
	quit()
