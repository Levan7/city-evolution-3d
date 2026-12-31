# SPDX-License-Identifier: GPL-2.0-or-later
# CPU-only benchmark: godot --headless --path game -s terrain_performance.gd
extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio_available=false
	await process_frame
	for relief in [false,true]:
		if relief:
			await g._start_city("Test","Error",g.engine.new_city_relief.bind(0,150,true,false,3599589605,0,3,true))
		else:
			await g._start_city("Test","Error",g.engine.new_city_relief.bind(0,150,true,false,3599589605,0,0,true))
		g.set_process(false)
		g._set_speed(0)
		var m=g.map
		var keys:Array=[]
		for y in range(3,7):
			for x in range(3,7):keys.append(Vector2i(x,y))
		for key in keys:m.refresh_chunk(key)
		for rep in 3:
			m.clear_chunks()
			var t=Time.get_ticks_usec()
			for key in keys:m.refresh_chunk(key)
			var elapsed=(Time.get_ticks_usec()-t)/1000.0
			t=Time.get_ticks_usec()
			for key in keys:m.refresh_chunk(key)
			var idle=(Time.get_ticks_usec()-t)/1000.0
			var tris=0
			for ch in m.chunks.values():
				for n in ch.node.get_children():
					if n is MeshInstance3D and n.mesh:
						for s in n.mesh.get_surface_count():
							var a=n.mesh.surface_get_arrays(s)
							tris+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
			print("BENCH relief ",m.is_relief()," build ",elapsed," idle ",idle," mesh triangles ",tris)
			await process_frame
	g.queue_free()
	await process_frame
	quit()
