extends SceneTree
func _initialize():
	run.call_deferred()
func click(p:Vector2):
	var mm=InputEventMouseMotion.new()
	mm.position=p
	root.push_input(mm,true)
	await process_frame
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
		await process_frame
	await process_frame
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var buttons:={}
	for btn in g.title.get_child(1).get_children():
		if btn is Button: buttons[btn.text]=btn
	for resolution in [Vector2i(960,640),Vector2i(1280,800),Vector2i(1920,1027)]:
		root.size=resolution
		await process_frame
		for k in ["New world","Load city","Settings","About / Credits"]:
			await click(buttons[k].get_global_rect().get_center())
			assert(is_instance_valid(g.modal),k)
			var d=g.modal.get_child(0)
			for id in d.fields:
				var rect:Rect2=d.fields[id].get_global_rect()
				assert(Rect2(Vector2.ZERO,resolution).encloses(rect),id)
				if d.fields[id] is Button and not d.fields[id].disabled:
					var mm=InputEventMouseMotion.new()
					mm.position=rect.get_center()
					root.push_input(mm,true)
					assert(root.gui_get_hovered_control()==d.fields[id],id)
			if k=="About / Credits":
				await click(d.fields.UpstreamCreditsButton.get_global_rect().get_center())
				assert(d.credits.text.contains("original project credits"))
			if k=="New world":
				await click(d.fields.File1.get_global_rect().get_center())
				assert(d.scenario==1 and d.fields.WithVillage.disabled)
				await click(d.fields.TemperateArea.get_global_rect().get_center())
				assert(d.land==2 and d.scenario==-1)
			await click(d.fields.BackButton.get_global_rect().get_center())
			assert(g.modal==null)
		print("PASS clicks ",resolution)
	await click(buttons["Continue city"].get_global_rect().get_center())
	while g.loading_city: await process_frame
	assert(g.active)
	g._set_speed(0)
	g.reference.toggle()
	await process_frame
	await process_frame
	assert(g.reference.visible and g.reference.count>0)
	print("Art comparison draw count ",g.reference.count)
	g.reference.toggle()
	assert(not g.reference.visible)
	for j in 10: g._map_mode(j)
	var cells=g.engine.scene_cells(Rect2i(0,0,g.stats.size,g.stats.size))
	for i in range(0,cells.size(),7):
		if cells[i+3]==14:
			var t=Vector2i(cells[i],cells[i+1])
			g._select(t)
			print("Forest ",g.engine.inspect_tile(t).inventory_lines)
			assert(g.inspector_panel.visible and not g.minimap.visible)
			g._cycle(1)
			g._turn(0)
			break
	g._back_to_title()
	await process_frame
	await click(buttons["Save city"].get_global_rect().get_center())
	assert(g.modal.get_child(0).page=="savegame")
	var d=g.modal.get_child(0)
	if OS.get_environment("CE_TEST_EMPTY_PROFILE")=="1" and not FileAccess.file_exists(d.path("File5")):
		await click(d.fields.File5.get_global_rect().get_center())
		d.fields.SaveName.text="Test village"
		await click(d.fields.SaveButton.get_global_rect().get_center())
		assert(g.modal==null)
		await click(buttons["Load city"].get_global_rect().get_center())
		d=g.modal.get_child(0)
		assert(d.fields.File5.text.contains("Test village"))
		await click(d.fields.File5.get_global_rect().get_center())
		await click(d.fields.LoadButton.get_global_rect().get_center())
		while g.loading_city: await process_frame
		assert(g.active)
		print("PASS save and load through slot six")
		g._back_to_title()
		await process_frame
	else: g._close_modal()
	await click(buttons["Continue city"].get_global_rect().get_center())
	assert(g.active)
	print("PASS Continue, overlay modes, Save screen and resume")
	g._back_to_title()
	await process_frame
	await click(buttons["New world"].get_global_rect().get_center())
	d=g.modal.get_child(0)
	await click(d.fields.File1.get_global_rect().get_center())
	await click(d.fields.StartButton.get_global_rect().get_center())
	while g.loading_city: await process_frame
	assert(g.active and g.stats.buildings>100)
	print("PASS New world to Good Times via clicks")

	quit()
