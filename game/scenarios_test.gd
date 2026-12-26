extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for name in ["Beach","good_times","bad_times","extreme_arid","extreme_wetland","Rocket_98","Transport-Sandbox"]:
		await game._open_scenario(name)
		var engine=game.engine
		assert(game.active)
		var day:int=game.stats.day
		for i in 12:
			assert(engine.advance(4,60)=="")
		print("SCENARIO ",name," ",day," -> ",engine.snapshot().day," buildings ",engine.snapshot().buildings)
		game._open_advisors()
		game._close_modal()
		game._open_budget()
		game._close_modal()
		game._open_transit()
		game._close_modal()
		game._open_weather()
		game._close_modal()
		game.map.last_update=-1000
		game.map.update_view()
		await process_frame
	for size in [50,100,150,200,300,400]:
		await game._start_city("Generating","Failed",game.engine.new_city.bind(0,size,true,false,47,0))
		assert(game.stats.size==size)
		var m=game.map
		m.center_on(Vector2i(size-2,size-2))
		m.update_view()
		m.center_on(Vector2i(2,2))
		m.update_view()
		m.hide_buildings=true
		m.update_view()
		print("SIZE ",size," placed ",game.stats.buildings)
		await process_frame
	print("PASS scenarios and map sizes")
	quit()
