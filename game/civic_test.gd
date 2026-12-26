extends SceneTree

func _initialize():
	run.call_deferred()

func press(panel:Control,caption:String):
	for b in panel.get_children():
		if b is Button and b.text.begins_with(caption):
			b.pressed.emit()
			return
	assert(false,"Missing button: "+caption)

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await g._open_scenario("good_times")
	g._set_speed(0)
	for viewport in [Vector2i(1920,1027),Vector2i(960,640)]:
		root.size=viewport
		await process_frame
		for tab in 5:
			g._open_mayor(tab)
			await process_frame
			assert(Rect2(Vector2.ZERO,viewport).encloses(g.civic.panel.get_global_rect()))
		for tab in 4:
			g._open_budget(tab)
			await process_frame
			assert(Rect2(Vector2.ZERO,viewport).encloses(g.civic.panel.get_global_rect()))
		g._open_transit()
		await process_frame
		assert(Rect2(Vector2.ZERO,viewport).encloses(g.civic.panel.get_global_rect()))
	g._open_budget(2)
	var snap:Dictionary=g.engine.snapshot()
	press(g.civic.panel,"Flu transmission")
	assert(g.engine.snapshot().flu!=snap.flu)
	press(g.civic.panel,"Flu transmission")
	assert(g.engine.snapshot().flu==snap.flu)
	g.engine.set_policy("reserve",50000)
	assert(g.engine.snapshot().reserve==50000)
	g.engine.set_policy("bank_rate",9)
	assert(g.engine.snapshot().bank_rate==9)
	g.engine.set_policy("goods_tax",3)
	assert(g.engine.snapshot().goods_tax==3)
	g.engine.set_policy("social",20)
	assert(g.engine.snapshot().social==20)
	g.engine.set_policy("fund_0",150)
	assert(g.engine.snapshot().funding[0]==150)
	g.engine.set_policy("airport_fare",7)
	assert(g.engine.snapshot().airport_fare==7)
	g._close_modal()
	var a:=Vector2i(5,5)
	var b:=Vector2i(8,9)
	var route:Array[Vector2i]=g._route_tiles(a,b,false)
	assert(route.size()==8 and route[0]==a and route[-1]==b)
	assert(route[3]==Vector2i(8,5))
	assert(g._route_tiles(a,b,true)[4]==Vector2i(5,9))
	assert(g._route_tiles(a,b,false,true).size()==20)
	g._set_tool(7)
	g.route_origin=a
	g.build_drag=true
	var before:Dictionary=g.engine.snapshot()
	g._update_route(b)
	assert(g.map.route_marker.visible and g.engine.snapshot().buildings==before.buildings and g.engine.snapshot().money==before.money)
	g._cancel_route()
	assert(not g.map.route_marker.visible)
	g._open_property()
	press(g.civic.panel,"Show property prices")
	assert(g.overlay_index==10 and g.map.property_view)
	for layer in range(1,7):
		g._analysis_layer(layer)
		assert(g.engine.analysis_overlay(layer).size()==g.stats.size*g.stats.size*4)
	g._map_mode(0)
	await g._start_city("Test","Failed",g.engine.new_city.bind(4,50,false,false,452,0))
	g._set_speed(0)
	g._set_tool(7)
	# The source's road drag skips blocked tiles and continues beyond them.
	assert(g.engine.edit_tile(4,Vector2i(7,5),0).is_empty())
	g.route_origin=Vector2i(4,5)
	g.route_y_first=false
	g.build_drag=true
	g._update_route(Vector2i(13,5))
	assert(g.engine.inspect_tile(Vector2i(4,5)).id!=7)
	g._commit_route(Vector2i(13,5))
	g._cancel_route()
	assert(g.engine.inspect_tile(Vector2i(4,5)).id==7 and g.engine.inspect_tile(Vector2i(13,5)).id==7)
	assert(g.engine.inspect_tile(Vector2i(7,5)).id==4)
	print("PASS civic windows, policies, property prices, route preview, cancellation and obstacle skipping")
	quit()
