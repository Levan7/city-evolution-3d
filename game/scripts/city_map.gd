# SPDX-License-Identifier: GPL-2.0-or-later
extends Node3D

const INVALID_TILE := Vector2i(-1,-1)
const CHUNK := 16
const ReliefMesh=preload("res://scripts/relief_mesh.gd")
var relief_enabled:=false
var flat_planning:=false
var relief_lod:=false
var terrain_marker:=MeshInstance3D.new()
var terrain_marker_key:=-1
var slope_meshes:Dictionary={}
var terrain_revision:=0
var castle_tile:=INVALID_TILE
var castle_visit:=INVALID_TILE
var property_key:=-1
var waterfall_material:ShaderMaterial

func is_relief()->bool:
	return relief_enabled and not flat_planning

func surface_height(x:float,z:float)->float:
	if not is_relief():return 0.0
	return engine.terrain_height_mm(Vector2i(roundi(x*1000),roundi(z*1000)))/1000.0

func corner_heights(tile:Vector2i)->PackedInt32Array:
	if not is_relief():return PackedInt32Array([0,0,0,0])
	var h:PackedInt32Array=engine.relief_cells(Rect2i(tile,Vector2i.ONE))
	return h.slice(1,5) if h.size()==7 else PackedInt32Array([0,0,0,0])

func toggle_flat_planning():
	if not relief_enabled:return
	flat_planning=not flat_planning
	clear_chunks()
	winter.reset()
	last_update=-1000
	last_region=Rect2i()
	overlay_hash=-1
	coverage_key=0
	terrain_marker_key=-1
	keep_in_city()
	mark_dirty()
	if is_instance_valid(property_overlay):property_overlay.hide()

func _colored_surface(tiles:Array[Vector2i],inks:Array[Color],lift:float)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tiles.size():
		ReliefMesh.top(st,ReliefMesh.quad(tiles[i].x,tiles[i].y,corner_heights(tiles[i]),lift),inks[i],true)
	return st.commit()

const RendererStyle=preload("res://scripts/renderer_style.gd")
var engine:Object
var art:RefCounted
var map_size:=0
var darkness:=0.0
var snow:=0.0
var visual_time:=0
var work_time:=0.0
const STACKS:={
	10:[Vector3(-0.30,0.79,-0.29),Vector3(-0.12,0.79,-0.29)],
	12:[Vector3(-0.3,0.58,-0.327)],18:[Vector3(-0.30,0.79,-0.29)],
	27:[Vector3(0.25,0.665,-0.126)],29:[Vector3(0.21,0.511,-0.135)],
	74:[Vector3(-0.22,0.55,0.133),Vector3(0.22,0.55,0.133)],
	84:[Vector3(-0.30,0.79,-0.29)]
}
var weather:=0
var festive:=false
var people_visible:=true
var winter:=preload("res://scripts/winter.gd").new()
var atmosphere_darkness:=0.0
var atmosphere_weather:=0.0
var atmosphere_snow:=0.0
var atmosphere_rain:=0.0
var atmosphere_fog:=0.0016
var atmosphere_wetness:=0.0
var atmosphere_wind:=0.0
var atmosphere_clouds:=0.0
var atmosphere_storm:=0.0
var storm_fx:=preload("res://scripts/storm_fx.gd").new()
var atmosphere_initialized:=false
var renderer_device:=RendererStyle.is_rendering_device()
var lighting_trial:=OS.get_environment("CE_VULKAN_CALIBRATION")=="1"
var previous_view_ms:=-1
var flight_projection:=Camera3D.PROJECTION_ORTHOGONAL
var flight_distance:=19.0
var flight_start_position:=Vector3.ZERO
var flight_start_focus:=Vector3.ZERO
var flight_start_basis:=Basis.IDENTITY
var hide_buildings:=false
var terrain_detail:=2
var water_detail:=2
var actor_detail:=2
var vegetation_detail:=2
var animations_disabled:=false
var layer:=0
var hover:=INVALID_TILE
var footprint:=1
var centered_footprint:=false
var can_place:=true
var zone_start:=INVALID_TILE
var zone_type:=0
var mayor_zone_start:=INVALID_TILE
var mayor_zone_end:=INVALID_TILE
const DISTRICT_COLORS:=[Color.WHITE,Color("#ff8c00"),Color("#00c8ff"),Color("#46d246"),Color("#ffdc00"),Color("#af5fff"),Color("#2dcdc1"),Color("#c4934c"),Color("#6fe0a1"),Color("#ff46c8")]
var show_districts:=false
var survey_group:=0
var districts:Array=[]
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var models:=preload("res://scripts/models.gd").new()
var focus:=Vector3.ZERO
var yaw:=PI/4
var pitch:=deg_to_rad(30)
var distance:=19.0
var fly:=false
var chunks:={}
var actors:=[]
var animated_buildings:Dictionary={}
var effects:Array[MeshInstance3D]=[]
var power_badges:Array[Sprite3D]=[]
var power_badge_texture:ImageTexture

var marker:=MeshInstance3D.new()
var coverage_marker:=MultiMeshInstance3D.new()
var relief_coverage:=MeshInstance3D.new()
var relief_route:=MeshInstance3D.new()
var coverage_key:=0
var coverage_updated:=0
var route_marker:=MultiMeshInstance3D.new()
var overlays:=Node3D.new()
var overlay_hash:=-1
var dirty:=true
var last_region:=Rect2i()
var last_flags:=-1
var last_update:=-1000
# Relief terrain can be expensive when the camera reveals a new mountain.
# Queue chunk work across frames rather than blocking on the entire region.
const RELIEF_CHUNK_BUDGET_US:=5500
var pending_chunks:Dictionary={}
var pending_order:Array[Vector2i]=[]
var chunk_region:=Rect2i()
var priority_center:=INVALID_TILE
var initial_chunk_view:=true
var last_actor:=-1000
var pick_boxes:={}
var inspecting:=false
var distant_overview:=false

func _ready():
	add_child(camera)
	get_viewport().size_changed.connect(_rescale)
	last_height=get_viewport().get_visible_rect().size.y
	add_child(sun)
	add_child(overlays)
	add_child(winter)
	add_child(storm_fx)
	models.mat.set_shader_parameter("cloud_map",storm_fx.noise_texture)
	models.water_mat.set_shader_parameter("cloud_map",storm_fx.noise_texture)
	camera.fov=46
	camera.near=0.035
	camera.far=820
	camera.current=true
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff3e3")
	env.fog_enabled=true
	env.fog_density=0.003
	env.fog_sky_affect=0.1
	camera.environment=env
	# Supplied Alpha 9.6 reference curve. Mobile alone was measured; keep
	# OpenGL and Forward+ untouched and retain the existing daylight calibration.
	if RenderingServer.get_current_rendering_method()=="mobile" and not lighting_trial and OS.get_environment("CE_DISABLE_VULKAN_LUT")!="1":
		RendererStyle.apply_mobile_curve(env)
	sun.rotation_degrees=Vector3(-52,-34,0)
	sun.light_color=Color("#fff9f0")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=90
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1=0.12
	sun.directional_shadow_split_2=0.32
	sun.directional_shadow_split_3=0.60
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=0.065
	sun.shadow_normal_bias=0.7
	add_child(terrain_marker)
	terrain_marker.material_override=_marker_material(Color.WHITE)
	terrain_marker.material_override.vertex_color_use_as_albedo=true
	terrain_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_marker.hide()
	add_child(marker)
	marker.mesh=BoxMesh.new()
	marker.material_override=_marker_material(Color.WHITE)
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.hide()
	add_child(relief_coverage)
	add_child(relief_route)
	for obj in [relief_coverage,relief_route]:
		obj.material_override=_marker_material(Color.WHITE)
		obj.material_override.vertex_color_use_as_albedo=true
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.hide()
	add_child(coverage_marker)
	coverage_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var coverage_mat:=_marker_material(Color.WHITE)
	coverage_mat.vertex_color_use_as_albedo=true
	coverage_marker.material_override=coverage_mat
	coverage_marker.hide()
	add_child(route_marker)
	route_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var route_mat:=_marker_material(Color.WHITE)
	route_mat.vertex_color_use_as_albedo=true
	route_marker.material_override=route_mat
	route_marker.hide()
	_sync()

func show_coverage(id:int,tile:Vector2i,existing:bool):
	if tile==INVALID_TILE or fly:
		coverage_marker.hide()
		relief_coverage.hide()
		coverage_key=0
		return
	var fingerprint:=hash([id,tile,existing])
	var now:=Time.get_ticks_msec()
	if fingerprint==coverage_key and now-coverage_updated<600:return
	coverage_key=fingerprint
	coverage_updated=now
	var cells:PackedInt32Array=engine.coverage(id,tile,existing)
	if cells.is_empty():
		coverage_marker.hide()
		relief_coverage.hide()
		return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*0.98
	mm.mesh=plane
	mm.instance_count=cells.size()/3
	var colors:=[Color(0.21,0.92,0.30,0.23) if existing else Color(0.22,0.44,0.95,0.21),Color(0.41,0.84,0.95,0.16),Color(0.25,0.78,0.96,0.28),Color(1,0.79,0.25,0.30),Color(0.25,0.78,0.96,0.55)]
	if is_relief():
		var tiles:Array[Vector2i]=[]
		var inks:Array[Color]=[]
		for i in range(0,cells.size(),3):
			tiles.append(Vector2i(cells[i],cells[i+1]))
			inks.append(colors[cells[i+2]])
		relief_coverage.mesh=_colored_surface(tiles,inks,0.065)
		relief_coverage.show()
		coverage_marker.hide()
		return
	relief_coverage.hide()
	for i in mm.instance_count:
		var pos:=Vector3(cells[i*3],0.055+0.001*cells[i*3+2],cells[i*3+1])
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		mm.set_instance_color(i,colors[cells[i*3+2]])
	coverage_marker.multimesh=mm
	coverage_marker.show()


func show_route(tiles:Array[Vector2i],valid:PackedByteArray):
	if is_relief():
		var inks:Array[Color]=[]
		for i in tiles.size(): inks.append(Color(0.18,0.89,0.25,0.54) if valid[i] else Color(0.93,0.21,0.13,0.62))
		relief_route.mesh=_colored_surface(tiles,inks,0.10)
		relief_route.show()
		route_marker.hide()
		return
	relief_route.hide()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var box:=BoxMesh.new()
	box.size=Vector3(0.96,0.018,0.96)
	mm.mesh=box
	mm.instance_count=tiles.size()
	for i in tiles.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(tiles[i].x,0.095,tiles[i].y)))
		mm.set_instance_color(i,Color(0.18,0.89,0.25,0.54) if valid[i] else Color(0.93,0.21,0.13,0.62))
	route_marker.multimesh=mm
	route_marker.show()

func clear_route():
	route_marker.hide()
	relief_route.hide()

func _marker_material(c:Color) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test=true
	mat.cull_mode=BaseMaterial3D.CULL_BACK
	mat.albedo_color=c
	return mat

func _sync():
	var basis3:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	camera.basis=basis3
	if fly:
		var ray:=-basis3.z
		var reach:=clampf(camera.position.y/maxf(-ray.y,0.1),0.2,35)
		focus=camera.position+ray*reach
		focus.y=surface_height(focus.x,focus.z)
	else:
		focus.y=surface_height(focus.x,focus.z)
		var ortho:=camera.projection==Camera3D.PROJECTION_ORTHOGONAL
		var back:=distance if not ortho else maxf(distance,6.0+distance*0.425/tan(pitch))
		camera.position=focus+basis3.z*back
		camera.size=distance*0.85

func _exit_tree():
	if fly: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func toggle_fly():
	fly=not fly
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if fly else Input.MOUSE_MODE_VISIBLE
	if fly:
		flight_projection=camera.projection
		flight_distance=distance
		flight_start_position=camera.position
		flight_start_focus=focus
		flight_start_basis=camera.basis
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	else:
		# Restore the original projection, and avoid a zoom jump on F/F.
		var unmoved:=camera.position.is_equal_approx(flight_start_position) and camera.basis.is_equal_approx(flight_start_basis)
		if unmoved:focus=flight_start_focus
		distance=flight_distance if unmoved else clampf(camera.position.distance_to(focus),1.4,maxf(115.0,map_size*1.6))
		pitch=clampf(pitch,0.13,1.52)
		camera.projection=flight_projection
	keep_in_city()
	storm_fx.advance(0.0,camera,atmosphere_clouds,atmosphere_storm,atmosphere_darkness,atmosphere_wind,fly)

func projection():
	if fly: toggle_fly()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL if camera.projection==Camera3D.PROJECTION_PERSPECTIVE else Camera3D.PROJECTION_PERSPECTIVE
	_sync()

func orbit(delta:Vector2):
	yaw=wrapf(yaw-delta.x*0.005,-PI,PI)
	pitch=clampf(pitch+delta.y*0.005,-1.53 if fly else 0.13,1.53)
	_sync()

func move_camera(direction:Vector2,lift:float,delta:float):
	var speed:float=(5.0 if fly else maxf(2.0,distance*0.78))*delta
	if Input.is_key_pressed(KEY_SHIFT): speed*=2.8
	var step:=Vector3(direction.x,0,direction.y).limit_length()*speed
	if fly:
		camera.position+=camera.basis*step+Vector3.UP*lift*speed
	else:
		focus+=Basis(Vector3.UP,yaw)*step
		yaw+=lift*delta*1.45
	keep_in_city()

func pan(relative:Vector2):
	var mouse:=get_viewport().get_mouse_position()
	var before=ground(mouse-relative)
	var after=ground(mouse)
	if before!=null and after!=null:
		focus+=(before-after).limit_length(distance*0.55)
		keep_in_city()

func ground(point:Vector2):
	var origin:=camera.project_ray_origin(point)
	var ray:=camera.project_ray_normal(point)
	if not is_relief():
		return Plane(Vector3.UP,0).intersects_ray(origin,ray)
	if ray.y>=-0.0001:return null
	var start:=maxf(0,(origin.y-13.6)/-ray.y)
	var finish:=(origin.y+0.1)/-ray.y
	var st:=0.20/maxf(0.15,Vector2(ray.x,ray.z).length())
	var t:=start
	while t<=finish+st:
		var pos:=origin+ray*minf(t,finish)
		if pos.x>=-0.5 and pos.z>=-0.5 and pos.x<map_size-0.5 and pos.z<map_size-0.5:
			if pos.y<=surface_height(pos.x,pos.z):
				var lo:=maxf(start,t-st)
				var hi:=minf(t,finish)
				for i in 9:
					var mid:=(lo+hi)*0.5
					var p:=origin+ray*mid
					if p.y<=surface_height(p.x,p.z):hi=mid
					else:lo=mid
				return origin+ray*hi
		t+=st
	return null

var pointer_signature:Array=[]
var pointer_tile:=INVALID_TILE

func tile_under_pointer() -> Vector2i:
	if fly:return INVALID_TILE
	var mouse:=get_viewport().get_mouse_position()
	var signature:Array=[mouse,camera.global_transform,camera.size,camera.projection,get_viewport().get_visible_rect().size,terrain_revision,scenery_build_count,chunk_region,inspecting]
	if signature==pointer_signature:return pointer_tile
	pointer_signature=signature
	pointer_tile=_pick_tile(mouse)
	return pointer_tile

func _pick_tile(mouse:Vector2) -> Vector2i:
	if inspecting:
		var origin:=camera.project_ray_origin(mouse)
		var dir:=camera.project_ray_normal(mouse)
		var best:=INF
		var target:=INVALID_TILE
		for boxes:Array in pick_boxes.values():
			for entry:Array in boxes:
				var hit=entry[0].intersects_ray(origin,dir)
				if hit!=null and origin.distance_squared_to(hit)<best:
					target=entry[1]
					best=origin.distance_squared_to(hit)
		if target!=INVALID_TILE:
			var terrain_hit=ground(mouse)
			if terrain_hit==null or best<origin.distance_squared_to(terrain_hit): return target
	var p=ground(mouse)
	if p==null: return INVALID_TILE
	return Vector2i(roundi(p.x),roundi(p.z))

func center_tile() -> Vector2i:
	return Vector2i(roundi(focus.x),roundi(focus.z)).clamp(Vector2i.ONE,Vector2i.ONE*(map_size-2))

func center_on(tile:Vector2i):
	if fly: toggle_fly()
	focus=Vector3(tile.x,0,tile.y)
	keep_in_city()

func center_world():
	if fly: toggle_fly()
	yaw=PI/4
	pitch=deg_to_rad(30)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	distance=get_viewport().get_visible_rect().size.y*sqrt(2.0)/128.0/0.85
	center_on(Vector2i.ONE*floori(map_size/2.0))

func keep_in_city():
	var edge:=maxi(map_size-1,0)
	if fly:
		camera.position=camera.position.clamp(Vector3(-3,0.12,-3),Vector3(edge+3,150,edge+3))
		camera.position.y=maxf(camera.position.y,surface_height(camera.position.x,camera.position.z)+0.12)
	else:
		focus=focus.clamp(Vector3.ZERO,Vector3(edge,13.5,edge))
		focus.y=surface_height(focus.x,focus.z)
	_sync()

func zoom_by(factor:float,cursor:bool):
	if fly:
		camera.position-=camera.basis.z*(factor-1.0)*4.0
	else:
		var point:=get_viewport().get_mouse_position()
		var before=ground(point)
		distance=clampf(distance/factor,1.4,maxf(115.0,map_size*1.6))
		_sync()
		var after=ground(point)
		if cursor and before!=null and after!=null:
			focus+=(before-after).limit_length(distance*0.4)
	keep_in_city()

func mark_dirty():
	dirty=true

func first_view_sprites() -> Array[String]:
	initial_chunk_view=true
	winter.reset()
	atmosphere_initialized=false
	previous_view_ms=-1
	clear_chunks()
	last_update=-1000
	last_region=Rect2i()
	overlay_hash=-1
	return []

func clear_chunks():
	pending_chunks.clear()
	pending_order.clear()
	chunk_region=Rect2i()
	priority_center=INVALID_TILE
	terrain_revision+=1
	property_key=-1
	terrain_marker_key=-1
	for obj in animated_buildings.values(): obj.queue_free()
	animated_buildings.clear()
	for chunk:Dictionary in chunks.values():
		chunk.node.hide()
		chunk.node.queue_free()
	chunks.clear()
	pick_boxes.clear()

func batch(groups:Dictionary,id:int,v:int,pos:Vector3,span:float,powered:=false,shore:=0,vacant:=false,slope:=PackedInt32Array()):
	var key:Variant=Vector2i(id,v)
	if slope.size()==4 and (slope[0]!=0 or slope[1]!=0 or slope[2]!=0 or slope[3]!=0):
		key=Vector2i(id,v) if id==21 else "%d:%d:%s"%[id,v,str(slope)]
		if key is String and not slope_meshes.has(key):
			var source:=models.get_mesh(id,v)
			var arr:Array=source.surface_get_arrays(0)
			var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var norms:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
			for i in vertices.size():
				var p:=vertices[i]
				var h:=ReliefMesh.offset_at(slope,p.x,p.z)
				vertices[i].y+=h
				if absf(norms[i].y)>0.1:
					var gx:=(ReliefMesh.offset_at(slope,p.x+0.002,p.z)-ReliefMesh.offset_at(slope,p.x-0.002,p.z))/0.004
					var gz:=(ReliefMesh.offset_at(slope,p.x,p.z+0.002)-ReliefMesh.offset_at(slope,p.x,p.z-0.002))/0.004
					norms[i]=(norms[i]-Vector3(gx,0,gz)*norms[i].y).normalized()
			arr[Mesh.ARRAY_VERTEX]=vertices
			arr[Mesh.ARRAY_NORMAL]=norms
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},source.surface_get_format(0)&(Mesh.ARRAY_FORMAT_CUSTOM_MASK<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
			mesh.surface_set_material(0,source.surface_get_material(0))
			slope_meshes[key]=mesh
	if not groups.has(key): groups[key]=[]
	groups[key].append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*span),pos),powered,shore,vacant])

# Scene records also carry occupancy, production and unrest flags used by
# animated actors and overlays. Changing those flags must not recreate meshes.
func _same_static_scene(a:PackedInt32Array,b:PackedInt32Array)->bool:
	if a.size()!=b.size():return false
	const STATIC_FLAGS=1|2|4|8|16|128|3840|16384
	for i in range(0,a.size(),7):
		if a[i+2]!=b[i+2] or a[i+3]!=b[i+3] or a[i+4]!=b[i+4] or (a[i+5]&STATIC_FLAGS)!=(b[i+5]&STATIC_FLAGS) or a[i+6]!=b[i+6]:return false
	return true

func _same_ground(a:PackedInt32Array,b:PackedInt32Array)->bool:
	if a.size()!=b.size():return false
	for i in range(0,a.size(),7):
		if a[i+2]!=b[i+2]:return false
	return true

var terrain_build_count:=0
var scenery_build_count:=0
var chunk_check_count:=0

func refresh_chunk(key:Vector2i):
	var area:=Rect2i(key*CHUNK,Vector2i.ONE*CHUNK)
	chunk_check_count+=1
	var data:PackedInt32Array=engine.scene_cells(area)
	var heights_area:=area.grow(1).intersection(Rect2i(0,0,map_size,map_size))
	var heights:PackedInt32Array=engine.relief_cells(heights_area)
	var rebuild_ground:=is_relief()
	var visual_flags:=int(hide_buildings)+layer*2+128*int(relief_lod)+256*vegetation_detail
	var node:Node3D
	if chunks.has(key):
		var prior:Dictionary=chunks[key]
		node=prior.node
		var style_changed:bool=prior.get("visual_flags",-1)!=visual_flags
		if not style_changed and prior.data==data and prior.heights==heights:return
		var heights_changed:bool=prior.heights!=heights
		var static_changed:=style_changed or not _same_static_scene(prior.data,data)
		rebuild_ground=is_relief() and (heights_changed or (static_changed and not _same_ground(prior.data,data)))
		prior.data=data
		prior.heights=heights
		prior.visual_flags=visual_flags
		if not heights_changed and not static_changed:return
		if heights_changed:
			terrain_revision+=1
			coverage_key=0
			overlay_hash=-1
			terrain_marker_key=-1
		for child in node.get_children():
			if not rebuild_ground and child.has_meta("static_ground"):continue
			node.remove_child(child)
			child.queue_free()
	else:
		node=Node3D.new()
		add_child(node)
		chunks[key]={"node":node,"data":data,"heights":heights,"visual_flags":visual_flags}
	scenery_build_count+=1
	if rebuild_ground:terrain_build_count+=1
	var groups:={}
	var boxes:=[]
	for i in range(0,data.size(),7):
		var x:=data[i]
		var z:=data[i+1]
		var terrain:=data[i+2]
		var id:=data[i+3]
		var span:=data[i+4]
		var flags:=data[i+5]
		var mask:=data[i+6]
		var hi:=((z-heights_area.position.y)*heights_area.size.x+x-heights_area.position.x)*7
		var tile:=Vector2i(x,z)
		var pos:=Vector3(x,heights[hi]/1000.0 if is_relief() else 0.0,z)
		var style:=absi(hash(tile))%4
		var slope:=PackedInt32Array()
		if is_relief():
			# Natural vegetation sits on the same interpolated diagonal as
			# cursor picking, overlays and the camera.
			if heights[hi+5]&32:pos.y=(heights[hi+1]+heights[hi+3])/2000.0
			if id in [7,9,11,46,47,48]:
				for j in range(hi+1,hi+5):slope.append(heights[j]-int(pos.y*1000.0))
		if heights[hi+6]&16:
			if not relief_lod:
				batch(groups,117,0,pos,1.0)
				for bit in 4:
					if not (heights[hi+6]&(1<<bit)):continue
					var dir:Vector2i=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][bit]
					var other:=tile+dir
					var dy:=surface_height(other.x,other.y)-pos.y
					_cable_span(node,pos,Vector3(other.x,pos.y+dy,other.y),1.0 if (heights[hi+6]&(1<<(bit+5))) else 0.5)

		if terrain==21:
			# One shared water surface per chunk; per-instance native shore mask.
			batch(groups,21,0,pos,1.0,false,(flags>>8)&15)
		elif not is_relief():batch(groups,42 if terrain==42 else 0,style,pos,1.0)
		if flags&8: batch(groups,1,0,pos,1.0)
		if flags&2: batch(groups,61,15,pos+Vector3.UP*0.48,1.0)
		if flags&4 and layer==2: batch(groups,60,15,pos+Vector3.UP*0.065,1.0)
		if id in [0,21,35,42]: continue
		if id in [7,9,11,46,47,48]:
			batch(groups,id,mask,pos,1.0,bool(flags&128),0,false,slope)
			if id in [7,11,46,47] and flags&128:
				batch(groups,409,0,pos+Vector3.UP*(engine.bridge_height_mm(Vector2i(x*1000,z*1000))/1000.0),1.0,true)
			continue
		if hide_buildings and id not in [1,34]: continue
		if id in [43,44,45]:
			if relief_lod:continue
			if vegetation_detail<2 and absi(hash(tile))%4<(2-vegetation_detail):continue
			if terrain==21: continue
			batch(groups,id,style,pos,1.0)
			continue
		pos+=Vector3(1,0,1)*(span-1)*0.5
		if id not in [24,49,78]:
			batch(groups,id,mask+5*style if id==75 else (mask if id in [16,17,23,25,79] else (style%3 if id in [14,5] else 0)),pos,span,bool(flags&1),0,bool(flags&16384))
		if flags&16: batch(groups,34,0,pos+Vector3.UP*span*0.32,span*0.8)
		if span>1:
			var bounds:=models.get_mesh(id,mask if id in [23,25] else 0).get_aabb()
			boxes.append([AABB(pos+Vector3(-0.38,0,-0.38)*span,Vector3(0.76,bounds.size.y,0.76)*span),Vector2i(x,z)])
	pick_boxes[key]=boxes
	if rebuild_ground and not data.is_empty():
		_add_relief_mesh(node,area)
	for kind in groups:
		var rows:Array=groups[kind]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=slope_meshes[kind] if kind is String else models.get_mesh(kind.x,kind.y)
		mm.instance_count=rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_color(i,Color.WHITE)
			mm.set_instance_custom_data(i,Color(float(rows[i][1]),float(rows[i][2])/15.0 if kind is Vector2i and kind.x==21 else 0.0,float(rows[i][3]),1))
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		if kind is Vector2i and kind.x in [0,21,42]: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)

func _add_relief_mesh(node:Node3D,area:Rect2i):
	var ground:Dictionary=engine.relief_mesh(area)
	if ground.is_empty():return
	if not ground.vertices.is_empty():
		var arrays:Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=ground.vertices
		arrays[Mesh.ARRAY_NORMAL]=ground.normals
		arrays[Mesh.ARRAY_TEX_UV]=ground.uv
		arrays[Mesh.ARRAY_TEX_UV2]=ground.uv2
		arrays[Mesh.ARRAY_INDEX]=ground.indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var ground_node:=MeshInstance3D.new()
		ground_node.mesh=mesh
		ground_node.material_override=models.mat
		ground_node.set_meta("static_ground",true)
		node.add_child(ground_node)
	if not ground.fall_vertices.is_empty():
		var arrays:Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=ground.fall_vertices
		arrays[Mesh.ARRAY_TEX_UV]=ground.fall_uv
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var falls:=MeshInstance3D.new()
		falls.mesh=mesh
		if waterfall_material==null:
			waterfall_material=ShaderMaterial.new()
			waterfall_material.shader=preload("res://shaders/terrain_waterfall.gdshader")
			waterfall_material.set_shader_parameter("motion_scale",0.0 if animations_disabled else 1.0)
		falls.material_override=waterfall_material
		falls.set_meta("static_ground",true)
		falls.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(falls)

func _cable_span(node:Node3D,a:Vector3,b:Vector3,fraction:float):
	var start:=a+Vector3.UP*1.45
	var end:=a.lerp(b,fraction)+Vector3.UP*1.45
	var mi:=MeshInstance3D.new()
	var mesh:=CylinderMesh.new()
	mesh.top_radius=0.012
	mesh.bottom_radius=0.012
	mesh.radial_segments=4
	mesh.height=start.distance_to(end)
	mi.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("#515453")
	mi.material_override=material
	mi.position=(start+end)*0.5
	mi.quaternion=Quaternion(Vector3.UP,(end-start).normalized())
	node.add_child(mi)

const ACTOR_MODELS := {"Actor/horse-walk":304,"Actor/carriage":305,"Actor/pumpwagon":306,"Actor/horse-cart":307,"Actor/pedestrian":301,"Actor/woman":308,"Actor/firetruck":309,"Actor/ambulance":310,"Actor/policecar":311,"Actor/truck":312,"Actor/train":313,"Actor/steam":316,"Actor/late-steam":317,"Actor/diesel":318,"Actor/rail-coach":319,"Actor/modern-coach":320,"Actor/bus":302,"Actor/car":300,"Actor/cabin-launch":303,"Actor/fishing-skiff":314,"Actor/coastal-freighter":315,"Actor/coastal-bird":322,"Actor/cable-car":323,"Bluecar":300,"HorseTraffic":305}

func set_animations_disabled(disabled:bool):
	if animations_disabled==disabled:return
	animations_disabled=disabled
	last_actor=-1000
	var motion:=0.0 if disabled else 1.0
	models.mat.set_shader_parameter("motion_scale",motion)
	models.water_mat.set_shader_parameter("motion_scale",motion)
	if waterfall_material!=null:waterfall_material.set_shader_parameter("motion_scale",motion)
	if disabled:
		for actor in actors:actor.hide()
		for effect in effects:effect.hide()
		storm_fx.bolt_age=storm_fx.BOLT_LIFE
		storm_fx.bolt_mesh.hide()
	# The next regular update restores active construction/status geometry.
	if visible and map_size>0:update_view()

func _traffic(region:Rect2i,wide_region:Rect2i):
	var records:PackedInt32Array=engine.render_tiles(region,hide_buildings,layer)
	if wide_region != region:
		var wide_actors:PackedInt32Array=engine.boat_tiles(wide_region)
		wide_actors.append_array(engine.rail_tiles(wide_region))
		for i in range(0,wide_actors.size(),8):
			if not region.has_point(Vector2i(wide_actors[i],wide_actors[i+1])):
				records.append_array(wide_actors.slice(i,i+8))
	var count:=0
	var fx:=0
	var occupied:Array[Vector3]=[]
	var actors_to_draw:Array=[]
	for i in range(0,records.size(),8):
		var index:=records[i+2]
		if index<0 or index>=art.resources.size():continue
		var asset:String=art.resources[index]
		if asset in ["GraySmoke","BlackSmoke","Fire"]:
			if animations_disabled and asset!="Fire":continue
			var v:=0 if animations_disabled else records[i+3]%8
			var id:=400 if asset=="GraySmoke" else (401 if asset=="BlackSmoke" else 402)
			var px:=float(records[i+4])/128.0
			# Source effects attach to the building frame; put smoke at the
			# roof and fire on its affected lot.
			var py:=float(records[i+5])/64.0
			var pos:=Vector3(records[i]+px-0.35,0.55+maxf(0,-py),records[i+1]-px-0.35)
			if id==402: pos.y=0.14
			pos.y+=surface_height(pos.x,pos.z)
			_fx(fx,id,v,pos,1.0)
			fx+=1
			continue
		if animations_disabled or not ACTOR_MODELS.has(asset) or asset in ["Bluecar","HorseTraffic"]: continue
		var kind:=records[i+7]
		var pedestrian:=asset in ["Actor/pedestrian","Actor/woman"]
		var boat:=kind==8
		var bird:=kind==9
		if kind not in [6,8,9] and asset not in ["Bluecar","HorseTraffic"]:continue
		var dir:=float(records[i+3])
		if kind==1: 
			if dir>=8: dir=fmod(dir,4.0)*2.0
			dir=(dir/2.0+1.0) if dir==0 or dir==4 else (1.0-dir/2.0)
			dir=fposmod(dir,4.0)
		elif pedestrian: dir=floorf(dir/4.0)
		var angle:float=-PI*0.5*dir
		var forward:=Vector3(cos(angle),0,-sin(angle))
		var dx:=records[i+4]/128.0
		var dz:=records[i+5]/64.0
		var rail:bool=(records[i+6]&512)!=0
		var elevated:bool=(records[i+6]&1024)!=0
		if elevated: dz+=42.0/64.0 # cancel projected sprite elevation before setting real height
		var pos:=Vector3(records[i]+dx+dz,-0.035 if boat else (0.55 if elevated else 0.053),records[i+1]+dz-dx)
		if bird:
			pos.y=0.66+records[i+6]*0.18+sin(visual_time/450.0+records[i+6])*0.045
		elif not boat and not elevated:
			pos.y+=engine.bridge_height_mm(Vector2i(roundi(pos.x*1000),roundi(pos.z*1000)))/1000.0
		pos.y+=surface_height(pos.x,pos.z)
		if asset=="Actor/cable-car":
			var a:=Vector2i(records[i],records[i+1])
			# Recover segment endpoints from the projected native actor offset.
			var delta:=Vector2(pos.x-a.x,pos.z-a.y)
			var step:=Vector2i(roundi(signf(delta.x)),roundi(signf(delta.y)))
			if absf(delta.x)>absf(delta.y):step.y=0
			else:step.x=0
			var b:=a+step
			pos.y=lerpf(surface_height(a.x,a.y),surface_height(b.x,b.y),clampf(delta.length(),0,1))+1.12
		if not boat and not bird and kind!=1 and asset!="Actor/cable-car":
			if pedestrian: pos+=forward.cross(Vector3.UP)*0.40
			elif not rail: pos+=forward.cross(Vector3.UP)*0.18
		var priority:int=0 if rail or asset in ["Actor/firetruck","Actor/ambulance","Actor/policecar","Actor/pumpwagon","Actor/bus","Actor/train"] else 1
		actors_to_draw.append([priority,321 if rail and asset=="Actor/train" else ACTOR_MODELS[asset],pos,angle,pedestrian,boat,asset,(records[i+6]&(256 if boat else 4))!=0,(records[i+6]&16)!=0,rail,bird,(records[i+6]&2048)!=0])
	actors_to_draw.sort_custom(func(a,b):return a[0]<b[0])
	for row in actors_to_draw:
		if actor_detail<2 and count>=[80,180][actor_detail]:break
		var id:int=row[1]
		var pos:Vector3=row[2]
		if not row[4] and not row[5] and not row[9] and not row[10]:
			var overlap:=false
			for p in occupied:
				if p.distance_squared_to(pos)<0.10: overlap=true;break
			if overlap and not row[8]: continue
			occupied.append(pos)
		if count==actors.size():
			var obj:=MeshInstance3D.new()
			add_child(obj)
			actors.append(obj)
		var actor:MeshInstance3D=actors[count]
		var gait:=int(visual_time/100.0)%8 if id in [301,304,305,306,307,308] and not row[7] else 0
		if id==322:gait=int(visual_time/100.0)%8
		elif id==314 and row[11]:gait=1
		actor.mesh=models.get_mesh(id,gait)
		actor.scale=Vector3.ONE*(1.20 if row[5] else 1.0)
		actor.position=pos
		actor.rotation.y=row[3]
		actor.show()
		if id in [316,317,318]:
			var angle:float=row[3]
			var nozzle:=Vector3(0.28 if id!=318 else -0.05,0.36 if id!=318 else 0.32,0).rotated(Vector3.UP,angle)
			# Animated puffs rise and spread at the locomotive's actual stack.
			_fx(fx,400 if id!=318 else 401,int(visual_time/130.0)%8,pos+nozzle,0.50,angle)
			fx+=1
		if row[5] and not row[7]:
			# The wake stays within the boat's water parcel and does not cast a shadow.
			_fx(fx,408,int(visual_time/140.0)%6,Vector3(pos.x,surface_height(pos.x,pos.z)-0.014,pos.z),0.8 if id==315 else 0.55,row[3])
			fx+=1
		count+=1
	for i in range(count,actors.size()): actors[i].hide()
	fx=_holiday_and_aircraft(fx,region)
	fx=_castle_visitor(fx,wide_region)
	_update_power_badges(wide_region)
	for i in range(fx,effects.size()):effects[i].hide()
	_animate_buildings()

func _district_outline(a:Vector2i,b:Vector2i,col:Color):
	# A one-tile-wide translucent perimeter, matching the 2D district overlay.
	_overlay(a,Vector2i(b.x,a.y),col)
	if b.y>a.y: _overlay(Vector2i(a.x,b.y),b,col)
	if b.y>a.y+1:
		_overlay(a+Vector2i(0,1),Vector2i(a.x,b.y-1),col)
		if b.x>a.x: _overlay(Vector2i(b.x,a.y+1),b-Vector2i(0,1),col)

func _overlay(a:Vector2i,b:Vector2i,col:Color):
	var tile:=MeshInstance3D.new()
	if is_relief():
		var tiles:Array[Vector2i]=[]
		var inks:Array[Color]=[]
		for z in range(a.y,b.y+1):
			for x in range(a.x,b.x+1):
				tiles.append(Vector2i(x,z))
				inks.append(col)
		tile.mesh=_colored_surface(tiles,inks,0.08)
		tile.material_override=_marker_material(Color.WHITE)
		tile.material_override.vertex_color_use_as_albedo=true
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		overlays.add_child(tile)
		return
	tile.mesh=BoxMesh.new()
	tile.material_override=_marker_material(col)
	tile.scale=Vector3(b.x-a.x+1,0.018,b.y-a.y+1)
	tile.position=Vector3((a.x+b.x)*0.5,0.08,(a.y+b.y)*0.5)
	tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlays.add_child(tile)

# Keep fog, sun colour and snow identical for the same climate regardless
# of projection or camera movement. Fade presentation only; native time and
# weather remain authoritative. A loaded city starts at its actual climate.
func advance_atmosphere(delta:float,immediate:=false):
	var cloud:float=[0.0,0.30,0.70,1.0,0.52][clampi(weather,0,4)]
	var rain_target:=1.0 if weather==3 else (0.55 if weather==2 else 0.0)
	var initial:=immediate or not atmosphere_initialized
	var blend:=1.0 if initial else 1.0-exp(-delta*1.45)
	atmosphere_initialized=true
	atmosphere_darkness=lerpf(atmosphere_darkness,darkness,blend)
	atmosphere_weather=lerpf(atmosphere_weather,cloud,blend)
	atmosphere_snow=lerpf(atmosphere_snow,snow,blend)
	atmosphere_rain=lerpf(atmosphere_rain,rain_target,blend)
	atmosphere_clouds=lerpf(atmosphere_clouds,[0.10,0.55,0.78,0.98,0.66][clampi(weather,0,4)],blend)
	atmosphere_storm=lerpf(atmosphere_storm,1.0 if weather==3 else (0.42 if weather==2 else 0.0),blend)
	atmosphere_wind=lerpf(atmosphere_wind,[0.16,0.35,0.62,1.0,0.32][clampi(weather,0,4)],blend)
	var wet_target:=1.0 if weather==3 else (0.85 if weather==2 else 0.0)
	# Rain wets surfaces quickly, and they dry gradually after it clears.
	var wet_blend:=1.0 if initial else 1.0-exp(-delta*(0.42 if wet_target>atmosphere_wetness else 0.055))
	atmosphere_wetness=lerpf(atmosphere_wetness,wet_target,wet_blend)
	# Interpolate density itself: multiplying two fading weather factors
	# otherwise creates a brief fog spike while snow clears.
	# Bring back the gentle aerial perspective players liked in the old F
	# camera (Alpha 8 enabled fog only in perspective). Apply it to both views.
	var fog_target:=0.0016+lerpf(0.0052,0.0024,snow)*cloud+0.0020*snow
	atmosphere_fog=lerpf(atmosphere_fog,fog_target,blend)
	var night:=atmosphere_darkness
	var dusk_amount:=sin(PI*night)
	# Keep the authored Alpha 9.5 OpenGL lighting profile as the reference.
	# Lower winter exposure, not a grey overlay: preserve roof, leaf and snow
	# texture contrast while leaving clear summer lighting close to Alpha 9.3.
	storm_fx.advance(0.0 if animations_disabled else delta,camera,atmosphere_clouds,atmosphere_storm,night,atmosphere_wind,fly)
	sun.light_energy=lerpf(lerpf(0.67,0.38,atmosphere_weather)*(1.0-0.09*atmosphere_snow),0.047,night)+storm_fx.flash_strength()*0.10
	var day_color:=Color("#fff8ed").lerp(Color("#e8eef1"),atmosphere_weather*0.45)
	sun.light_color=day_color.lerp(Color("#e8ae7e"),dusk_amount*0.70).lerp(Color("#93aad8"),night)
	env.ambient_light_energy=lerpf(0.48-0.03*atmosphere_snow-0.08*atmosphere_storm,0.225,night)
	sun.light_energy=RendererStyle.directional_energy(sun.light_energy,env.ambient_light_energy,night,sun.shadow_enabled,renderer_device,lighting_trial)
	if renderer_device and lighting_trial:
		env.ambient_light_energy=RendererStyle.trial_ambient(env.ambient_light_energy,night)
	env.ambient_light_color=Color("#edf3f4").lerp(Color("#e3ecf0"),atmosphere_weather*0.35).lerp(Color("#96afd8"),night)
	env.background_color=Color("#9dbbd0").lerp(Color("#b8cbd1"),atmosphere_weather*0.62).lerp(Color("#202d48"),night)
	sun.rotation_degrees=Vector3(-52+24*dusk_amount,-34,0)
	env.fog_enabled=true
	# Light distant haze, never an opaque grey veil over the nearby town.
	# Snow remains a material/weather effect independent of camera projection.
	env.fog_density=atmosphere_fog
	env.fog_light_color=Color("#d5e3e5").lerp(env.background_color,0.32).lerp(Color("#758598"),atmosphere_storm*0.53).lerp(Color("#273955"),night)
	models.mat.set_shader_parameter("relief_lighting",float(is_relief()))
	models.mat.set_shader_parameter("dusk",night)
	models.mat.set_shader_parameter("snow",atmosphere_snow)
	models.mat.set_shader_parameter("wetness",atmosphere_wetness)
	models.mat.set_shader_parameter("wind_strength",0.0 if animations_disabled else atmosphere_wind)
	models.mat.set_shader_parameter("cloud_cover",atmosphere_clouds)
	models.mat.set_shader_parameter("cloud_drift",storm_fx.drift)
	models.water_mat.set_shader_parameter("cloud_cover",atmosphere_clouds)
	models.water_mat.set_shader_parameter("cloud_drift",storm_fx.drift)
	models.water_mat.set_shader_parameter("dusk",night)
	models.mat.set_shader_parameter("holiday_glow",smoothstep(0.08,0.8,night))
	models.water_mat.set_shader_parameter("rain_amount",atmosphere_rain)

func _chunk_in_frustum(key:Vector2i,planes:Array[Plane])->bool:
	var lo:=Vector3(key.x*CHUNK-1,-1,key.y*CHUNK-1)
	var hi:=lo+Vector3(CHUNK+2,24,CHUNK+2)
	for plane in planes:
		var p:=Vector3(lo.x if plane.normal.x>0 else hi.x,lo.y if plane.normal.y>0 else hi.y,lo.z if plane.normal.z>0 else hi.z)
		if plane.distance_to(p)>0:return false
	return true

func _update_chunks(region:Rect2i,center:Vector2i,t:int):
	var first:=region.position/CHUNK
	var last:=(region.end-Vector2i.ONE)/CHUNK
	var wanted:=Rect2i(first,last-first+Vector2i.ONE)
	var updated:=dirty and t-last_update>245 and pending_chunks.is_empty()
	var changed:=wanted!=chunk_region
	if changed:
		for key:Vector2i in chunks.keys():
			if not wanted.has_point(key):
				chunks[key].node.hide()
				chunks[key].node.queue_free()
				chunks.erase(key)
				pick_boxes.erase(key)
		for key:Vector2i in pending_chunks.keys():
			if not wanted.has_point(key):pending_chunks.erase(key)
	if changed or updated or chunks.is_empty():
		for z in range(first.y,last.y+1):
			for x in range(first.x,last.x+1):
				var key:=Vector2i(x,z)
				if updated or not chunks.has(key):pending_chunks[key]=true
		if updated:
			dirty=false
			last_update=t
		chunk_region=wanted
	# Re-prioritize when new work arrives or the camera moves to another
	# chunk. New visible terrain is always rendered before peripheral work.
	var center_key:=center/CHUNK
	if changed or updated or center_key!=priority_center or (pending_order.is_empty() and not pending_chunks.is_empty()):
		priority_center=center_key
		pending_order.assign(pending_chunks.keys())
		var priorities:Dictionary={}
		var planes:=camera.get_frustum()
		for key in pending_order:
			priorities[key]=key.distance_squared_to(center_key)+(0 if _chunk_in_frustum(key,planes) else 1000000)
		pending_order.sort_custom(func(a:Vector2i,b:Vector2i):return priorities[a]<priorities[b])
	var start:=Time.get_ticks_usec()
	while not pending_order.is_empty():
		var key:Vector2i=pending_order.pop_front()
		if not pending_chunks.has(key):continue
		pending_chunks.erase(key)
		refresh_chunk(key)
		# Synchronously fill the initial loading view and preserve the
		# existing fast flat-map path. Relief panning/zooming is budgeted.
		if is_relief() and not initial_chunk_view and Time.get_ticks_usec()-start>=RELIEF_CHUNK_BUDGET_US:break
	initial_chunk_view=false
	last_region=region

func update_view():
	if not visible or map_size<=0:return
	if is_instance_valid(property_overlay):property_overlay.visible=property_view
	var t:=Time.get_ticks_msec()
	var delta:=0.0 if previous_view_ms<0 else clampf((t-previous_view_ms)/1000.0,0.0,0.25)
	previous_view_ms=t
	advance_atmosphere(delta)

	# Automatically skip fine normal waves/foam/rain detail at distant zoom.
	var pixels_per_tile:=get_viewport().get_visible_rect().size.y/maxf(1.0,camera.size) if camera.projection==Camera3D.PROJECTION_ORTHOGONAL else get_viewport().get_visible_rect().size.y/maxf(1.0,camera.position.distance_to(focus))
	models.water_mat.set_shader_parameter("detail",1.0 if water_detail>0 and pixels_per_tile>=[999.0,26.0,17.0,11.0][water_detail] else 0.0)
	# Low retains inexpensive moving ripples at normal city zoom.
	models.water_mat.set_shader_parameter("basic_motion",1.0 if pixels_per_tile>=8.0 else 0.0)
	var far_view:=not is_relief() and not fly and camera.projection==Camera3D.PROJECTION_ORTHOGONAL and get_viewport().get_visible_rect().size.y/maxf(1.0,camera.size)<=8.0 and is_instance_valid(overview)
	if distant_overview!=far_view:
		distant_overview=far_view
		clear_chunks()
		for actor in actors: actor.hide()
		for effect in effects: effect.hide()
		for badge in power_badges:badge.hide()
		last_update=-1000
		last_actor=-1000
		last_region=Rect2i()
	if is_instance_valid(overview):
		# Preserve the readability of the simplified strategic map at extreme zoom.
		overview.material_override.disable_fog=distant_overview
		overview.material_override.albedo_color=Color.WHITE.lerp(Color("#c7d4df"),snow*0.4) if distant_overview else Color.WHITE
	# Hysteresis prevents repeated rebuilds at the exact LOD threshold.
	relief_lod=is_relief() and pixels_per_tile<=([13.0,10.0,7.5,5.5][terrain_detail]+(1.0 if relief_lod else 0.0))
	var flags:=int(hide_buildings)+layer*2+64*int(flat_planning)+128*int(relief_lod)+256*vegetation_detail
	if last_flags!=flags:
		if is_relief() and last_flags>=0 and ((last_flags^flags)&64)==0:
			# Keep existing terrain visible while layer/LOD changes are
			# applied to scenery using the normal chunk budget.
			dirty=true
		else:clear_chunks()
		last_flags=flags
		last_update=-1000
	var view:=get_viewport().get_visible_rect().size
	var radius:=clampi(ceili(distance*1.9),40,74) if not fly else 52
	if camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
		radius=clampi(ceili(4+camera.size*0.5*Vector2(view.x/view.y,1.0/sin(pitch)).length()),22,80)
	if is_relief() and relief_lod:radius=mini(map_size,ceili(camera.size*1.7))
	var center:=center_tile()
	var region:=Rect2i(center-Vector2i.ONE*radius,Vector2i.ONE*(radius*2+1)).intersection(Rect2i(0,0,map_size,map_size))
	if not distant_overview:
		_update_chunks(region,center,t)
	if not distant_overview and t-last_actor>=65:
		var actor_radius:=mini(radius,32)
		_traffic(Rect2i(center-Vector2i.ONE*actor_radius,Vector2i.ONE*(actor_radius*2+1)),region)
		last_actor=t
	winter.update_scene(self,delta)
	var fingerprint:=hash([show_districts,districts,mayor_zone_start,mayor_zone_end,survey_group,region if survey_group else 0])
	if fingerprint!=overlay_hash:
		overlay_hash=fingerprint
		for child in overlays.get_children():child.queue_free()
		if show_districts:
			for d:Dictionary in districts:
				_district_outline(d.start,d.end,Color(DISTRICT_COLORS[d.type],0.55))
			if mayor_zone_start!=INVALID_TILE:
				_district_outline(mayor_zone_start,mayor_zone_end,Color(DISTRICT_COLORS[9],0.55))
		if survey_group:
			var deposits:PackedInt32Array=engine.deposit_tiles(region,survey_group)
			for i in range(0,deposits.size(),3):
				var tile:=Vector2i(deposits[i],deposits[i+1])
				var ink:=Color(0.48,0.80,0.90,0.44) if survey_group==98 else (Color(1.0,0.61,0.19,0.48) if deposits[i+2] else Color(0.94,0.83,0.31,0.39))
				_overlay(tile,tile,ink)
	marker.visible=not route_marker.visible and not relief_route.visible and not fly and hover.x>=1 and hover.y>=1 and hover.x<map_size-1 and hover.y<map_size-1
	if marker.visible:
		var origin:=hover-Vector2i.ONE*(footprint/2) if centered_footprint else hover
		var a:=origin if zone_start==INVALID_TILE else hover.min(zone_start)
		var b:=origin+Vector2i.ONE*(footprint-1) if zone_start==INVALID_TILE else hover.max(zone_start)
		marker.position=Vector3((a.x+b.x)*0.5,0.075,(a.y+b.y)*0.5)
		marker.scale=Vector3(b.x-a.x+0.975,0.017,b.y-a.y+0.975)
		marker.material_override.albedo_color=Color(DISTRICT_COLORS[zone_type],0.32) if zone_type>0 and can_place else (Color(0.19,0.88,0.13,0.42) if can_place else Color(1,0.24,0.14,0.48))
		if is_relief():
			var ink:Color=marker.material_override.albedo_color
			var k:=hash([a,b,ink])
			if terrain_marker_key!=k:
				var tiles:Array[Vector2i]=[]
				var inks:Array[Color]=[]
				for z in range(maxi(0,a.y),mini(map_size-1,b.y)+1):
					for x in range(maxi(0,a.x),mini(map_size-1,b.x)+1):
						tiles.append(Vector2i(x,z))
						inks.append(ink)
				terrain_marker.mesh=_colored_surface(tiles,inks,0.105)
				terrain_marker_key=k
			terrain_marker.show()
			marker.hide()
			return
	terrain_marker.hide()

var property_view:=false
var property_overlay:MeshInstance3D

func set_property_overlay(tex:Texture2D):
	if property_overlay==null:
		property_overlay=MeshInstance3D.new()
		add_child(property_overlay)
		property_overlay.mesh=PlaneMesh.new()
		property_overlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=_marker_material(Color.WHITE)
		material.no_depth_test=false
		material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		property_overlay.material_override=material
	if is_relief():
		var img:=tex.get_image()
		var key:=hash([img.get_data(),terrain_revision])
		if key!=property_key:
			property_key=key
			var tiles:Array[Vector2i]=[]
			var inks:Array[Color]=[]
			var region:=Rect2i(0,0,map_size,map_size)
			for z in region.size.y:
				for x in region.size.x:
					var ink:=img.get_pixel(x,z)
					if ink.a>0.001:
						tiles.append(Vector2i(x,z))
						inks.append(ink)
			property_overlay.mesh=_colored_surface(tiles,inks,0.075) if not tiles.is_empty() else ArrayMesh.new()
			property_overlay.position=Vector3.ZERO
			property_overlay.material_override.albedo_texture=null
			property_overlay.material_override.vertex_color_use_as_albedo=true
		property_overlay.visible=property_view
		return
	property_key=-1
	if not property_overlay.mesh is PlaneMesh:property_overlay.mesh=PlaneMesh.new()
	property_overlay.material_override.vertex_color_use_as_albedo=false
	property_overlay.material_override.albedo_texture=tex
	property_overlay.mesh.size=Vector2.ONE*map_size
	property_overlay.position=Vector3((map_size-1)*0.5,0.075,(map_size-1)*0.5)
	property_overlay.visible=property_view

var overview:MeshInstance3D
func set_overview(tex:Texture2D):
	if overview==null:
		overview=MeshInstance3D.new()
		add_child(overview)
		overview.mesh=PlaneMesh.new()
		overview.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=StandardMaterial3D.new()
		material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		overview.material_override=material
	if overview.material_override.albedo_texture!=tex:
		overview.material_override.albedo_texture=tex
		overview.mesh.size=Vector2.ONE*map_size
		overview.position=Vector3((map_size-1)*0.5,-0.16,(map_size-1)*0.5)

var last_height:=0.0
func _rescale():
	var height:=get_viewport().get_visible_rect().size.y
	if last_height>0 and height>0 and camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
		distance=clampf(distance*height/last_height,1.4,115)
		_sync()
	if height>0: last_height=height

func _animate_buildings():
	var keep:Dictionary={}
	if not hide_buildings:
		for chunk in chunks.values():
			var d:PackedInt32Array=chunk.data
			for i in range(0,d.size(),7):
				var id:=d[i+3]
				if id not in [24,49,78]:continue
				var key:=Vector2i(d[i],d[i+1])
				var span:=float(d[i+4])
				var obj:MeshInstance3D
				if animated_buildings.has(key):obj=animated_buildings[key]
				else:
					obj=MeshInstance3D.new()
					add_child(obj)
					animated_buildings[key]=obj
				# Turbine phases are from the simulation, the wheel moves only
				# when operating frames indicate an occupied/active park.
				var phase:=int(visual_time / 100.0)%24 if not animations_disabled and (d[i+5]&64)!=0 else 0
				obj.mesh=models.get_mesh(id,phase)
				obj.position=Vector3(key.x+(span-1)*0.5,surface_height(key.x,key.y),key.y+(span-1)*0.5)
				obj.scale=Vector3.ONE*span
				keep[key]=true
	for key in animated_buildings.keys():
		if not keep.has(key):
			animated_buildings[key].queue_free()
			animated_buildings.erase(key)


func _fx(i:int,id:int,v:int,pos:Vector3,span:float,angle:=0.0):
	if i==effects.size():
		var node:=MeshInstance3D.new()
		add_child(node)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		effects.append(node)
	var obj:=effects[i]
	obj.mesh=models.get_mesh(id,v)
	obj.position=pos
	obj.scale=Vector3.ONE*span
	obj.rotation.y=angle
	obj.show()

func _update_power_badges(region:Rect2i):
	var count:=0
	if not hide_buildings and layer==0:
		if power_badge_texture==null:
			var img:=Image.new()
			img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><rect x="3" y="3" width="58" height="58" rx="8" fill="#172527" stroke="#ffdd63" stroke-width="3"/><path d="M36 8 17 35h14l-4 21 21-31H33z" fill="#ffdf54"/></svg>')
			power_badge_texture=ImageTexture.create_from_image(img)
		for chunk in chunks.values():
			var d:PackedInt32Array=chunk.data
			for i in range(0,d.size(),7):
				if not (d[i+5]&8192):continue
				if not region.has_point(Vector2i(d[i],d[i+1])):continue
				if count==power_badges.size():
					var badge:=Sprite3D.new()
					badge.texture=power_badge_texture
					badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
					badge.pixel_size=0.0058
					badge.shaded=false
					badge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(badge)
					power_badges.append(badge)
				var span:=float(d[i+4])
				var h:=models.get_mesh(d[i+3]).get_aabb().end.y*span
				power_badges[count].position=Vector3(d[i]+(span-1)*0.5,h+0.20+surface_height(d[i],d[i+1]),d[i+1]+(span-1)*0.5)
				power_badges[count].show()
				count+=1
	for i in range(count,power_badges.size()):power_badges[i].hide()

func _holiday_and_aircraft(fx:int,region:Rect2i)->int:
	if hide_buildings:return fx
	for chunk in chunks.values():
		var d:PackedInt32Array=chunk.data
		for i in range(0,d.size(),7):
			var id:=d[i+3]
			if id in [0,1,21,35,42,43,44,45]:continue
			if not (d[i+5]&96) and id not in [26,25,98]:continue
			var p:=Vector2i(d[i],d[i+1])
			if not region.has_point(p):continue
			var span:=float(d[i+4])
			var pos:=Vector3(p.x+(span-1)*0.5,surface_height(p.x,p.y),p.y+(span-1)*0.5)
			if id==26:
				var playing:=not animations_disabled and people_visible and atmosphere_darkness<0.46 and (d[i+5]&64)!=0
				_fx(fx,421,int(visual_time/90.0)%24 if playing else 24,pos+Vector3(-0.29,0.035,0.34)*span,span)
				fx+=1
				if playing:
					for k in 2:
						_fx(fx,301 if k==0 else 308,int(visual_time/100.0+k*4)%8,pos+Vector3(-0.18+0.08*sin(visual_time/800.0+k),0.035,0.38+k*0.07)*span,0.64)
						fx+=1
			if (d[i+5]&32)!=0 and people_visible:
				for j in 9:
					var phase:=(0.0 if animations_disabled else visual_time/900.0)+j*0.73
					var offset:=Vector3((j%5-2)*0.19+sin(phase)*0.07,0.04,span*0.49+floori(j/5.0)*0.17+cos(phase)*0.035)
					_fx(fx,422 if j%3!=0 else 308,0 if animations_disabled else int(visual_time/100.0+j)%8,pos+offset,1.0,PI/2.0+sin(phase)*0.25)
					fx+=1
			if id==14 and (d[i+5]&64)!=0:
				_fx(fx,406,0 if animations_disabled else int(visual_time/130.0)%12,pos+Vector3(0.261,0.011,0.134)*span,span)
				fx+=1
				if not animations_disabled:
					_fx(fx,400,int(visual_time/155.0)%8,pos+Vector3(0.313,0.101,-0.045)*span,span*0.177)
					fx+=1
			if id==25 and d[i+6]<5:
				var lift:=int(work_time/99.0+p.x+p.y)%32 if not animations_disabled and (d[i+5]&64)!=0 else 0
				_fx(fx,416,lift,pos,span)
				fx+=1
			if (d[i+5]&64)!=0:
				var step:=int(work_time/85.0)+p.x+p.y if not animations_disabled else 0
				if id in [8,15,97]:
					var h:=0.50 if id==15 else (0.66 if id==8 else 0.387)
					var cable:=Vector3(-0.258,h,0.078).lerp(Vector3(0.171,0.169,0.11),0.49-0.39*cos(step*TAU/48))
					_fx(fx,417,0,pos+cable*span,span)
					fx+=1
				elif id==27:
					_fx(fx,418,step%16,pos,span)
					fx+=1
				elif id==98:
					_fx(fx,419,step%32,pos,span)
					fx+=1
				elif id==81:
					_fx(fx,420,step%16,pos+Vector3(0.228,0.116,0.299)*span,span)
					fx+=1
				for vent in ([] if animations_disabled else STACKS.get(id,[])):
					_fx(fx,400,int(visual_time/170.0+p.x)%8,pos+vent*span,span*0.22)
					fx+=1
			elif id==98:
				_fx(fx,419,0,pos,span)
				fx+=1
			if not animations_disabled and id in [17,79] and (d[i+5]&64)!=0:
				var angle:float=(1-d[i+6])*PI*0.5
				var phase:=sin(visual_time/1800.0+p.x)
				var local:=Vector3(phase*0.24,0.06,0.35).rotated(Vector3.UP,angle)
				_fx(fx,301,int(visual_time/125.0)%8,pos+local*span,0.92,angle+(0.0 if cos(visual_time/1800.0+p.x)>0 else PI))
				fx+=1
			if id==28 and (d[i+5]&64)!=0:
				_fx(fx,407,0 if animations_disabled else int(work_time/85.0)%16,pos+Vector3(0.31,0.099,0.34)*span,span*0.67)
				fx+=1
			if not animations_disabled and id==5 and (d[i+5]&64)!=0:
				var phase:=visual_time/1000.0+p.x*0.7
				_fx(fx,301,int(visual_time/125.0)%8,pos+Vector3(sin(phase*0.38)*0.31,0.02,0.22)*span,1.0,0.0 if cos(phase*0.38)>0 else PI)
				fx+=1
			if not animations_disabled and id==76 and (d[i+5]&64)!=0:
				# Visible aircraft make a closed approach/departure orbit around
				# the airport; keep the whole flight in the real 3D world.
				var a:=fposmod(visual_time/26000.0+p.x*0.01,1.0)*TAU
				var plane:=pos+Vector3(cos(a)*7.0,1.0+(1.0-cos(a))*1.8,sin(a)*7.0)
				_fx(fx,405,0,plane,1.0,-a-PI/2)
				fx+=1
	return fx

# Native midnight mystery: one visitor, never a decorative random event.
func _castle_visitor(fx:int,region:Rect2i)->int:
	if animations_disabled or hide_buildings or not people_visible or atmosphere_darkness<0.60 or castle_tile==INVALID_TILE or castle_visit==INVALID_TILE:return fx
	var t:=fposmod(visual_time,30000.0)/1000.0
	if t>=22.0:return fx
	var home:Dictionary=engine.inspect_tile(castle_visit)
	var castle:Dictionary=engine.inspect_tile(castle_tile)
	if int(home.get("residents",0))<=0 or castle.get("id",0)!=114:return fx
	var span:=float(home.get("size",2))
	var door:=Vector3(castle_visit.x+(span-1)*0.5,surface_height(castle_visit.x,castle_visit.y)+0.04,castle_visit.y+span-0.48)
	var start:=Vector3(castle_tile.x+2,surface_height(castle_tile.x,castle_tile.y)+2.8,castle_tile.y+2)
	if t>=8.0 and t<14.0:
		if region.has_point(castle_visit):
			_fx(fx,424,int(t*12)%8,door,1.0,PI)
			return fx+1
		return fx
	var f:=t/8.0 if t<8.0 else 1.0-(t-14.0)/8.0
	var pos:=start.lerp(door,f)
	pos.y=maxf(pos.y,surface_height(pos.x,pos.z)+0.45)+sin(f*PI)*0.85
	if region.has_point(Vector2i(roundi(pos.x),roundi(pos.z))):
		_fx(fx,423,int(t*18)%8,pos,1.0,atan2(start.z-door.z,door.x-start.x)+(PI if t>=14.0 else 0.0))
		return fx+1
	return fx
