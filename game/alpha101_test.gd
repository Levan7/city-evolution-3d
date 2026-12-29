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
	# Exercise the warning badge pool on one synthetic occupied home without power.
	g.map.clear_chunks()
	g.map.chunks[Vector2i.ZERO]={"data":PackedInt32Array([10,10,0,4,2,4096,0]),"node":Node3D.new()}
	g.map._update_power_badges(Rect2i(0,0,20,20))
	assert(g.map.power_badges.size()>=1 and g.map.power_badges[0].visible)
	g.map.chunks[Vector2i.ZERO].data[5]=4097
	g.map._update_power_badges(Rect2i(0,0,20,20))
	assert(not g.map.power_badges[0].visible)
	g.map.chunks[Vector2i.ZERO].data[5]=8192
	g.map._update_power_badges(Rect2i(0,0,20,20))
	assert(g.map.power_badges[0].visible)
	g.map.clear_chunks()
	print("PASS port double click, incident navigation, park coverage, vehicle lights, school and protest animation geometry, upkeep details and power badges")
	g.queue_free()
	await process_frame
	quit()
