# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio_available=false
	await process_frame
	var alpha_suffix="3D Alpha "+str(ProjectSettings.get_setting("application/config/version")).get_slice("godot3d.",1)
	assert(g.title.find_children("*","Label",true,false).any(func(label):return label.text.ends_with(alpha_suffix)))
	g._open_options()
	assert(is_instance_valid(g.modal))
	g._open_graphics()
	assert(g.modal.get_meta("heading")=="Graphics quality")
	var legacy:=ConfigFile.new()
	legacy.set_value("video","actor_detail",0)
	legacy.set_value("video","building_animations",false)
	g._load_animation_preferences(legacy)
	assert(not g.disable_animations and g.actor_detail==2)
	g._set_graphics_preset(0)
	assert(not g.disable_animations and not g.map.animations_disabled and g.map.actor_detail==2)
	assert(not g.map.sun.shadow_enabled and g.map.terrain_detail==0 and g.weather_layer.detail==0)
	g._set_graphics_preset(1)
	assert(not g.disable_animations and g.map.actor_detail==2)
	g._set_graphics_preset(3)
	assert(g.map.sun.shadow_enabled and g.map.water_detail==3 and root.msaa_3d==Viewport.MSAA_4X)
	g.disable_animations=true
	g._set_graphics_preset(2)
	assert(g.map.animations_disabled and g.weather_layer.animations_disabled)
	assert(g.config.get_value("video","disable_animations"))
	g._load_animation_preferences(g.config)
	assert(g.disable_animations)
	g.disable_animations=false
	g._apply_graphics()
	assert(not g.map.animations_disabled and not g.weather_layer.animations_disabled)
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
	# Build a deterministic early-era street so both walkers and horse
	# vehicles appear. Test actual mesh frame changes AND road movement
	# while the season clock is paused, even under Performance.
	await g._start_city("Animation test","Error",e.new_city.bind(4,50,false,false,452,0))
	g._set_speed(0)
	g.set_process(false)
	g._set_graphics_preset(0)
	e.set_policy("pedestrians",1)
	e.set_policy("traffic",1)
	for x in range(5,40):
		assert(e.edit_tile(7,Vector2i(x,20),0).is_empty())
	var m=g.map
	var region:=Rect2i(0,0,50,50)
	var poses:Dictionary={301:{},304:{},305:{},308:{}}
	var places:Dictionary={301:{},304:{},305:{},308:{}}
	var start_day:int=e.snapshot().day
	var season_clock:int=e.snapshot().time
	# Simulate the same save/reopen path used by an in-game API restart.
	var resume_speed:=2
	g._set_speed(resume_speed)
	assert(g._save_city(g.RenderSettings.RESUME))
	g.renderer_handoff=g.RenderSettings.handoff(g.RenderSettings.launch_args(g.RenderSettings.VULKAN,"12-34",true,false,"","headless",resume_speed,true))
	await g._restore_renderer_city()
	assert(g.city_open and g.speed==0 and not g.map.animations_disabled)
	g._complete_renderer_resume()
	assert(g.speed==resume_speed and e.snapshot().traffic)
	DirAccess.remove_absolute(g.RenderSettings.RESUME)
	g._set_speed(0)
	g.set_process(false)
	start_day=e.snapshot().day
	season_clock=e.snapshot().time
	var start_motion:int=m.visual_time
	for tick in 90:
		g._process(0.1)
		m._traffic(region,region)
		for actor in m.actors:
			if not actor.visible:continue
			for id:int in poses:
				for phase in 8:
					if actor.mesh==m.models.get_mesh(id,phase):
						poses[id][phase]=true
						places[id][actor.position]=true
	assert(e.snapshot().day==start_day and e.snapshot().time==season_clock)
	assert(m.visual_time!=start_motion)
	print("Walking mesh phases: ",poses,"; moving horses: ",places[304].size()," / ",places[305].size())
	assert(poses[301].size()>=3 or poses[308].size()>=3,"Pedestrians must change walking poses")
	assert(poses[304].size()>=3 or poses[305].size()>=3,"Horses must change gait poses")
	assert(places[301].size()>3 or places[308].size()>3,"Pedestrians must travel")
	assert(places[304].size()>3 or places[305].size()>3,"Horses must travel")
	g.disable_animations=true
	g._apply_graphics()
	m._traffic(region,region)
	for actor in m.actors:assert(not actor.visible)
	assert(m.models.mat.get_shader_parameter("motion_scale")==0.0)
	assert(m.models.water_mat.get_shader_parameter("motion_scale")==0.0)
	g.disable_animations=false
	g._apply_graphics()
	m._traffic(region,region)
	assert(m.actors.any(func(actor):return actor.visible))
	assert(m.models.mat.get_shader_parameter("motion_scale")==1.0)
	g._set_graphics_preset(2)
	print("PASS Animation preference migration, every preset, moving pedestrian/horse mesh frames, opt-out and restoration; first alert, terrain brush, freight and save robustness")
	g.queue_free()
	await process_frame
	quit()
