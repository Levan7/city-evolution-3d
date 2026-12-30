# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await g._start_city("Test","Error",g.engine.new_city.bind(4,50,false,false,452,0))
	g._set_speed(0)
	g.set_process(false)
	var e=g.engine
	var models=g.map.models
	var meshes:={}
	for id in g.catalogue:
		var vertices:PackedVector3Array=models.get_mesh(id).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert(vertices.size()>0)
		var key:=hash(vertices)
		assert(not meshes.has(key),"Repeated geometry for %s and %s"%[id,meshes.get(key)])
		meshes[key]=id
	assert(meshes.size()>=98)
	var stages:={}
	for stage in 6:
		var shape=models.get_mesh(25,stage).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		stages[hash(shape)]=stage
	assert(stages.size()==6)
	for id in [416,418,419,420]:
		assert(models.get_mesh(id,0).surface_get_arrays(0)[0]!=models.get_mesh(id,5).surface_get_arrays(0)[0])
	var p:=Vector2i(8,8)
	assert(e.edit_tile(25,p,0)=="")
	assert(e.inspect_tile(p).labor_used==0 and e.inspect_tile(p).completion==0)
	assert(e.scene_cells(Rect2i(p,Vector2i.ONE))[6]==0)
	g._select(p)
	assert(g.inspector.get_node("Construction").value==0)
	var path:=ProjectSettings.globalize_path("user://alpha97-test.scn.gz")
	assert(e.save_city(path)=="")
	var xml:=FileAccess.get_file_as_bytes(path).decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	# Set up a mid-build fixture with sufficient labor to cross the 40% mark.
	assert(xml.contains("<labor_consumed>0</labor_consumed>"))
	xml=xml.replace("<labor_consumed>0</labor_consumed>","<labor_consumed>139900</labor_consumed>").replace("<completion>0</completion>","<completion>39</completion>")
	xml=xml.replace("<labor>0</labor>","<labor>200</labor>")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(xml.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	assert(e.load_city(path)=="")
	assert(e.scene_cells(Rect2i(p,Vector2i.ONE))[6]==1)
	assert(e.advance(1,50)=="")
	assert(e.inspect_tile(p).labor_used==140000 and e.inspect_tile(p).building_now)
	assert(e.scene_cells(Rect2i(p,Vector2i.ONE))[6]==2)
	assert(e.advance(1,50)=="")
	assert(not e.inspect_tile(p).building_now)
	assert(e.save_city(path)=="" and e.load_city(path)=="")
	assert(e.inspect_tile(p).completion==40 and e.inspect_tile(p).labor_used==140000)
	xml=xml.replace("<labor_consumed>139900</labor_consumed>","<labor_consumed>349900</labor_consumed>").replace("<completion>39</completion>","<completion>99</completion>")
	file=FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(xml.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	assert(e.load_city(path)=="")
	assert(e.scene_cells(Rect2i(p,Vector2i.ONE))[6]==4)
	assert(e.advance(1,50)=="")
	var finished:PackedInt32Array=e.scene_cells(Rect2i(p,Vector2i.ONE))
	assert(finished[6]==5 and (finished[5]&64)==0 and e.inspect_tile(p).completion==100)
	DirAccess.remove_absolute(path)
	var market:=Vector2i(18,18)
	assert(e.edit_tile(6,market,0)=="")
	assert(g._market_at(market+Vector2i.ONE))
	var panel=g.civic.panel
	var toggle=panel.find_child("Receive1",true,false)
	assert(toggle!=null)
	var previous:bool=toggle.button_pressed
	toggle.button_pressed=not previous
	for button in panel.find_children("*","Button",true,false):
		if button.text=="Apply":button.pressed.emit()
	assert(not is_instance_valid(g.modal))
	assert(g._market_at(market))
	assert(g.civic.panel.find_child("Receive1",true,false).button_pressed!=previous)
	g._close_modal()
	g._open_mayor()
	var parent=g.modal
	var hall=g.civic.panel
	var drag:=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.relative=Vector2(8000,8000)
	hall.get_child(0).gui_input.emit(drag)
	assert(hall.position.x>0 and hall.get_global_rect().end.x<=parent.size.x+1)
	g._city_times()
	g._paper_archive()
	await process_frame
	assert(g.window_stack.size()==2 and g.modal.find_child("Contents",true,false)!=null)
	g._dismiss_window()
	g._dismiss_window()
	assert(g.modal==parent and g.civic.panel==hall)
	g._close_modal()
	g.announced_buildings.erase(25)
	g._refresh_catalogue(true)
	g._show_alerts(0.01)
	assert(g.modal.get_meta("heading")=="New Buildings and Tools")
	assert(g.recent_alerts[0].contains("Monument"))
	g._close_modal()
	assert(e.sidebar_report().balance==e.snapshot().money)
	print("PASS catalogue geometry, operating machinery, monument labor and reload, trade, windows, alerts and treasury")
	quit()
