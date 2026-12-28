# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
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
	var m=g.map
	var winter=m.winter
	assert(g.active and g.stats.size==100)
	var cash:int=g.engine.snapshot().money
	m.festive=true
	m.snow=1
	m.weather=4
	m.darkness=0
	m.advance_atmosphere(0,true)
	m.center_on(g.stats.focus)
	m.update_view()
	winter.rebuild(m,true)
	assert(winter.counts.get(403,0)>0,"No Christmas trees in starter village")
	assert(winter.counts.get(410,0)>0,"No decorated streets in starter village")
	assert(winter.counts.get(404,0)>0,"No festive building entrances in starter village")
	assert(winter.counts.get(415,0)>0,"No actual building eave lights")
	var count:Dictionary=winter.counts.duplicate()
	assert(g.engine.snapshot().money==cash)
	print("PASS actual starter village holiday geometry: ",count)
	# Inspect native occupancy data, not a guessed residential type.
	var actual_homes:=0
	var occupied_homes:=0
	for chunk:Dictionary in m.chunks.values():
		var d:PackedInt32Array=chunk.data
		for i in range(0,d.size(),7):
			if d[i+3] in winter.HOMES:
				actual_homes+=1
				if d[i+5]&winter.OCCUPIED_HOME:occupied_homes+=1
	assert(actual_homes>0 and occupied_homes>0)
	print("PASS native occupied residence flag: ",occupied_homes," of ",actual_homes)
	m.darkness=0.92
	m.advance_atmosphere(0,true)
	winter._update_lights(m)
	assert(winter.light_count>0 and winter.light_map!=null)
	assert(winter.halos.visible and winter.halos.multimesh.instance_count==winter.glow_points.size())
	assert(m.models.mat.get_shader_parameter("lamp_strength")>0.9)
	assert(m.models.mat.get_shader_parameter("holiday_glow")>0.9)
	m.darkness=0.0
	m.advance_atmosphere(0,true)
	winter._update_lights(m)
	assert(not winter.halos.visible and m.models.mat.get_shader_parameter("lamp_strength")==0.0)
	var fog:float=m.env.fog_density
	var ink:Color=m.env.fog_light_color
	var old_projection:int=m.camera.projection
	var old_distance:float=m.distance
	var old_focus:Vector3=m.focus
	m.toggle_fly()
	assert(m.fly and m.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and m.env.fog_enabled)
	assert(is_equal_approx(m.env.fog_density,fog) and m.env.fog_light_color==ink)
	m.toggle_fly()
	assert(not m.fly and m.camera.projection==old_projection and is_equal_approx(m.distance,old_distance))
	assert(m.focus.is_equal_approx(old_focus))
	assert(m.env.fog_enabled and is_equal_approx(m.env.fog_density,fog))
	m.projection()
	var projection:int=m.camera.projection
	m.toggle_fly()
	m.toggle_fly()
	assert(m.camera.projection==projection)
	m.weather=0
	m.snow=0
	var before:float=m.env.fog_density
	m.advance_atmosphere(0.10)
	assert(m.env.fog_density<before and m.env.fog_density>0.0016)
	m.advance_atmosphere(6.0)
	assert(m.env.fog_density<0.0018)
	print("PASS projection restoration, camera-independent atmosphere and climate interpolation")
	var weather=g.weather_layer
	weather.weather=4
	weather.reset_weather()
	weather.weather=2
	weather.advance_weather(0.1)
	assert(weather.snow_opacity>0 and weather.snow_opacity<1 and weather.rain_opacity>0 and weather.rain_opacity<1)
	weather.advance_weather(8.0)
	assert(weather.rain_opacity>0.99 and weather.snow_opacity<0.01)
	assert(is_equal_approx(db_to_linear(g._effect_gain(100)),0.93))
	assert(is_equal_approx(db_to_linear(g._effect_gain(50)),0.465))
	assert(is_equal_approx(db_to_linear(g._gain(100)),1.0))
	print("PASS particle crossfade and 7% lower effects without changing music gain")
	# Exercise sparse decoration rules with a fixed geometry fixture, independent
	# of the OS date or random terrain. This covers exact model availability,
	# snowmen, plaza tree, children, no water or wilderness decor, and sleigh.
	var real_chunks:Dictionary=m.chunks
	var cells:=PackedInt32Array()
	var settled_road:=Vector2i(14,14)
	for y in range(10,30):
		for x in range(10,30):
			var tile:=Vector2i(x,y)
			if winter._sample(tile)>=3 and winter._sample(tile)<7:
				settled_road=tile
				break
		if winter._sample(settled_road)>=3 and winter._sample(settled_road)<7:break
	var home_tile:=settled_road+Vector2i(1,0)
	var park:=Vector2i(32,32)
	while (park.x*37+park.y*19)%5!=0:park.x+=1
	cells.append_array([settled_road.x,settled_road.y,0,7,1,0,5,home_tile.x,home_tile.y,0,4,2,4096,0,park.x,park.y,0,75,1,0,0,40,40,0,75,1,0,4,70,70,21,7,1,0,5,80,80,0,7,1,0,5])
	m.chunks={Vector2i.ZERO:{"data":cells}}
	m.festive=true
	m.snow=1
	m.weather=4
	m.people_visible=true
	m.darkness=1
	m.advance_atmosphere(0,true)
	winter.rebuild(m,true)
	assert(winter.counts.get(411,0)==1)
	assert(winter.counts.get(403,0)>=1)
	assert(winter.children.size()>=1)
	winter._animate_children(m)
	assert(winter.child_nodes[0].visible and winter.child_nodes[1].visible)
	for id in [403,404,410,411,412,413,414,415]:
		assert(m.models.get_mesh(id,0).get_aabb().size.length()>0.1)
	winter.santa_elapsed=-1
	winter.santa_wait=0.01
	winter.advance_santa(m,0.02)
	assert(winter.santa.visible and winter.santa_elapsed>=0)
	var pos:Vector3=winter.santa.position
	winter.advance_santa(m,1.0)
	assert(not winter.santa.position.is_equal_approx(pos))
	winter.advance_santa(m,17.0)
	assert(not winter.santa.visible)
	m.festive=false
	winter.rebuild(m,true)
	assert(not winter.counts.has(403) and not winter.counts.has(410) and not winter.counts.has(404))
	assert(winter.counts.get(411,0)==1)
	m.snow=0
	m.weather=0
	m.people_visible=false
	winter.rebuild(m,true)
	assert(not winter.counts.has(411) and winter.children.is_empty())
	m.chunks=real_chunks
	m.distant_overview=true
	winter.update_scene(m,0.5)
	assert(not winter.visible)
	m.distant_overview=false
	print("PASS snowman, occupied/park children, plaza tree, sleigh lifecycle, seasonal cleanup and distant LOD")
	g.queue_free()
	await process_frame
	quit()
