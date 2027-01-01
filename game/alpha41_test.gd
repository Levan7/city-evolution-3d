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
	# Natural woodland and bare ground must share identical corners, even
	# on chunk seams. The stored simulation centre levels are not changed.
	var smooth_trees:=0
	var seam_edges:=0
	var waterfall:=Vector2i(-1,-1)
	for z in range(1,149):
		for x in range(1,149):
			var k:=(z*150+x)*7
			var flags:=heights[k+5]
			if waterfall.x<0 and flags&15:waterfall=Vector2i(x,z)
			if not flags&32:continue
			if cells[k+3] in [43,44,45] and (heights[k+1]!=heights[k+2] or heights[k+1]!=heights[k+3] or heights[k+1]!=heights[k+4]):
				smooth_trees+=1
			if heights[k+7+5]&32:
				assert(heights[k+2]==heights[k+7+1] and heights[k+3]==heights[k+7+4],"Natural east-edge crack")
				if (x+1)%m.CHUNK==0:seam_edges+=1
			var below:=k+150*7
			if heights[below+5]&32:
				assert(heights[k+4]==heights[below+1] and heights[k+3]==heights[below+2],"Natural south-edge crack")
				if (z+1)%m.CHUNK==0:seam_edges+=1
	assert(smooth_trees>50 and seam_edges>50)
	assert(waterfall.x>=0)
	var buffers:Dictionary=e.relief_mesh(Rect2i(waterfall,Vector2i.ONE))
	assert(buffers.fall_vertices.size()>=6 and buffers.fall_uv.size()==buffers.fall_vertices.size())
	var peak_buffers:Dictionary=e.relief_mesh(Rect2i(tile/m.CHUNK*m.CHUNK,Vector2i.ONE*m.CHUNK))
	assert(peak_buffers.vertices.size()>0 and peak_buffers.vertices.size()==peak_buffers.normals.size())
	assert(peak_buffers.uv.size()==peak_buffers.vertices.size() and peak_buffers.uv2.size()==peak_buffers.vertices.size())
	assert(peak_buffers.indices.size()%3==0)
	for i:int in peak_buffers.indices:assert(i>=0 and i<peak_buffers.vertices.size())
	for normal:Vector3 in peak_buffers.normals:assert(absf(normal.length()-1.0)<0.01)

	m.refresh_chunk(tile/m.CHUNK)
	m.refresh_chunk(castle/m.CHUNK)
	if sloped_road.x>=0:m.refresh_chunk(sloped_road/m.CHUNK)
	assert(m.chunks.has(tile/m.CHUNK))
	# Simulated animation flag changes update the record but preserve the
	# ground and static instance batches.
	var key:Vector2i=tile/m.CHUNK
	var previous_ground:int=m.terrain_build_count
	var previous_scenery:int=m.scenery_build_count
	var changed:PackedInt32Array=m.chunks[key].data.duplicate()
	changed[5]=changed[5]^64
	m.chunks[key].data=changed
	m.refresh_chunk(key)
	assert(m.terrain_build_count==previous_ground and m.scenery_build_count==previous_scenery)
	assert(m.chunks[key].data==e.scene_cells(Rect2i(key*m.CHUNK,Vector2i.ONE*m.CHUNK)))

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
	m.last_update=-1000
	m.update_view()
	while not m.pending_chunks.is_empty():m.update_view()
	# Clear any outstanding explicit edit refresh. Paused animation ticks
	# must no longer scan or rebuild the visible static chunks.
	m.dirty=false
	var checked:int=m.chunk_check_count
	for frame in 10:g._process(0.05)
	assert(m.chunk_check_count==checked,"Paused animation rescanned terrain")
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
		while not m.pending_chunks.is_empty():
			m.update_view()
			await process_frame
		g.weather_layer.hide()
		for frame in 4:
			await process_frame
			await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(not image.is_empty())
		var target:=OS.get_environment("CE_TERRAIN_VISUAL_OUTPUT")
		if not target.is_empty():assert(image.save_png(target)==OK)
		print("PASS rendered Preview 41 alpine terrain")
		# First notification is assembled offscreen and only displayed once
		# complete. Capture the actual displayed popup alongside terrain.
		g._close_modal()
		g._show_modal_alert({"title":"New Buildings and Tools","text":"Available in the build menu:\nElementary School","icon":"invention"})
		for frame in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var popup:Control=g.modal.get_node("Notification")
		assert(popup.visible and popup.position.x>=0 and popup.position.y>=0)
		assert((popup.position+popup.size*popup.scale).x<=g.modal.size.x+1)
		assert((popup.position+popup.size*popup.scale).y<=g.modal.size.y+1)
		var alert_target:=OS.get_environment("CE_TERRAIN_NOTIFICATION_OUTPUT")
		if not alert_target.is_empty():assert(root.get_texture().get_image().save_png(alert_target)==OK)
		print("PASS rendered first notification")
		# The first *banner* is a different code path from the modal above.
		# Capture its first rendered frame, not only a settled third frame.
		g._close_modal()
		g.alerts.clear()
		g.modal_alerts.clear()
		g.alert_seconds=0
		if is_instance_valid(g.banner):
			g.banner.free()
			g.banner=null
		g._queue_alert("Mayor proposes five-year plan 1: Basic utilities. Open City Hall > Plan to decide.")
		g._show_alerts(0.016)
		assert(g.banner.visible and g.banner.size.y<130)
		await RenderingServer.frame_post_draw
		assert(g.banner.size.y<130)
		var banner_target:=OS.get_environment("CE_TERRAIN_BANNER_OUTPUT")
		if not banner_target.is_empty():assert(root.get_texture().get_image().save_png(banner_target)==OK)
		print("PASS rendered first news banner")
		g._dismiss_alert()

	print("PASS Preview 41 native relief, castle, saved heights, terrain ray picking, coverage, planning view and models")
	g.queue_free()
	await process_frame
	quit()
