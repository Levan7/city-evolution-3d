extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await g._open_scenario("good_times")
	g._set_speed(0)
	for resolution in [Vector2i(1920,1027),Vector2i(960,640)]:
		root.size=resolution
		await process_frame
		for tab in [1,2,3]:
			g._turn(tab)
			await process_frame
			assert(g.map_report.visible and not g.minimap.visible)
			assert(Rect2(Vector2.ZERO,resolution).encloses(g.map_report.get_global_rect()))
			assert(g.map_report.report.stock.size()==6)
			assert(g.map_report.report.history.size()==4)
			assert(g.map_report.report.sustain.size()==6)
		g._turn(2)
		g._cycle(1)
		assert(g.finance_page==1 and g.map_report.finance_page==1)
		g._cycle(1)
		assert(g.finance_page==2 and g.map_report.finance_page==2)
		g._cycle(1)
		assert(g.finance_page==0)
		var cash:Array=g.map_report.report.cash
		assert(cash.size()==10)
		assert(cash[9]==cash[0]+cash[1]+cash[2]+cash[3]+cash[4]-cash[5]-cash[6]-cash[7]-cash[8])
	g._turn(0)
	await g._start_city("Test","Failed",g.engine.new_city.bind(4,50,false,false,452,0))
	g._set_speed(0)
	g._begin_property_zone(8)
	assert(g.map.zone_type==8 and g.map.show_districts)
	g._finish_district(Vector2i(5,5),Vector2i(8,9))
	assert(g.engine.districts().size()==1 and is_instance_valid(g.modal))
	var d:Dictionary=g.engine.districts()[0]
	assert(d.start==Vector2i(5,5) and d.end==Vector2i(8,9))
	var field:LineEdit=g.modal.find_children("*","LineEdit",true,false)[0]
	field.text="North Garden"
	field.text_submitted.emit(field.text)
	assert(g.engine.districts()[0].name=="North Garden")
	g._close_modal()
	g._set_district_outlines(false)
	assert(not g.engine.snapshot().district_outlines)
	var path:=ProjectSettings.globalize_path("user://alpha6-district.scn.gz")
	assert(g.engine.save_city(path).is_empty())
	assert(g.engine.load_city(path).is_empty())
	assert(g.engine.districts()[0].name=="North Garden")
	assert(not g.engine.snapshot().district_outlines)
	g._prepare_city_view()
	g._set_district_outlines(true)
	g.map.update_view()
	assert(g.map.overlays.get_child_count()>=4)
	g.engine.set_policy("pedestrians",0)
	for x in range(5,12):
		assert(g.engine.edit_tile(7,Vector2i(x,20),0).is_empty())
	var directions:={}
	var positions:={}
	var minimum:=999
	var max_seen:=0
	for j in 160:
		assert(g.engine.advance(0,250).is_empty())
		var rows:PackedInt32Array=g.engine.render_tiles(Rect2i(0,0,50,50),false,0)
		var count:=0
		for i in range(0,rows.size(),8):
			if rows[i+7]!=6 or not (rows[i+6]&16):continue
			assert(rows[i]>=5 and rows[i]<=11 and rows[i+1]==20)
			directions[rows[i+3]]=true
			positions[Vector4i(rows[i],rows[i+1],rows[i+4],rows[i+5])]=true
			count+=1
		if max_seen>0: minimum=mini(minimum,count)
		max_seen=maxi(max_seen,count)
	print("street diagnostic ", max_seen," ",minimum," ",directions," ",positions.size())
	assert(max_seen>0 and minimum>0 and directions.has(0) and directions.has(2) and positions.size()>20,"Vehicles should keep moving and reverse on a dead-end road")
	# A demolished segment must not be traversed, nor crash an actor update.
	assert(g.engine.edit_tile(-1,Vector2i(8,20),0).is_empty())
	for j in 20:
		assert(g.engine.advance(0,250).is_empty())
		var rows:PackedInt32Array=g.engine.render_tiles(Rect2i(0,0,50,50),false,0)
		for i in range(0,rows.size(),8):
			if rows[i+7]==6 and rows[i+6]&16:
				assert(rows[i]!=8)
	await g._start_city("Water","Failed",g.engine.new_city.bind(0,100,false,false,452,0))
	g._set_speed(0)
	var shore_cells:=0
	var water_cells:=0
	var cells:PackedInt32Array=g.engine.scene_cells(Rect2i(0,0,100,100))
	for i in range(0,cells.size(),7):
		if cells[i+2]==21:
			water_cells+=1
			assert(cells[i+3] not in [43,44,45])
			if cells[i+5]>>8:shore_cells+=1
	assert(water_cells>0 and shore_cells>0)
	var boats:=0
	for j in 8:
		g.engine.advance(0,250)
		var rows:PackedInt32Array=g.engine.render_tiles(Rect2i(0,0,100,100),false,0)
		for i in range(0,rows.size(),8):
			if rows[i+7]==8:
				var idx:=(rows[i+1]*100+rows[i])*7
				assert(cells[idx+2]==21)
				boats+=1
	assert(boats>0,"Navigable water should contain cabin launches")
	for id in [17,79]:
		assert(g.map.models.get_mesh(id,0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=g.map.models.get_mesh(id,1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	assert(g.map.models.get_mesh(408,0).get_surface_count()==1)
	print("PASS original sidebar reports, finance pages, district naming/roundtrip/outlines, dead-end return and road edits, shore masks and boat placement")
	quit()
