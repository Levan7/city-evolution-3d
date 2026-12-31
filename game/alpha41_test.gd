# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio_available=false
	await process_frame
	await g._start_city("Test","Error",g.engine.new_city_relief.bind(0,150,true,false,3599589605,0,3,true))
	g._set_speed(0)
	g.set_process(false)
	var e=g.engine
	var m=g.map
	assert(e.snapshot().relief_enabled and m.is_relief())
	var heights:PackedInt32Array=e.relief_cells(Rect2i(0,0,150,150))
	assert(heights.size()==150*150*7)
	var peak:=0
	var tile:=Vector2i.ZERO
	var market:=Vector2i(-1,-1)
	var castle:=Vector2i(-1,-1)
	var road:=Vector2i(-1,-1)
	var sloped_road:=Vector2i(-1,-1)
	var cells:PackedInt32Array=e.scene_cells(Rect2i(0,0,150,150))
	for i in range(0,heights.size(),7):
		if heights[i]>peak:
			peak=heights[i]
			tile=Vector2i((i/7)%150,i/7/150)
	for i in range(0,cells.size(),7):
		var p:=Vector2i(cells[i],cells[i+1])
		if cells[i+3]==6:market=p
		if cells[i+3]==114:castle=p
		if cells[i+3] in [7,9,11]:
			road=p
			var h:PackedInt32Array=e.relief_cells(Rect2i(p,Vector2i.ONE))
			if h[1]!=h[2] or h[1]!=h[3] or h[1]!=h[4]:sloped_road=p
	assert(peak>1000 and market.x>=0 and castle.x>=0)
	m.refresh_chunk(tile/m.CHUNK)
	m.refresh_chunk(castle/m.CHUNK)
	if sloped_road.x>=0:m.refresh_chunk(sloped_road/m.CHUNK)
	assert(m.chunks.has(tile/m.CHUNK))
	m.pitch=deg_to_rad(82)
	m.center_on(tile)
	var height:float=m.surface_height(tile.x,tile.y)
	var hit=m.ground(m.camera.unproject_position(Vector3(tile.x,height,tile.y)))
	assert(hit!=null and Vector2(hit.x,hit.z).distance_to(Vector2(tile))<0.4)
	m.show_coverage(6,market,true)
	assert(m.relief_coverage.visible and m.relief_coverage.mesh.get_surface_count()>0)
	var route:Array[Vector2i]=[tile,tile+Vector2i.RIGHT]
	m.show_route(route,PackedByteArray([1,0]))
	assert(m.relief_route.visible and m.relief_route.mesh.get_aabb().end.y>1)
	m.clear_route()
	m.toggle_flat_planning()
	assert(not m.is_relief() and m.surface_height(tile.x,tile.y)==0)
	m.toggle_flat_planning()
	assert(m.is_relief())
	var save:=ProjectSettings.globalize_path("user://preview41-relief.scn.gz")
	assert(e.save_city(save).is_empty() and e.load_city(save).is_empty())
	assert(e.relief_cells(Rect2i(0,0,150,150))==heights)
	assert(e.inspect_tile(castle).id==114)
	DirAccess.remove_absolute(save)
	for id in [114,115,116,117,323,423,424]:
		assert(m.models.get_mesh(id,0).get_surface_count()>0)
	var env:=Environment.new()
	preload("res://scripts/renderer_style.gd").apply_mobile_curve(env)
	assert(env.adjustment_enabled and env.adjustment_color_correction is GradientTexture1D)
	if DisplayServer.get_name()!="headless":
		m.distance=36
		m.pitch=deg_to_rad(45)
		m.center_on(tile)
		m.weather=0
		m.darkness=0
		m.snow=0
		m.festive=false
		m.advance_atmosphere(0,true)
		m.mark_dirty()
		m.update_view()
		g.weather_layer.hide()
		for frame in 4:
			await process_frame
			await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(not image.is_empty())
		var target:=OS.get_environment("CE_TERRAIN_VISUAL_OUTPUT")
		if not target.is_empty():assert(image.save_png(target)==OK)
		print("PASS rendered Preview 41 alpine terrain")
	print("PASS Preview 41 native relief, castle, saved heights, terrain ray picking, coverage, planning view and models")
	g.queue_free()
	await process_frame
	quit()
