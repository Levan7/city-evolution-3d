# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var w=g.weather_layer
	w.weather=4
	w.reset_weather()
	# Check actual screen coordinates at common resolutions/time values,
	# including 1080p where the old three-speed pattern became horizontal lines.
	for resolution:Vector2 in [Vector2(1280,720),Vector2(1920,1080),Vector2(1920,994)]:
		for time:float in [0.0,0.25,3.0,60.0]:
			var bins:=PackedInt32Array()
			bins.resize(ceili(resolution.y/4.0))
			var n:=clampi(int(resolution.x*resolution.y/2600.0),100,w.MAX_FLAKES)
			for i in n:
				var xy:Vector2=w.flake_position(i,resolution,time)
				assert(xy.x>=0 and xy.x<resolution.x and xy.y>=0 and xy.y<resolution.y)
				bins[int(xy.y/4.0)]+=1
			var largest:=0
			for b in bins:largest=maxi(largest,b)
			assert(largest<maxi(15,int(n*0.025)),"Snow clumped into a horizontal row")
	var initial:Vector2=w.flake_position(0,Vector2(1920,1080),w.precipitation_seconds)
	var sim_time:int=w.visual_time
	w.advance_weather(0.33)
	assert(w.visual_time==sim_time and w.flake_position(0,Vector2(1920,1080),w.precipitation_seconds)!=initial)
	w.weather=0
	w.advance_weather(10.0)
	assert(w.snow_opacity<0.005)
	print("PASS independent snowfall distribution at 720p, 994p, 1080p, real-time motion and fade")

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
	assert(g.active)
	m.snow=1.0
	m.weather=4
	m.darkness=0.0
	m.festive=true
	m.people_visible=true
	m.center_on(g.stats.focus)
	m.advance_atmosphere(0,true)
	m.update_view()
	var models=m.models
	var tile: ArrayMesh=models.get_mesh(21,0)
	assert(tile==models.get_mesh(21,15))
	assert(tile.surface_get_material(0)==models.water_mat)
	assert(models.get_mesh(43,0).surface_get_material(0)==models.mat)
	# Four-by-four top quads: no extra screen-space scene copy or transparent pass.
	var indices:PackedInt32Array=tile.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	assert(indices.size()/3==32)
	var shader:String=models.water_mat.shader.code
	for expensive in ["hint_screen_texture","hint_depth_texture","SCREEN_TEXTURE","DEPTH_TEXTURE","ALPHA="]:
		assert(not shader.contains(expensive))
	assert(shader.contains("INSTANCE_CUSTOM.g") and shader.contains("waves(world_xz,TIME*motion_scale)"))
	var total_water:=0
	var water_batches:=0
	var masks:={}
	var closest_bank:=Vector2i(-1,-1)
	var bank_dist:=INF
	for chunk:Dictionary in m.chunks.values():
		var expected:={}
		var data:PackedInt32Array=chunk.data
		for i in range(0,data.size(),7):
			if data[i+2]==21:
				var point:=Vector2i(data[i],data[i+1])
				expected[point]=(data[i+5]>>8)&15
				var d:=Vector2(point).distance_squared_to(Vector2(m.focus.x,m.focus.z))
				if expected[point]!=0 and d<bank_dist:
					closest_bank=point
					bank_dist=d
		var count:=0
		for child in chunk.node.get_children():
			if child is MultiMeshInstance3D and child.multimesh.mesh==tile:
				count+=1
				assert(child.multimesh.instance_count==expected.size())
				# The dummy renderer doesn't keep GPU instance transforms. The
				# real-renderer CI run checks the uploaded mask/position data.
				if DisplayServer.get_name()!="headless":
					for i in child.multimesh.instance_count:
						var at:Vector3=child.multimesh.get_instance_transform(i).origin
						var key:=Vector2i(roundi(at.x),roundi(at.z))
						assert(expected.has(key))
						var mask:int=roundi(child.multimesh.get_instance_custom_data(i).g*15.0)
						assert(mask==expected[key],"Water mask lost in instance data")
				for mask in expected.values():masks[mask]=true
				total_water+=expected.size()
		assert(count==int(not expected.is_empty()))
		water_batches+=count
	assert(total_water>0 and masks.size()>1)
	var batch_fixture:={}
	m.batch(batch_fixture,21,0,Vector3(1,0,2),1.0,false,13)
	m.batch(batch_fixture,21,0,Vector3(2,0,2),1.0,false,2)
	assert(batch_fixture.size()==1 and batch_fixture[Vector2i(21,0)][0][2]==13 and batch_fixture[Vector2i(21,0)][1][2]==2)
	print("PASS native water topology: ",total_water," parcels in ",water_batches," batches; ",masks.size()," shore masks; 32 triangles/tile")
	m.weather=3
	m.advance_atmosphere(0,true)
	assert(models.water_mat.get_shader_parameter("rain_amount")==1.0)
	m.weather=4
	m.advance_atmosphere(0,true)
	assert(models.water_mat.get_shader_parameter("rain_amount")==0.0)
	assert(models.mat.get_shader_parameter("snow")==1.0)
	assert(m.env.fog_density>0.004 and m.env.fog_density<0.006)
	assert(models.mat.shader.code.contains("canopy_patch") and models.mat.shader.code.contains("0.13,0.65,up"))
	var tree_normals:PackedVector3Array=models.get_mesh(43,1).surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	for normal in tree_normals:assert(absf(normal.length()-1.0)<0.01)
	print("PASS independent summer/winter water and snow, foliage normals and winter fog")

	var winter=m.winter
	winter.rebuild(m,true)
	assert(winter.children.size()>0,"No snowy village play scene")
	winter.play_seconds=0.67
	winter._animate_children(m)
	assert(winter.child_nodes[0].visible and winter.child_nodes[1].visible and winter.snowballs[0].visible)
	var at:Vector3=winter.snowballs[0].position
	winter.play_seconds=0.95
	winter._animate_children(m)
	assert(not at.is_equal_approx(winter.snowballs[0].position))
	assert(models.get_mesh(413,2).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=models.get_mesh(413,3).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	m.darkness=1
	m.advance_atmosphere(0,true)
	winter._update_lights(m)
	assert(winter.light_count>0 and winter.light_map!=null)
	assert(winter.halos.visible and winter.halos.multimesh.instance_count==winter.glow_points.size())
	assert(m.models.mat.get_shader_parameter("lamp_strength")>0.9)
	print("PASS starter village snowball flight, children throw poses and world-space festive lamps")

	# CI also runs this same script with an actual Compatibility renderer.
	# Save a frame of the real scenario to the diagnostics artifact, rather
	# than trusting headless shader source checks alone.
	if DisplayServer.get_name()!="headless":
		# Only a real renderer retains the multimesh transform buffer.
		for i in winter.light_count:
			var anchor:Vector3=winter.halos.multimesh.get_instance_transform(i).origin
			assert(anchor.is_equal_approx(winter.glow_points[i][0]))
		var output:=OS.get_environment("CE_VISUAL_OUTPUT")
		m.darkness=0.0
		m.advance_atmosphere(0,true)
		winter._update_lights(m)
		w.weather=4
		w.reset_weather()
		assert(RenderingServer.get_current_rendering_method()=="gl_compatibility")
		await capture(output,true)
		# Capture identical framing without snow for comparison.
		m.snow=0.0
		m.weather=0
		m.advance_atmosphere(0,true)
		w.weather=0
		w.reset_weather()
		await capture(output.get_basename()+"-clear.png" if output!="" else "")
		m.snow=1.0
		m.weather=4
		m.advance_atmosphere(0,true)
		w.weather=4
		w.reset_weather()
		m.darkness=1.0
		m.advance_atmosphere(0,true)
		winter._update_lights(m)
		await capture(output.get_basename()+"-night.png" if output!="" else "")
		# A separate shoreline view exercises the new shader close-up.
		assert(closest_bank.x>=0)
		m.darkness=0.0
		m.advance_atmosphere(0,true)
		m.distance=18.0
		m.center_on(closest_bank)
		m.update_view()
		await capture(output.get_basename()+"-water.png" if output!="" else "")
		print("PASS rendered winter, night and shoreline frames on ",RenderingServer.get_current_rendering_method())

	m.people_visible=false
	winter.rebuild(m,true)
	winter._animate_children(m)
	assert(winter.children.is_empty() and not winter.child_nodes[0].visible)
	g.queue_free()
	await process_frame
	quit()


func capture(output:String,check_winter:=false):
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	assert(not img.is_empty())
	var tones:={}
	var clipped:=0
	for j in 18:
		for i in 24:
			var c:=img.get_pixel(int(img.get_width()*(0.15+0.70*i/24.0)),int(img.get_height()*(0.08+0.72*j/18.0)))
			if minf(c.r,minf(c.g,c.b))>0.98:clipped+=1
			tones[Vector3i(int(c.r*31),int(c.g*31),int(c.b*31))]=true
	assert(tones.size()>8,"Rendered city unexpectedly blank")
	if check_winter:
		print("[visual] near-white pixels: ",clipped,"/432")
		assert(clipped<216,"Winter city has become a clipped white sheet")
	if output!="":assert(img.save_png(output)==OK)
