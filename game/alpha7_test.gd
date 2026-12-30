extends SceneTree
func _initialize():
	run.call_deferred()

func button(root_node:Node,caption:String)->Button:
	for item in root_node.find_children("*","Button",true,false):
		if item.text.begins_with(caption):return item
	return null

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._desktop("newgame")
	var screen=g.modal.get_child(0)
	screen.act("TemperateArea")
	var old:int=screen.size_index
	screen.act("MapSizeNext")
	var expected:int=posmod(old+1,g.SIZES.size())
	assert(screen.size_index==expected)
	var disk:=ConfigFile.new()
	assert(disk.load("user://preferences.cfg")==OK)
	assert(disk.get_value("world","size_index")==expected)
	g._close_modal()
	g._desktop("newgame")
	screen=g.modal.get_child(0)
	assert(screen.size_index==expected)
	screen.act("TemperateArea")
	screen.act("StartButton")
	while g.loading_city:await process_frame
	assert(g.active and g.stats.size==g.SIZES[expected])
	g._set_speed(0)
	g._desktop("options")
	screen=g.modal.get_child(0)
	var current:int=g.track
	screen.act("TrackNext")
	assert(g.track==(current+1)%g.playlist.size())
	screen.act("TrackPrev")
	assert(g.track==current)
	screen.act("MusicVolumePlus")
	assert(is_equal_approx(g.music.volume_db,g._gain(g.music_volume)))
	screen.act("Soundtrack")
	assert(g.track==0)
	assert(disk.load("user://preferences.cfg")==OK and disk.get_value("audio","classic")== (g.playlist==g.CLASSIC))
	g._close_modal()
	print("PASS map-size selection survives reopen and creates requested map; music selection/volume persistence")
	var reports:Array=g.engine.cabinet()
	assert(reports.size()==9)
	g._open_advisors()
	await process_frame
	for report:Dictionary in reports:
		assert(report.has("opening") and report.has("issues") and report.has("recommendation") and report.has("summary"))
		assert(not report.opening.is_empty() and not report.summary.is_empty() and not report.guidance.is_empty())
		assert(g.art.texture("images/advisors/%d.png"%report.portrait)!=null)
	for i in reports.size():
		g._advisor_detail(i)
		await process_frame
		assert(button(g.modal,"Back to advisors")!=null)
		assert(button(g.modal,"Draft plan")!=null or button(g.modal,"Review active plan")!=null)
		assert(g.civic.panel.find_children("*","ScrollContainer",true,false).size()==1)
	g._advisor_detail(0)
	var draft:=button(g.modal,"Draft plan")
	if draft!=null:
		draft.pressed.emit()
		assert(g.engine.snapshot().plan_state==1 or g.engine.snapshot().plan_state==2)
	g._open_advisors()
	g._all_advice()
	g._close_modal()
	print("PASS cabinet portraits, nine complete reports and plan actions")
	g._open_build_group("Power")
	var locked:=0
	for id in g.build_buttons:
		var item:Dictionary=g.catalogue[id]
		var b:Button=g.build_buttons[id]
		assert(b.disabled==not item.unlocked)
		if b.disabled:locked+=1
	assert(locked>0)
	g.build_panel.hide()
	var market:PackedInt32Array=g.engine.coverage(6,Vector2i(25,25),false)
	assert(market.size()/3==30*30)
	var substation:PackedInt32Array=g.engine.coverage(3,Vector2i(25,25),false)
	assert(substation.size()/3==29*29)
	var bus:PackedInt32Array=g.engine.coverage(56,Vector2i(25,25),false)
	assert(bus.size()>0 and bus.size()%3==0)
	g.map.show_coverage(6,Vector2i(25,25),false)
	assert(g.map.coverage_marker.visible and g.map.coverage_marker.multimesh.instance_count==900)
	g.map.show_coverage(0,Vector2i(-1,-1),false)
	assert(not g.map.coverage_marker.visible)
	print("PASS disabled catalogue entries and exact native coverage")
	var cash:int=g.engine.snapshot().money
	g._map_mode(9)
	assert(button(g.modal,"Yes")!=null and not g.engine.survey_info(8).done)
	button(g.modal,"Yes").pressed.emit()
	assert(g.engine.survey_info(8).done and g.engine.snapshot().money==cash-1000000)
	assert(not is_instance_valid(g.modal))
	g._map_mode(9)
	assert(not is_instance_valid(g.modal))
	assert(g.engine.map_overlay(9).size()==g.stats.size*g.stats.size*3)
	for id in [97,98]:
		var info:Dictionary=g.engine.survey_info(id)
		assert(info.cost>0 and not info.done)
	g._map_mode(0)
	print("PASS coal map confirmation and one-time purchase, gold/oil info")
	for id in [16,20,56,409]:
		var mesh:Mesh=g.map.models.get_mesh(id)
		assert(mesh.get_surface_count()==1 and mesh.get_aabb().size.y>0.1)
	assert(g.map.models.get_mesh(16,0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=g.map.models.get_mesh(16,2).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	g.engine.set_policy("sky",2)
	g.stats=g.engine.snapshot()
	g._apply_sky()
	g.map.update_view()
	assert(g.map.darkness==1.0)
	# Alpha 9 fades lighting instead of abruptly switching the whole city.
	g.map.advance_atmosphere(6.0)
	assert(g.map.sun.light_energy<0.1)
	g.engine.set_policy("sky",1)
	g.stats=g.engine.snapshot()
	g._apply_sky()
	g.map.update_view()
	assert(g.map.darkness==0)
	g.map.advance_atmosphere(6.0)
	assert(g.map.sun.light_energy>0.4)
	await g._open_scenario("good_times")
	g._set_speed(0)
	var n:int=g.stats.size
	var full:=Rect2i(0,0,n,n)
	var dock:=Vector2i(-1,-1)
	var cells:PackedInt32Array=g.engine.scene_cells(full)
	for i in range(0,cells.size(),7):
		if cells[i+2]==21:
			for offset in [Vector2i(-2,0),Vector2i(0,-2),Vector2i(1,0),Vector2i(0,1)]:
				var tile:Vector2i=Vector2i(cells[i],cells[i+1])+offset
				if g.engine.build_check(79,tile).is_empty():
					dock=tile
					break
		if dock.x>=0:break
	assert(dock.x>=0,"Good Times should allow fishing station on water")
	assert(g.engine.edit_tile(79,dock,0).is_empty())
	var boat_records:PackedInt32Array=g.engine.boat_tiles(full)
	var skiffs:=0
	for i in range(0,boat_records.size(),8):
		if g.art.resources[boat_records[i+2]]=="Actor/fishing-skiff":
			var t:=Vector2i(boat_records[i],boat_records[i+1])
			if t.distance_to(dock)<11.0:skiffs+=1
	assert(skiffs>0,"New fishery must display a fishing boat on its local route")
	g.map.center_on(dock)
	g.map.last_actor=-1000
	g.map.update_view()
	var visible_skiffs:=0
	for actor in g.map.actors:
		if actor.visible and actor.mesh in [g.map.models.get_mesh(314,0),g.map.models.get_mesh(314,1)]:
			visible_skiffs+=1
	assert(visible_skiffs>0,"Fishing skiff must become a visible 3D actor")
	print("PASS landfill/urban mine/terminal meshes, native day/night, fishing skiff in view")
	quit()
