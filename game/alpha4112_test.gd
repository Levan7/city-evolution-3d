# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio_available=false
	await process_frame
	g._open_options()
	assert(is_instance_valid(g.modal))
	g._open_graphics()
	assert(g.modal.get_meta("heading")=="Graphics quality")
	g._set_graphics_preset(0)
	assert(not g.map.sun.shadow_enabled and g.map.terrain_detail==0 and g.weather_layer.detail==0)
	g._set_graphics_preset(3)
	assert(g.map.sun.shadow_enabled and g.map.water_detail==3 and root.msaa_3d==Viewport.MSAA_4X)
	g._set_graphics_preset(2)
	assert(g.config.get_value("video","graphics_preset")==2)
	g._close_modal()
	await g._start_city("Test","Error",g.engine.new_city_relief.bind(0,50,true,false,3599589605,0,1,false))
	g._set_speed(0)
	g.set_process(false)
	# First non-blocking alert: inspect the very first synchronous layout,
	# then the next frames, rather than checking only the settled container.
	g._close_modal()
	g.alerts.clear()
	g.modal_alerts.clear()
	g.alert_seconds=0
	if is_instance_valid(g.banner):
		g.banner.free()
		g.banner=null
	assert(not is_instance_valid(g.banner))
	g._queue_alert("Mayor proposes five-year plan 1: Basic utilities. Open City Hall > Plan to decide.")
	g._show_alerts(0.016)
	assert(g.banner.visible and g.banner.size.y<130 and g.banner.size.x>=300)
	assert(g.banner_text.size.x>=80 and g.banner_close.position.x<g.banner.size.x)
	await process_frame
	await process_frame
	assert(g.banner.size.y<130,"First alert stretched after layout")
	g._dismiss_alert()
	g._queue_alert("A second notification with a short message.")
	g._show_alerts(0.016)
	assert(g.banner.visible and g.banner.size.y<130)
	g._dismiss_alert()
	var e=g.engine
	assert(g.TOOLS.Tools.has(-10) and not g.TOOLS.Land.has(-10))
	assert(e.freight_report().day<0,"Telemetry must not invent a day's results")
	g._open_freight()
	assert(g.modal.get_meta("heading")=="Goods & freight")
	g._close_modal()
	assert(e.advance(1,0).is_empty())
	var freight:Dictionary=e.freight_report()
	assert(freight.day>=0 and freight.rows.size()>0)
	for row in freight.rows:
		assert(row.used<=row.capacity and row.cart>=0 and row.route>=0)
	g._open_freight()
	g._close_modal()
	var site:=Vector2i(-1,-1)
	var cost:=0
	var money:int=e.snapshot().money
	for y in range(3,47):
		for x in range(3,47):
			var p:=Vector2i(x,y)
			var plan:Dictionary=e.terrain_brush(-10,p,3,false)
			if plan.error.is_empty():
				site=p
				cost=plan.cost
				break
		if site.x>=0:break
	assert(site.x>=0 and cost==9*50 and e.snapshot().money==money)
	g._set_tool(-10)
	g.brush_index=1
	g.map.footprint=3
	g._preview_brush(site)
	assert(g.map.can_place)
	var terrain_before:int=e.inspect_tile(site).relief
	var result:Dictionary=e.terrain_brush(-10,site,3,true)
	assert(result.error.is_empty() and e.snapshot().money==money-cost)
	assert(e.inspect_tile(site).relief==terrain_before+1)
	var blocked:Dictionary=e.terrain_brush(-10,Vector2i(1,1),9,true)
	assert(not blocked.error.is_empty() and e.snapshot().money==money-cost)
	var folder:="user://alpha4112-ტესტი"
	DirAccess.make_dir_recursive_absolute(folder)
	var slot:=folder+"/ქალაქი.scn.gz"
	var full:=ProjectSettings.globalize_path(slot)
	assert(e.save_city(full).is_empty())
	var saved:PackedByteArray=FileAccess.get_file_as_bytes(slot)
	assert(saved.size()>100)
	assert(e.advance(1,0).is_empty())
	var saved_time:int=e.snapshot().day
	assert(e.save_city(full).is_empty(),"Unicode overwrite failed")
	assert(e.load_city(full).is_empty() and e.snapshot().day==saved_time)
	assert(e.freight_report().day<0,"Freight report is transient")
	var corrupted:=folder+"/partial.scn.gz"
	var file:=FileAccess.open(corrupted,FileAccess.WRITE)
	file.store_buffer(saved.slice(0,saved.size()/2))
	file.close()
	assert(not e.load_city(ProjectSettings.globalize_path(corrupted)).is_empty(),"Truncated save unexpectedly loaded")
	assert(e.snapshot().day==saved_time,"Failed load replaced the active city")
	assert(e.load_city(full).is_empty(),"Valid slot was damaged")
	DirAccess.remove_absolute(slot)
	DirAccess.remove_absolute(corrupted)
	DirAccess.remove_absolute(folder)
	print("PASS First alert bounds, advanced graphics, terrain brush, native freight report, Unicode overwrite and rejected partial save")
	g.queue_free()
	await process_frame
	quit()
