extends SceneTree
func _initialize():
	test.call_deferred()

func test():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await game._open_scenario("good_times")
	var map=game.map
	print("city ",game.stats.buildings," groups ",game.catalogue.size())
	map.center_on(Vector2i(79,55))
	map.update_view()
	print("chunks ",map.chunks.size()," models ",map.models.cache.size())
	var target=map.center_tile()
	for i in 24:
		map.orbit(Vector2(60,1))
		var p=map.ground(root.get_visible_rect().size/2)
		assert(p!=null and p.distance_to(map.focus)<0.02)
	assert(map.center_tile()==target)
	map.projection()
	map.zoom_by(1.3,false)
	map.toggle_fly()
	var start=map.camera.position
	map.move_camera(Vector2(0,-1),-1,0.2)
	assert(map.camera.position.distance_to(start)>0.5)
	map.toggle_fly()
	for cat in game.TOOLS:
		game._open_build_group(cat)
	game._open_advisors()
	game._close_modal()
	for group in game.catalogue:
		assert(map.models.get_mesh(group).get_surface_count()==1)
	game._save_city("user://test.scn.gz")
	await game._load_city("user://test.scn.gz")
	print("restored ",game.stats.buildings)
	await game._start_city("Test","Error",game.engine.new_city.bind(4,50,false,false,452,0))
	var built:=0
	for id in [4,7,106,107,101,11,22]:
		var tile:=Vector2i(3+built*5,5)
		var msg:String=game.engine.edit_tile(id,tile,0)
		if msg.is_empty():
			built+=1
			print("added ",id," ",game.engine.inspect_tile(tile).name)
		else: print("build rule ",id," ",msg)
	assert(built>0)
	map.update_view()
	for i in 20:
		await process_frame
	print("PASS city creation, building, camera, save, reload, catalogue geometry")
	quit()
