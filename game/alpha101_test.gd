# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func lamps(mesh:ArrayMesh)->bool:
	for uv:Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
		if is_equal_approx(uv.y,0.58):return true
	return false

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio_available=false
	await process_frame
	await g._start_city("Test","Error",g.engine.load_city.bind(ProjectSettings.globalize_path("res://assets/opening/Rocket_98.scn.gz")))
	g._set_speed(0)
	g.set_process(false)
	var e=g.engine
	var p:=Vector2i(78,37)
	var port:Dictionary=e.inspect_tile(p)
	assert(port.id==17 and port.has("port_labor") and port.port_labor_needed==100)
	assert(g._market_at(p+Vector2i.ONE))
	assert(str(g.modal.get_meta("heading")).begins_with("Port trade"))
	g._close_modal()
	assert(g._alert_locations("Theft in Test (4, 55): 5 goods stolen.")==[Vector2i(4,55)])
	g._queue_alert("Police solved a theft in Test (4, 51): 5 goods recovered.")
	g._alert_log()
	var found:=false
	for b in g.modal.find_children("*","Button",true,false):
		if b.text.contains("(4, 51)"):
			found=true
			b.pressed.emit()
			break
	assert(found and g.selected==e.inspect_tile(Vector2i(4,51)).anchor)
	assert(e.coverage(75,Vector2i(10,10),false).is_empty())
	assert(e.coverage(19,Vector2i(10,10),false).is_empty())
	var m=g.map.models
	for id in [300,302,305,307,303,314,315,316,318,319,321]:
		assert(lamps(m.get_mesh(id)),str(id)+" missing night lamps")
	assert(m.get_mesh(421,2).surface_get_arrays(0)[0]!=m.get_mesh(421,8).surface_get_arrays(0)[0])
	assert(m.get_mesh(422,2).surface_get_arrays(0)[0]!=m.get_mesh(422,6).surface_get_arrays(0)[0])
	assert(m.get_mesh(75,0).surface_get_arrays(0)[0]!=m.get_mesh(75,5).surface_get_arrays(0)[0])
	var s:Dictionary=e.snapshot()
	assert(s.has("road_upkeep") and s.has("rail_upkeep") and s.has("capital_ytd"))
	# Reproduce the reported bug using actual simulation data, not synthetic flags.
	# An unoccupied, isolated house must retain its power warning.
	assert(e.new_city(4,50,false,false,452,0).is_empty())
	var homes:=[Vector2i(8,8),Vector2i(19,8),Vector2i(30,8)]
	for tile:Vector2i in homes:
		assert(e.edit_tile(37,tile,0).is_empty())
	for days in [0,1,10,30]:
		assert(e.advance(days,50).is_empty())
		for tile:Vector2i in homes:
			var info:Dictionary=e.inspect_tile(tile)
			var cell:PackedInt32Array=e.scene_cells(Rect2i(tile,Vector2i.ONE))
			assert(not info.powered and info.power_stock==0)
			assert(info.power_needed>0 and "No electricity delivered" in info.notes)
			assert((cell[5]&8192)!=0)
			assert(bool(cell[5]&16384)==(info.residents==0) and bool(cell[5]&4096)==(info.residents>0))
			if days==0:assert(info.residents==0)
	# The explicit warning flag must survive the serialization round trip.
	var path:=ProjectSettings.globalize_path("user://alpha101-power-test.scn.gz")
	assert(e.save_city(path).is_empty() and e.load_city(path).is_empty())
	g.map.clear_chunks()
	for tile:Vector2i in homes:g.map.refresh_chunk(tile/g.map.CHUNK)
	g.map._update_power_badges(Rect2i(0,0,50,50))
	var visible_badges:int=0
	for badge:Sprite3D in g.map.power_badges:
		if badge.visible:visible_badges+=1
	assert(visible_badges==3)
	# Vacancy and power are separate instance fields (occupied homes can
	# have candlelight without an electric supply).
	var rows:Dictionary={}
	g.map.batch(rows,37,0,Vector3.ZERO,3,false,0,true)
	assert(rows[Vector2i(37,0)][0][1]==false and rows[Vector2i(37,0)][0][3]==true)
	# Give only the first home a controlled stored supply in a test fixture.
	# After the actual daily consumption routine runs, only its badge clears.
	var xml:=FileAccess.get_file_as_bytes(path).decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var marker:=RegEx.new()
	marker.compile('<Construction[^>]*group="37"[^>]*map-x="8"[^>]*map-y="8"[^>]*>[\\s\\S]*?</Construction>')
	var match_home:=marker.search(xml)
	assert(match_home!=null)
	var record:=match_home.get_string()
	assert(record.contains("<lovolt>0</lovolt>"))
	xml=xml.substr(0,match_home.get_start())+record.replace("<lovolt>0</lovolt>","<lovolt>1000</lovolt>")+xml.substr(match_home.get_end())
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(xml.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	assert(e.load_city(path).is_empty())
	assert(e.advance(1,50).is_empty())
	var supplied:Dictionary=e.inspect_tile(homes[0])
	assert(supplied.powered and supplied.power_stock<1000 and supplied.power_stock>=0)
	assert((e.scene_cells(Rect2i(homes[0],Vector2i.ONE))[5]&8192)==0)
	for tile:Vector2i in homes.slice(1):
		assert(not e.inspect_tile(tile).powered and (e.scene_cells(Rect2i(tile,Vector2i.ONE))[5]&8192)!=0)
	g.map.clear_chunks()
	for tile:Vector2i in homes:g.map.refresh_chunk(tile/g.map.CHUNK)
	g.map._update_power_badges(Rect2i(0,0,50,50))
	visible_badges=0
	for badge:Sprite3D in g.map.power_badges:
		if badge.visible:visible_badges+=1
	assert(visible_badges==2)
	DirAccess.remove_absolute(path)
	g.map.clear_chunks()
	print("PASS vacant houses stay unpowered and marked, including save/load; actual daily power consumption clears only the supplied house warning")
	print("PASS port double click, incident navigation, park coverage, vehicle lights, school and protest animation geometry, upkeep details and power badges")
	g.queue_free()
	await process_frame
	quit()
