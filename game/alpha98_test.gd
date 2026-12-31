# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func panes(mesh:ArrayMesh)->int:
	var count:=0
	for uv:Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
		if uv.y>0.49 and uv.y<0.53:count+=1
	return count

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await g._start_city("Test","Error",g.engine.new_city.bind(4,50,false,false,452,0))
	g._set_speed(0)
	g.set_process(false)
	var models=g.map.models
	for id in [4,5,14,15,26,27,29,51,56,62,63,64,65,66,67,68,69,71,72,73,76,79,86,91,92,98,100,101,102,103,104,105,106,107,108,109,110]:
		assert(panes(models.get_mesh(id))>0,"Missing architectural windows: "+str(id))
	for id in [0,7,11,42,43,44,45,82,85,300,314]:
		assert(panes(models.get_mesh(id))==0,"Non-building glass tagged as window: "+str(id))
	for id in g.catalogue:
		if panes(models.get_mesh(id))==0:print("No pane: ",id," ",g.catalogue[id].name)
	assert(is_equal_approx(g.catalogue[63].tech,0.5))
	assert(is_equal_approx(g.catalogue[30].tech,1.0))
	assert(not g.stats.police_available)
	g.modal_alerts.clear()
	g.announced_buildings.erase(25)
	g._refresh_catalogue(true)
	assert(g.modal_alerts.size()==1)
	g._open_mayor()
	g._show_alerts(1.0)
	assert(g.modal_alerts.size()==1,"Alert must not replace open City Hall")
	g._close_modal()
	g.tick_accumulator=5
	g._show_alerts(1.0)
	assert(g.modal.get_meta("heading")=="New Buildings and Tools")
	assert(g.tick_accumulator==0.0)
	var notification:Control=g.modal.get_node("Notification")
	assert(not notification.visible,"First notification must be assembled before reveal")
	await process_frame
	await process_frame
	assert(notification.visible and notification.clip_contents)
	assert(notification.position.x>=0 and notification.position.y>=0)
	assert((notification.position+notification.size*notification.scale).x<=g.modal.size.x+1)
	assert((notification.position+notification.size*notification.scale).y<=g.modal.size.y+1)

	var before:int=g.engine.snapshot().day
	g._set_speed(2)
	g.tick_accumulator=10.0
	g._process(0.1)
	assert(g.engine.snapshot().day==before,"Time advanced behind an acknowledgment dialog")
	g.tick_accumulator=0
	g._set_speed(0)
	g._queue_modal_alert({"title":"Corruption scandal","text":"Example notice","icon":"warning"})
	g._show_alerts(60.0)
	assert(g.modal.get_meta("heading")=="New Buildings and Tools")
	g._close_modal()
	g._show_alerts(1.0)
	assert(g.modal.get_meta("heading")=="Corruption scandal")
	g._close_modal()
	g._refresh_catalogue(true)
	assert(g.modal_alerts.is_empty(),"Duplicate unlock notice")
	assert(ResourceLoader.exists("res://assets/io.github.lincity_ng.lincity-ng_2x.png"))
	assert(FileAccess.file_exists("res://assets/city-evolution.ico"))
	for samples in g.inspection_sounds.values():
		for sample in samples:
			assert(ResourceLoader.exists("res://assets/sounds/"+sample), "Missing inspection sound: "+sample)
	assert(g._inspection_sample({"base_resource":"GothicCityHall"})=="MarketMed1.wav")
	assert(g._inspection_sample({"base_resource":"UnlistedBuilding"})=="Click.wav")
	assert(g.engine.edit_tile(6,Vector2i(15,15),0)=="")
	var market:Dictionary=g.engine.inspect_tile(Vector2i(15,15))
	assert(market.has("sound_resource") and market.has("base_resource"))
	assert(g._inspection_sample(market)!="Click.wav")
	g.last_church_bell=-1800
	assert(g._inspection_sample({"id":62})=="ChurchBell.wav")
	g.last_church_bell=Time.get_ticks_msec()
	assert(g._inspection_sample({"id":62})=="Click.wav")
	print("PASS window material coverage, unlock thresholds, acknowledged alert queue, inspection sounds and game icon")
	quit()
