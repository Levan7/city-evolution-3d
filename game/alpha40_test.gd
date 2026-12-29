# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func press(panel:Control,caption:String):
	for b in panel.get_children():
		if b is Button and b.text==caption:
			b.pressed.emit()
			return
	assert(false,"Missing City Outlook button "+caption)

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	# The screenshot runner uses a dummy audio driver. Disable playback before
	# deferred startup so music and inspection sounds cannot outlive this scene.
	g.audio_available=false
	await process_frame
	await g._start_city("Test","Error",g.engine.new_city.bind(4,50,false,false,452,0))
	g._set_speed(0)
	g.set_process(false)
	var e=g.engine
	g._open_build_group("Civic")
	var browser:=preload("res://scripts/help.gd").new()
	root.add_child(browser)
	var shapes:={}
	for id in [111,112,113]:
		assert(g.build_buttons.has(id) and g.catalogue[id].art>=0)
		assert(ResourceLoader.exists("res://assets/"+g.ICONS[id]))
		assert(FileAccess.file_exists("res://assets/help/"+g.TOPICS[id]+".xml"))
		browser.show_topic(g.TOPICS[id])
		assert(browser.article.text.contains(g.catalogue[id].name))
		assert(browser.article.text.contains(g.ICONS[id]))
		var mesh:ArrayMesh=g.map.models.get_mesh(id)
		var count:=mesh.surface_get_array_len(0)
		assert(count>300 and not shapes.has(count))
		shapes[count]=id
		var pane:=false
		for uv:Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
			if uv.y>0.49 and uv.y<0.53:pane=true
		assert(pane)
	browser.queue_free()
	g.build_panel.hide()
	g.civic.hall(4)
	var calendar:String=e.snapshot().season
	var clock:int=e.snapshot().season_clock
	for choice in ["Spring","Summer","Autumn","Winter","Quick","Auto","Autumn"]:
		press(g.civic.panel,choice)
		var state:Dictionary=e.snapshot()
		var expected:int=["Winter","Spring","Summer","Autumn","Quick","Auto"].find(choice)
		if choice=="Auto":expected=-1
		assert(state.season_choice==expected and state.season==calendar)
		if state.holiday:assert(state.display_season==0 and state.weather==4)
		elif expected in [0,1,2,3]:assert(state.display_season==expected)
	g._close_modal()
	assert(int(g.map.models.mat.get_shader_parameter("visual_season"))==g.stats.display_season)
	var path:=ProjectSettings.globalize_path("user://preview40-check.scn.gz")
	assert(e.save_city(path).is_empty())
	# Give the test city enough technology to check actual placement.
	var xml:=FileAccess.get_file_as_bytes(path).decompress_dynamic(16000000,FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	xml=xml.replace("<tech_level>0</tech_level>","<tech_level>1000000</tech_level>")
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(xml.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	assert(e.load_city(path).is_empty())
	DirAccess.remove_absolute(path)
	assert(e.snapshot().season_choice==3 and e.snapshot().season_clock==clock)
	e.set_policy("season_choice",-1)
	g._process(0.1)
	assert(e.snapshot().season_clock==clock)
	for id in [111,112,113]:
		var origin:=Vector2i(10+(id-111)*7,15)
		var error:String=e.edit_tile(id,origin,0)
		assert(error.is_empty(),error)
		assert(e.inspect_tile(origin).id==id)
		g._focus_advice(origin+Vector2i.ONE)
		assert(g.selected==origin and g.current_tool==g.QUERY)
		assert(g.location_marker.visible and g.location_marker.parcel.size.x==g.catalogue[id].size)
		g.map.center_on(origin+Vector2i(3,3))
		assert(g.location_marker.visible)
	if DisplayServer.get_name()!="headless":
		g.map.distance=23.0
		g.map.center_on(Vector2i(18,16))
		g.map.snow=0.0
		g.map.weather=0
		g.map.darkness=0.0
		g.map.festive=false
		g.map.models.mat.set_shader_parameter("visual_season",2)
		g.map.advance_atmosphere(0,true)
		g.map.mark_dirty()
		g.map.update_view()
		g.weather_layer.hide()
		await capture("tourism")
		g.civic.hall(4)
		await capture("outlook")
		g._close_modal()
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	g._unhandled_input(click)
	assert(not g.location_marker.visible)
	assert(g.startup_audio.is_empty() and not g.music.playing and not g.sound.playing and not g.rain.playing)
	print("PASS Preview 40 tourism venues, City Outlook, saved seasons and linked locations")
	g.queue_free()
	await process_frame
	quit()

func capture(scene:String):
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	assert(not img.is_empty())
	var path:=OS.get_environment("CE_VISUAL_OUTPUT")
	if path!="":assert(img.save_png(path+"-"+scene+".png")==OK)
