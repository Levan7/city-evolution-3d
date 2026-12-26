extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await g._open_scenario("good_times")
	g._set_speed(0)
	for viewport in [Vector2i(1920,1027),Vector2i(1280,720),Vector2i(960,640)]:
		root.size=viewport
		await process_frame
		g.map.center_world()
		await process_frame
		var cam=g.map.camera
		var origin=g.map.focus
		var tile=cam.unproject_position(origin+Vector3(1,0,-1))-cam.unproject_position(origin)
		var depth=cam.unproject_position(origin+Vector3(1,0,1))-cam.unproject_position(origin)
		print("View ",root.size," tile ",tile," ",depth," map ",g.minimap.get_global_rect()," tools ",g.category_buttons["Tools"].get_global_rect())
		assert(abs(tile.x-128)<0.1 and abs(depth.y-64)<0.1)
		assert(g.minimap.global_position.x==viewport.x-264)
		for cat in g.TOOLS:
			var btn=g.category_buttons[cat]
			assert(btn.get_child(0).texture and btn.size==Vector2(54,43))
			btn.pressed.emit()
			for id in g.TOOLS[cat]:
				var key=g.build_buttons[id]
				assert(key.size==Vector2(88,76) and key.get_child(-1).texture)
				assert(id<=0 or g.catalogue.has(id))
				assert(g.build_panel.get_global_rect().encloses(key.get_global_rect()))
		g.build_buttons[107].pressed.emit()
		assert(g.current_tool==107)
		for tab in g.tabs: tab.pressed.emit()
		g._height()
		g._district_overlay()
		g._hide_high()
		g._turn(0)
		for child in g.hud.get_children():
			assert(Rect2(Vector2.ZERO,viewport).encloses(child.get_global_rect()))
	for id in g.catalogue:
		if not g.ICONS.has(id): print("Extra ",id," ",g.catalogue[id].name)
	print("PASS HUD")
	quit()
