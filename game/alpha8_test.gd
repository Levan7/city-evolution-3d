extends SceneTree
func _initialize():
	run.call_deferred()

func check_rail_routes(g):
	# Use the bundled, staffed transport scenario, changing only technology
	# in a temporary fixture to check the real route-to-actor bridge.
	var compressed:=FileAccess.get_file_as_bytes("res://assets/opening/Transport-Sandbox.scn.gz")
	var xml:=compressed.decompress_dynamic(16000000,FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	assert(xml.contains("<tech_level>1000000</tech_level>"))
	var path:=ProjectSettings.globalize_path("user://alpha8-rail-test.scn.gz")
	for tech in [100000,300000,500000,1000000]:
		var edited:=xml.replace("<tech_level>1000000</tech_level>","<tech_level>%d</tech_level>"%tech)
		var file:=FileAccess.open(path,FileAccess.WRITE)
		assert(file!=null)
		file.store_buffer(edited.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
		file.close()
		assert(g.engine.load_city(path).is_empty())
		assert(g.engine.advance(1,250).is_empty())
		g.engine.set_policy("refresh_transit",0)
		var records:PackedInt32Array=g.engine.render_tiles(Rect2i(0,0,100,100),false,0)
		var names:Dictionary={}
		for j in range(0,records.size(),8):
			if records[j+6]&512 and not records[j+6]&1024:
				var name:String=g.art.resources[records[j+2]]
				names[name]=names.get(name,0)+1
		if tech==100000: assert(names.has("Actor/steam") and names.has("Actor/rail-coach"),str(names))
		elif tech==300000: assert(names.has("Actor/late-steam") and names.has("Actor/rail-coach"),str(names))
		else: assert(names.has("Actor/modern-coach"),str(names))
		print("PASS actual rail route and coaches at technology ",tech/10000," percent: ",names)
	DirAccess.remove_absolute(path)

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._desktop("newgame")
	var screen=g.modal.get_child(0)
	screen.act("RiverDelta")
	screen.size_index=1
	screen.fields.WithVillage.button_pressed=true
	screen.fields.WithoutTrees.button_pressed=false
	screen.fields.WorldSeedInput.text="4137"
	screen.act("StartButton")
	while g.loading_city: await process_frame
	g._set_speed(0)
	assert(g.active and g.stats.size==100)
	assert(g.stats.money==100000 and g.stats.buildings>0)
	var ids:Dictionary={}
	for row in g.engine.catalogue(): ids[row.id]=row
	var total:=0
	for category in g.TOOLS:
		for id in g.TOOLS[category]:
			total+=1
			assert(g.ICONS.has(id),"Missing icon for %s"%id)
			if id>0:
				assert(ids.has(id),"Missing native group %s"%id)
				assert(ids[id].size>0 and ids[id].cost>=0 and ids[id].has("tech"))
	assert(total==104)
	print("PASS all 104 tool entries; native group metadata for each construction tool")
	for i in range(11,30):
		assert(g.engine.map_overlay(i).size()==100*100*3)
	var before_revision:int=g.engine.map_revision()
	assert(g.engine.map_revision()==before_revision)
	g._commodity_map()
	assert(g.overlay_index==11)
	g._commodity_map()
	assert(g.overlay_index==12)
	for id in range(316,322):
		assert(g.map.models.get_mesh(id,0).get_aabb().size.x>0.5)
	g.map.distance=180
	g.map._sync()
	g.map.update_view()
	assert(g.map.distant_overview)
	g.map.distance=19
	g.map._sync()
	g.map.update_view()
	assert(not g.map.distant_overview and not g.map.chunks.is_empty())
	print("PASS commodity maps, rail geometry and camera overview switching")
	var save:=ProjectSettings.globalize_path("user://preview39-alpha8-test.scn.gz")
	assert(g.engine.save_city(save).is_empty())
	assert(g.engine.load_city(save).is_empty())
	assert(g.engine.snapshot().money==100000)
	assert(g.engine.new_city(4,100,false,true,4137,0).is_empty())
	assert(g.engine.snapshot().money==200000)
	var empty_revision:int=g.engine.map_revision()
	assert(g.engine.edit_tile(7,Vector2i(10,10),0).is_empty())
	assert(g.engine.map_revision()>empty_revision)
	assert(g.engine.map_revision()==g.engine.map_revision())
	var limiter_found:=false
	for i in AudioServer.get_bus_effect_count(0):
		var effect:=AudioServer.get_bus_effect(0,i)
		if effect is AudioEffectHardLimiter:
			assert(effect.ceiling_db<=-0.5)
			limiter_found=true
	assert(limiter_found)
	print("PASS normal-map cache invalidation and audio peak ceiling configuration")
	DirAccess.remove_absolute(save)
	g._desktop("newgame")
	screen=g.modal.get_child(0)
	assert(screen.world_seed==4137 and screen.size_index==1 and screen.fields.WithVillage.button_pressed)
	print("PASS Preview39 starter reserve, empty-world cash, save/load and world preferences")
	check_rail_routes(g)
	g.queue_free()
	await process_frame
	quit()
