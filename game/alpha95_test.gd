# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var m=g.map
	m.weather=4
	m.snow=1.0
	m.darkness=0.0
	m.advance_atmosphere(0,true)
	var fog:float=m.env.fog_density
	var energy:float=m.sun.light_energy
	var color:Color=m.env.fog_light_color
	assert(fog>0.004 and fog<0.006)
	m.toggle_fly()
	m.advance_atmosphere(0,true)
	assert(m.fly and is_equal_approx(m.env.fog_density,fog) and m.env.fog_light_color==color)
	assert(is_equal_approx(energy,m.sun.light_energy))
	m.toggle_fly()
	assert(not m.fly and is_equal_approx(m.env.fog_density,fog))
	var shader:String=m.models.mat.shader.code
	assert(shader.contains("0.13,0.65,up") and shader.contains("0.55+roofpatch*0.39"))
	assert(shader.contains("ground || bare") and shader.contains("CUSTOM0.x*wind_strength"))
	for id in [43,14,5,0,7]:
		var mesh:ArrayMesh=m.models.get_mesh(id,1)
		var arrays=mesh.surface_get_arrays(0)
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_CUSTOM0]
		assert(weights.size()==arrays[Mesh.ARRAY_VERTEX].size()*4)
		var strongest:=0.0
		for i in range(0,weights.size(),4):
			strongest=maxf(strongest,weights[i])
		assert(strongest<=0.08501)
		assert((strongest>0.0)==(id in [43,14,5]),"Wind weights assigned to wrong geometry")
	print("PASS shared winter atmosphere, snow material coverage rules and rooted vegetation weights")

	m.weather=0
	m.snow=0.0
	m.advance_atmosphere(0,true)
	assert(m.atmosphere_wetness==0.0)
	var drift:Vector2=m.storm_fx.drift
	m.weather=3
	m.advance_atmosphere(0.5)
	assert(m.atmosphere_wetness>0.0 and m.atmosphere_wetness<1.0)
	assert(m.atmosphere_clouds>0.1 and m.atmosphere_clouds<0.98)
	assert(m.storm_fx.drift!=drift and m.storm_fx.cloud_mesh.visible)
	m.advance_atmosphere(12)
	assert(m.atmosphere_wetness>0.98 and m.atmosphere_storm>0.99)
	assert(m.models.mat.get_shader_parameter("wetness")>0.98)
	assert(m.models.water_mat.get_shader_parameter("cloud_cover")>0.97)
	assert(m.storm_fx.cloud_material.get_shader_parameter("storm")>0.99)
	m.storm_fx.strike(101,Vector3(30,0,30),100,m.camera)
	assert(m.storm_fx.bolt_mesh.visible and m.storm_fx.paths.size()==4)
	assert(m.storm_fx.bolt_mesh.mesh.get_surface_count()==2)
	m.advance_atmosphere(0.25)
	var age:float=m.storm_fx.bolt_age
	assert(m.storm_fx.flash_strength()>0.0)
	m.storm_fx.strike(101,Vector3(30,0,30),100,m.camera)
	assert(m.storm_fx.bolt_age==age)
	m.advance_atmosphere(1.0)
	assert(not m.storm_fx.bolt_mesh.visible and m.storm_fx.flash_strength()==0.0)
	m.weather=0
	m.advance_atmosphere(1.0)
	assert(m.atmosphere_wetness>0.9 and m.atmosphere_wetness<1.0)
	m.advance_atmosphere(100)
	assert(m.atmosphere_wetness<0.01)
	print("PASS animated clouds, wind, wetting/drying, storm transitions and one branched bolt per event")

	if DisplayServer.get_name()!="headless":
		g._desktop("newgame")
		var screen=g.modal.get_child(0)
		screen.act("RiverDelta")
		screen.size_index=1
		screen.fields.WithVillage.button_pressed=true
		screen.fields.WithoutTrees.button_pressed=false
		screen.fields.WorldSeedInput.text="4137"
		screen.act("StartButton")
		while g.loading_city:await process_frame
		g._set_speed(0)
		g.set_process(false)
		m.weather=4
		m.snow=1.0
		m.darkness=0.0
		m.festive=true
		m.center_on(g.stats.focus)
		m.advance_atmosphere(0,true)
		m.update_view()
		g.weather_layer.weather=4
		g.weather_layer.reset_weather()
		var output:=OS.get_environment("CE_VISUAL_OUTPUT")
		await capture(output,"-winter-city")
		m.toggle_fly()
		m.advance_atmosphere(0,true)
		await capture(output,"-winter-flight")
		m.toggle_fly()
		m.weather=3
		m.snow=0.0
		m.festive=false
		m.advance_atmosphere(0,true)
		m.update_view()
		g.weather_layer.weather=3
		g.weather_layer.reset_weather()
		m.storm_fx.strike(102,m.focus,m.map_size,m.camera)
		await capture(output,"-storm")
		m.toggle_fly()
		m.camera.position=Vector3(m.focus.x,3,m.focus.z)
		m.pitch=-0.34
		m._sync()
		m.advance_atmosphere(0,true)
		await capture(output,"-clouds")
		m.toggle_fly()
		print("PASS rendered winter flight and storm frames on ",RenderingServer.get_current_rendering_method())
	g.queue_free()
	await process_frame
	quit()

func capture(output:String,suffix:String):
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
	assert(tones.size()>8,"Weather frame unexpectedly blank")
	if output!="":assert(img.save_png(output.get_basename()+suffix+".png")==OK)
