extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await g._open_scenario("good_times")
	g._set_speed(0)
	g._open_property()
	g._property_sites()
	g._open_goals()
	g._city_times()
	g._paper_archive()
	g._close_modal()
	assert(g.engine.property_sites().size()>0)
	var found_market:=false
	var market:=Vector2i.ZERO
	var cells:PackedInt32Array=g.engine.scene_cells(Rect2i(0,0,g.stats.size,g.stats.size))
	for i in range(0,cells.size(),7):
		if cells[i+3]==6:
			market=Vector2i(cells[i],cells[i+1])
			found_market=true
			break
	assert(found_market)
	g._open_market_trade(market)
	g._close_modal()
	var stock:Array=g.engine.inspect_tile(market).stock
	assert(stock.size()>0 and stock[0].has("buy"))
	var first:Dictionary=stock[0]
	assert(g.engine.market_trade(market,first.id,true,not first.buy))
	assert(g.engine.inspect_tile(market).stock[0].buy!=first.buy)
	assert(g.engine.market_trade(market,first.id,true,first.buy))
	print("PASS property, City Times, goals, market trade")
	await g._start_city("Test","Failed",g.engine.new_city.bind(2,50,true,false,473,0))
	g._set_speed(0)
	var snap:Dictionary=g.engine.snapshot()
	assert(snap.tech<10.0)
	# The first scene refresh spawns street travelers; advance visual time only.
	var seen:Dictionary={}
	var horse_positions:Dictionary={}
	for j in 28:
		assert(g.engine.advance(0,250)=="")
		var rows:PackedInt32Array=g.engine.render_tiles(Rect2i(0,0,50,50),false,0)
		for i in range(0,rows.size(),8):
			var idx:=rows[i+2]
			if idx<0 or idx>=g.art.resources.size():continue
			var kind:String=g.art.resources[idx]
			if rows[i+7]==6 or kind=="HorseTraffic" or kind=="Bluecar":
				seen[kind]=true
				if kind in ["Actor/horse-walk","Actor/carriage"] and rows[i+7]==6:
					horse_positions[Vector4i(rows[i],rows[i+1],rows[i+4],rows[i+5])]=true
	assert(horse_positions.size()>4,"Street horses must actually travel, not just change gait")
	assert(not seen.has("Actor/car") and not seen.has("Bluecar"))
	assert(seen.has("Actor/horse-walk") or seen.has("Actor/carriage") or seen.has("HorseTraffic"))
	assert(g.map.ACTOR_MODELS["Actor/horse-walk"]!=g.map.ACTOR_MODELS["Actor/car"])
	var m=g.map.models
	assert(m.get_mesh(304,0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=m.get_mesh(304,2).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	assert(m.get_mesh(49,0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=m.get_mesh(49,2).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	print("PASS early-era horses, carriage and animated horse/turbine geometry, actual assets ",seen)
	var weather=g.weather_layer
	weather.observe_calendar({"year":2027,"month":1,"day":1,"hour":0,"minute":0,"second":0})
	assert(weather.firework_ms<0)
	weather.observe_calendar({"year":2027,"month":12,"day":31,"hour":23,"minute":59,"second":55})
	weather.observe_calendar({"year":2028,"month":1,"day":1,"hour":0,"minute":0,"second":1})
	assert(weather.firework_ms==0)
	weather.holiday_tick(24.01)
	assert(weather.firework_ms<0)
	print("PASS holiday clock")
	quit()
