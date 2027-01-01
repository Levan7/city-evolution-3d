# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

const Style=preload("res://scripts/renderer_style.gd")
const Settings=preload("res://scripts/renderer_settings.gd")

func _initialize():
	run.call_deferred()

func run():
	# Check numerical bounds without requiring a real GPU. The GL branch
	# must be exactly identical, including clear, rain, and full night.
	for night:float in [0.0,0.3,0.6,1.0]:
		for a:float in [0.2,0.39,0.45,0.48]:
			for s:float in [0.047,0.38,0.472,0.67]:
				assert(Style.directional_energy(s,a,night,true,false)==s)
				assert(Style.directional_energy(s,a,night,false,true)==s)
				var adjusted:=Style.directional_energy(s,a,night,true,true)
				assert(adjusted>=s-0.00001 and adjusted<=1.88)
				if night==1.0:assert(is_equal_approx(adjusted,s))
	assert(Style.directional_energy(0.472,0.45,0,true,true)>0.944)
	assert(Style.directional_energy(0.5,0.45,0.0,true,false,true)==0.5)
	assert(is_equal_approx(Style.directional_energy(0.5,0.45,0.0,true,true,true),2.0))
	assert(is_equal_approx(Style.directional_energy(0.5,0.45,1.0,true,true,true),0.5))
	assert(is_equal_approx(Style.trial_ambient(0.45,0.0),0.36))
	assert(is_equal_approx(Style.trial_ambient(0.45,1.0),0.45))
	assert(Settings.normalize("forward_plus")==Settings.OPENGL)
	assert(Settings.normalize("mobile")==Settings.VULKAN)
	var args:=Settings.launch_args(Settings.VULKAN,"12-34",true,false,"","wayland")
	assert(args.has("mobile") and args.has("vulkan") and args.has("--ce-renderer-resume") and not args.has("--path"))
	assert(Settings.handoff(args).target==Settings.VULKAN)
	for api in [Settings.OPENGL,Settings.VULKAN]:
		for speed in range(4):
			var handoff:=Settings.handoff(Settings.launch_args(api,"12-34",true,false,"","x11",speed,false))
			assert(handoff.target==api and handoff.resume and handoff.resume_speed==speed and not handoff.resume_traffic)
	print("PASS reference OpenGL energy unchanged; bounded Vulkan compensation; explicit mobile restart")

	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var m=g.map
	m.weather=4
	m.snow=1.0
	m.darkness=0.0
	m.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var shader:String=m.storm_fx.cloud_material.shader.code
	assert(shader.contains("-VERTEX.z-camera_near") and shader.contains("edge*near_fade") and shader.contains("fwidth(VERTEX.z)"))
	for zoom:float in [12.0,30.0,55.0,90.0]:
		m.camera.size=zoom
		m.advance_atmosphere(0,true)
		var width:float=m.storm_fx.cloud_material.get_shader_parameter("near_fade_width")
		assert(width>=6.0 and width>=zoom*0.24-0.0001)
		assert(is_equal_approx(m.storm_fx.cloud_material.get_shader_parameter("camera_near"),m.camera.near))
		assert(smoothstep(0.0,width,0.0)==0.0)
		assert(smoothstep(0.0,width,width*0.1)<0.05)
		assert(smoothstep(0.0,width,width)==1.0)
	m.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	m.advance_atmosphere(0,true)
	assert(m.storm_fx.cloud_material.get_shader_parameter("near_fade_width")==6.0)
	print("PASS cloud opacity fades to zero at near clip in both projections; zoom-scaled feathering")

	if DisplayServer.get_name()!="headless":
		var expected:=OS.get_environment("CE_EXPECT_RENDERER")
		var actual:=RenderingServer.get_current_rendering_method()
		assert(expected=="" or actual==expected,"Unexpected renderer fallback: "+actual)
		if expected=="mobile":assert(RenderingServer.get_current_rendering_driver_name()=="vulkan")
		assert(m.renderer_device==(actual in ["mobile","forward_plus"]))
		# Same city, simulation state, camera and weather on both APIs.
		m.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		var reference_save:=OS.get_environment("CE_REFERENCE_SAVE")
		if not reference_save.is_empty() and FileAccess.file_exists(reference_save):
			await g._start_city("Renderer test","Could not load reference city",g.engine.load_city.bind(reference_save))
		else:
			await g._start_city("Renderer test","Could not create reference city",g.engine.new_city.bind(0,150,true,false,4137,0))
			if not reference_save.is_empty():assert(g.engine.save_city(reference_save).is_empty())
		g._set_speed(0)
		g.set_process(false)
		m.darkness=0.0
		m.festive=true
		m.models.mat.set_shader_parameter("visual_season",0)
		m.weather=4
		m.snow=1.0
		m.distance=55.0
		m.center_on(g.stats.focus)
		m.advance_atmosphere(0,true)
		m.update_view()
		# Hide animated precipitation in the comparison only. Both captures
		# retain world-space clouds, terrain, decorations and actual lighting.
		g.weather_layer.hide()
		await capture("winter-wide")
		m.distance=19.0
		m.center_on(g.stats.focus)
		m.update_view()
		await capture("winter-close")
		m.toggle_fly()
		m.advance_atmosphere(0,true)
		await capture("winter-flight")
		m.toggle_fly()
		m.weather=0
		m.advance_atmosphere(0,true)
		m.update_view()
		await capture("snow-clear")
		m.darkness=0.55
		m.advance_atmosphere(0,true)
		await capture("dusk")
		m.darkness=0
		m.models.mat.set_shader_parameter("visual_season",2)
		m.snow=0
		m.weather=0
		m.festive=false
		m.advance_atmosphere(0,true)
		m.update_view()
		await capture("clear")
		if actual=="gl_compatibility":
			for season in [1,3]:
				m.models.mat.set_shader_parameter("visual_season",season)
				await capture("spring" if season==1 else "autumn")
			m.models.mat.set_shader_parameter("visual_season",2)
		m.weather=3
		m.advance_atmosphere(0,true)
		m.update_view()
		await capture("storm")
		m.weather=4
		m.snow=1
		m.festive=true
		m.darkness=1.0
		m.advance_atmosphere(0,true)
		m.update_view()
		await capture("night")
		m.distance=55.0
		m.center_on(g.stats.focus)
		m.update_view()
		await capture("night-wide")
		g._show_modal_alert({"title":"New Buildings and Tools","text":"Available in the build menu:\nElementary School","icon":"invention"})
		await capture("notification")
		g._close_modal()
		print("PASS rendered comparable reference scenes on ",actual," / ",RenderingServer.get_current_rendering_driver_name())
	g.queue_free()
	await process_frame
	quit()

func capture(name:String):
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	assert(not img.is_empty())
	var tones:={}
	for j in 18:
		for i in 24:
			var c:=img.get_pixel(int(img.get_width()*(0.15+0.70*i/24.0)),int(img.get_height()*(0.08+0.72*j/18.0)))
			tones[Vector3i(int(c.r*31),int(c.g*31),int(c.b*31))]=true
	assert(tones.size()>8,"Rendered city is blank")
	var output:=OS.get_environment("CE_VISUAL_OUTPUT")
	if output!="":assert(img.save_png(output+"-"+name+".png")==OK)
