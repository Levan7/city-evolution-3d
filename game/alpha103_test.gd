# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio_available=false
	await process_frame
	await g._start_city("Test","Error",g.engine.load_city.bind(ProjectSettings.globalize_path("res://assets/opening/Transport-Sandbox.scn.gz")))
	g._set_speed(0)
	g.set_process(false)
	var e=g.engine
	var center:=Vector2i(-1,-1)
	# Mature test scenario has all transport eras unlocked. Find unused dry lots.
	for y in range(5,int(e.snapshot().size)-6):
		for x in range(5,int(e.snapshot().size)-6):
			var good:=true
			for dy in [0,3,6]:
				for dx in [-1,0,1]:
					var p:=Vector2i(x+dx,y+dy)
					if e.inspect_tile(p).id not in [0,42,43,44,45]:good=false
			if good:
				center=Vector2i(x,y)
				break
		if center.x>=0:break
	assert(center.x>=0)
	var models=g.map.models
	for i in 3:
		var p:=center+Vector2i(0,i*3)
		var id:int=[7,11,9][i]
		var bridge:int=[46,47,48][i]
		assert(e.edit_tile(-2,p,0).is_empty())
		for dx in [-1,0,1]:
			assert(e.edit_tile(id,p+Vector2i(dx,0),0).is_empty())
		var data:PackedInt32Array=e.scene_cells(Rect2i(p-Vector2i(1,0),Vector2i(3,1)))
		assert(data[7+2]==21 and data[7+3]==bridge,"Native bridge must retain water and transport group")
		assert((data[6]&16)!=0 and (data[20]&64)!=0,"Both approaches must know the neighboring bridge")
		assert(e.bridge_height_mm(p*1000)==280)
		assert(e.bridge_height_mm((p-Vector2i(1,0))*1000)==140)
		assert(e.bridge_height_mm((p+Vector2i(1,0))*1000)==140)
		var span:ArrayMesh=models.get_mesh(bridge,data[13])
		var approach:ArrayMesh=models.get_mesh(id,data[6])
		assert(span.get_aabb().position.y<0 and span.get_aabb().end.y>0.44)
		assert(approach.get_aabb().end.y>0.30)
		assert(models.get_mesh(id,5).get_aabb().end.y<0.15)
		g.map.refresh_chunk(p/g.map.CHUNK)
	var save:=ProjectSettings.globalize_path("user://alpha103-bridges.scn.gz")
	assert(e.save_city(save).is_empty() and e.load_city(save).is_empty())
	for i in 3:
		var p:=center+Vector2i(0,i*3)
		assert(e.inspect_tile(p).id==[46,47,48][i] and e.bridge_height_mm(p*1000)==280)
	DirAccess.remove_absolute(save)
	if DisplayServer.get_name()!="headless":
		g.map.distance=14.0
		g.map.center_on(center+Vector2i(0,3))
		g.map.snow=0.0
		g.map.weather=0
		g.map.darkness=0.0
		g.map.festive=false
		g.map.models.mat.set_shader_parameter("visual_season",2)
		g.map.advance_atmosphere(0,true)
		g.map.mark_dirty()
		g.map.update_view()
		g.weather_layer.hide()
		for frame in 4:
			await process_frame
			await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(not image.is_empty())
		var target:=OS.get_environment("CE_BRIDGE_VISUAL_OUTPUT")
		if not target.is_empty():assert(image.save_png(target)==OK)
		print("PASS rendered bridge comparison")
	assert(models.get_mesh(314,0).surface_get_array_len(0)<models.get_mesh(314,1).surface_get_array_len(0))
	assert(models.get_mesh(322,0).surface_get_arrays(0)[0]!=models.get_mesh(322,2).surface_get_arrays(0)[0])
	assert(g.art.resources.has("Actor/coastal-bird"))
	assert(e.city_news().has("months") and e.city_news().has("incidents"))
	g._city_times()
	g._paper_issues()
	assert(g.modal.get_meta("heading")=="The City Times — current problems")
	g._dismiss_window()
	g._paper_archive(true)
	assert(g.modal.get_meta("heading")=="The City Times — news and incidents")
	g._dismiss_window()
	g._paper_archive(false)
	assert(g.modal.get_meta("heading")=="The City Times — monthly history")
	g._close_modal()
	print("PASS actual track, road and rail bridge groups, water retention, raised decks, approaches, fishing and coastal bird models, and separated City Times reports")
	g.queue_free()
	await process_frame
	quit()
