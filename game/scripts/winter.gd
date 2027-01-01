# SPDX-License-Identifier: GPL-2.0-or-later
# World-space seasonal props. No changes to construction, economy or pathfinding.
extends Node3D

const ROADS := [7,11,46,47]
const HOMES := [4,36,37,38,39,40,64,65,66,101,102,103,104,106]
const DECORATED := [6,14,53,54,62,67,68,69,90,91,92,107,108,109,110,207]
const OCCUPIED_HOME := 4096
const SEASON_COLORS := [Color("#ff735d"),Color("#ffdc86"),Color("#78e9b4"),Color("#82c8ff"),Color("#ffb8d1")]
var props := Node3D.new()
var moving := Node3D.new()
var children:Array[Vector3]=[]
var child_nodes:Array[MeshInstance3D]=[]
var snowballs:Array[MeshInstance3D]=[]
var glow_points:Array=[]
var counts:Dictionary={}
var refresh_elapsed:=10.0
var last_signature:=0
var has_signature:=false
var play_seconds:=0.0
const MAX_PLAY_SCENES:=32
var santa_wait:=0.0
var santa_elapsed:=-1.0
var santa_origin:=Vector3.ZERO
var santa_heading:=Vector3.RIGHT
var santa_extent:=20.0
var santa:=MeshInstance3D.new()
var local_rng:=RandomNumberGenerator.new()
var glow_mat:=StandardMaterial3D.new()
var ball_mesh:=SphereMesh.new()
var camera_halo_texture:ImageTexture

func _ready():
	add_child(props)
	add_child(moving)
	moving.add_child(santa)
	santa.hide()
	santa.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	local_rng.randomize()
	ball_mesh.radius=0.028
	ball_mesh.height=0.056
	var white:=StandardMaterial3D.new()
	white.albedo_color=Color("#edf4f9")
	ball_mesh.material=white
	# Compatibility renderer: actual luminous bulbs, plus a soft additive halo
	# on every visible lamp. Does not require a high-end renderer or bloom setting.
	var image:=Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var r:=Vector2(x-23.5,y-23.5).length()/23.5
			var opacity:=exp(-r*r*7.0)*(1.0-smoothstep(0.66,1.0,r))
			image.set_pixel(x,y,Color(1,1,1,opacity))
	camera_halo_texture=ImageTexture.create_from_image(image)
	glow_mat.albedo_texture=camera_halo_texture
	glow_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	glow_mat.no_depth_test=false
	glow_mat.disable_fog=false
	glow_mat.vertex_color_use_as_albedo=true
	halos.material_override=glow_mat
	halos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halos)

func _clear_props():
	for node in props.get_children():
		props.remove_child(node)
		node.queue_free()
	counts.clear()
	children.clear()
	glow_points.clear()
	light_count=0

func reset():
	has_signature=false
	refresh_elapsed=10.0
	santa_elapsed=-1
	play_seconds=0.0
	santa_wait=0
	santa.hide()
	_clear_props()
	_hide_motion()

func _hide_motion():
	for node in child_nodes:node.hide()
	for node in snowballs:node.hide()
	halos.hide()

func _sample(tile:Vector2i)->int:
	# Same unsigned hash and decorative odds as Preview 39 GameViewEffects.
	var sample:int=((tile.x*2246822519)^(tile.y*3266489917))&0xffffffff
	return (sample^(sample>>15))%47

func _add(groups:Dictionary,id:int,variant:int,pos:Vector3,span:float,angle:=0.0):
	var key:=Vector2i(id,variant)
	if not groups.has(key):groups[key]=[]
	groups[key].append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*span),pos))
	counts[id]=int(counts.get(id,0))+1

func _light(pos:Vector3,style:int):
	glow_points.append([pos,SEASON_COLORS[posmod(style,5)]])

func _settled(tile:Vector2i,settlement:Dictionary)->bool:
	for z in range(-3,4):
		for x in range(-3,4):
			if settlement.has(tile+Vector2i(x,z)):return true
	return false

# Choose a free land tile next to an occupied home. Native used/building,
# road and water cells are never candidates. On tiny villages with no clear
# adjacent ground use the front of the existing home/park lot instead.
func _play_spot(tile:Vector2i,span:int,open_land:Dictionary,used:Dictionary)->Vector3:
	for j in span:
		for q:Vector2i in [tile+Vector2i(j,span),tile+Vector2i(-1,j),tile+Vector2i(span,j),tile+Vector2i(j,-1)]:
			if open_land.has(q) and not used.has(q):
				used[q]=true
				return Vector3(q.x,0.025,q.y)
	return Vector3(tile.x+(span-1)*0.5,0.045,tile.y+(span-1)*0.5+span*0.40)

func rebuild(city,force:=false):
	var snowy:bool=city.snow>=0.25 or city.weather==4
	var snowmen:bool=city.snow>=0.5
	var night:bool=city.darkness>0.05
	var festive:bool=city.festive
	var people:bool=city.people_visible
	var geometry:Array=[]
	var open_land:Dictionary={}
	for chunk:Dictionary in city.chunks.values():
		var d:PackedInt32Array=chunk.data
		for i in range(0,d.size(),7):
			var id:=d[i+3]
			if snowy and people and id in [0,42] and d[i+2]!=21 and not (d[i+5]&8):
				open_land[Vector2i(d[i],d[i+1])]=true
			if id in [0,21,42,43,44,45]:continue
			# Ignore changing production flags. Only rebuild seasonal geometry
			# when cells, occupancy, parks, network topology or season change.
			geometry.append([d[i],d[i+1],d[i+2],id,d[i+4],d[i+5]&(OCCUPIED_HOME|128),d[i+6] if id in ROADS or id==75 else 0])
	var signature:=hash([festive,snowy,snowmen,night,people,geometry,open_land,city.flat_planning,city.terrain_revision])
	if has_signature and signature==last_signature and not force:return
	has_signature=true
	last_signature=signature
	_clear_props()
	var groups:Dictionary={}
	var settlement:Dictionary={}
	for row:Array in geometry:
		var id:int=row[3]
		if id not in ROADS and id not in [1,9,32,34,48,60,61]:
			settlement[Vector2i(row[0],row[1])]=true
	var fallback_road:=Vector2i(-1,-1)
	var fallback_angle:=0.0
	var best_sample:=1000
	var road_trees:=0
	var play_used:Dictionary={}
	var play_candidates:Array=[]
	for row:Array in geometry:
		var tile:=Vector2i(row[0],row[1])
		var id:int=row[3]
		var span:float=row[4]
		var pos:=Vector3(tile.x,city.surface_height(tile.x,tile.y),tile.y)
		var seed:=tile.x*37+tile.y*19
		var variant:=posmod(seed,5)
		if id in ROADS:
			if int(row[5])&128:
				glow_points.append([pos+Vector3(0.22,0.53,0.38)+Vector3.UP*(city.engine.bridge_height_mm(tile*1000)/1000.0),Color("#ffc47d")])
			if row[2]==21 or (int(row[6])&240)!=0 or not _settled(tile,settlement):continue
			var decor:=_sample(tile)
			var angle:=PI*0.5 if (int(row[6])&5)!=0 else 0.0
			var side:=Vector3(0.41,0.04,0.26).rotated(Vector3.UP,angle)
			if festive and (decor<3 or decor>=7) and decor<best_sample:
				fallback_road=tile
				fallback_angle=angle
				best_sample=decor
			if festive and decor<3:
				road_trees+=1
				_add(groups,403,variant,pos+side,0.64,angle)
				_light(pos+side+Vector3.UP*0.42,variant)
			elif snowmen and decor>=3 and decor<7:
				_add(groups,411,0,pos+side,0.65,angle)
			if festive and (tile.x+tile.y)%(2 if snowy else 3)==0:
				_add(groups,410,variant,pos,1.0,angle)
				_light(pos+Vector3.UP*0.78,variant)
			elif night and (tile.x+tile.y)%3==0 and not (int(row[5])&128):
				_add(groups,412,0,pos+side*Vector3(1,0,1),1.0,angle)
				_light(pos+side+Vector3.UP*0.58,1)
			continue
		if id in [0,1,9,21,32,34,35,42,43,44,45,48,60,61]:continue
		pos+=Vector3(1,0,1)*(span-1.0)*0.5
		if festive and id==75 and row[6]==4:
			_add(groups,403,variant,pos+Vector3.UP*0.11,1.12)
			_light(pos+Vector3.UP*0.77,1)
		elif festive and ((id in HOMES and (int(row[5])&OCCUPIED_HOME)) or id in DECORATED and (id in [6,62,107,108,207] or seed%2==0)):
			# At the entrance/lot perimeter so ornaments remain on buildings
			# even if the player's camera faces a different side.
			var front:=Vector3(0,0.045,span*0.435)
			_add(groups,404,variant,pos+front,minf(span,2.2))
			_light(pos+front+Vector3.UP*0.27*minf(span,2.2),variant)
			if id in HOMES or id in [6,14,53,54,62,107,108,109,110,207]:
				_add(groups,415,id,pos,span)
			if id in [6,62,107,108,207] or seed%5==0:
				var tree_pos:=pos+Vector3(-span*0.37,0.035,span*0.34)
				_add(groups,403,variant,tree_pos,minf(span*0.50,1.1))
				_light(tree_pos+Vector3.UP*0.52,variant)
		if snowy and people and row[2]!=21 and ((id==75 and row[6]==0) or (id in HOMES and (int(row[5])&OCCUPIED_HOME))):
			var spot:=_play_spot(tile,int(span),open_land,play_used)
			play_candidates.append(spot)
			if (id==75 and seed%3==0) or (id in HOMES and seed%4==0):
				children.append(spot)
	# Ensure a small starter city has one playful pair, without spawning them
	# in an empty wilderness or a city with no occupied homes / suitable park.
	if children.is_empty() and not play_candidates.is_empty():
		play_candidates.sort_custom(func(a,b):return a.distance_squared_to(city.focus)<b.distance_squared_to(city.focus))
		children.append(play_candidates[0])
	children.sort_custom(func(a,b):return a.distance_squared_to(city.focus)<b.distance_squared_to(city.focus))
	# Small starting villages must have a visible tree too, even if their
	# coordinate hash happens not to select one of the rare roadside trees.
	if festive and road_trees==0 and fallback_road.x>=0:
		var pos:=Vector3(fallback_road.x,city.surface_height(fallback_road.x,fallback_road.y)+0.04,fallback_road.y)+Vector3(0.41,0,0.26).rotated(Vector3.UP,fallback_angle)
		_add(groups,403,0,pos,0.64,fallback_angle)
		_light(pos+Vector3.UP*0.42,1)
	for key:Vector2i in groups:
		var rows:Array=groups[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=city.models.get_mesh(key.x,key.y)
		mm.instance_count=rows.size()
		for i in rows.size():mm.set_instance_transform(i,rows[i])
		var instance:=MultiMeshInstance3D.new()
		instance.multimesh=mm
		props.add_child(instance)
	counts[413]=children.size()
	_build_lights(city)

func _animate_children(city):
	var n:=mini(children.size(),MAX_PLAY_SCENES)
	for i in n:
		var center:Vector3=children[i]
		center.y+=city.surface_height(center.x,center.z)
		var time:=play_seconds+i*0.73
		var turn:=int(time/1.65)%2
		var phase:=fposmod(time,1.65)/1.65
		for k in 2:
			var slot:=i*2+k
			if slot>=child_nodes.size():
				var child:=MeshInstance3D.new()
				moving.add_child(child)
				child_nodes.append(child)
			var child:=child_nodes[slot]
			var pose:=7
			if k==turn:pose=clampi(int(phase*8),0,7)
			elif phase>0.43 and phase<0.81:pose=6 if phase>0.62 else 5
			child.mesh=city.models.get_mesh(413,pose+k*8)
			var dodge:=sin(clampf((phase-0.43)/0.38,0.0,1.0)*PI)*0.085 if k!=turn else 0.0
			child.position=center+Vector3((k*2-1)*0.28,0,dodge)
			child.rotation.y=PI*0.5 if k==0 else -PI*0.5
			child.scale=Vector3.ONE*0.84
			child.show()
		if i>=snowballs.size():
			var ball:=MeshInstance3D.new()
			ball.mesh=ball_mesh
			ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			moving.add_child(ball)
			snowballs.append(ball)
		# Windup, hand release and a clearly visible parabolic arc. Swap
		# partners each turn. The ball returns in the other player's hand.
		var flight:=clampf((phase-0.33)/0.39,0,1)
		var direction:=1.0 if turn==0 else -1.0
		snowballs[i].position=center+Vector3(lerpf(-0.17,0.17,flight)*direction,0.22+sin(flight*PI)*0.23,0)
		snowballs[i].visible=phase>0.30 and phase<0.77
	for i in range(n*2,child_nodes.size()):child_nodes[i].hide()
	for i in range(n,snowballs.size()):snowballs[i].hide()

# Cache a small world-space irradiance field, shared by ground, roads and
# facades. No dependence on camera distance or per-object light limits.
var light_map:ImageTexture
var halos:=MultiMeshInstance3D.new()
var light_count:=0
const DENSITY:=2

func _build_lights(city):
	var n:int=city.map_size*DENSITY
	var image:=Image.create(n,n,false,Image.FORMAT_RGB8)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*0.65
	mm.mesh=quad
	light_count=glow_points.size()
	mm.instance_count=light_count
	for i in light_count:
		var p:Vector3=glow_points[i][0]
		var hue:Color=glow_points[i][1]
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		mm.set_instance_color(i,hue)
		var center:=(Vector2(p.x,p.z)+Vector2.ONE*0.5)*DENSITY-Vector2.ONE*0.5
		var tint:=hue.lerp(Color("#ffd798"),0.56)
		for y in range(maxi(0,roundi(center.y)-3),mini(n,roundi(center.y)+4)):
			for x in range(maxi(0,roundi(center.x)-3),mini(n,roundi(center.x)+4)):
				var d2:=center.distance_squared_to(Vector2(x,y))
				if d2>=12.25:continue
				var gain:=0.88*exp(-d2*0.36)*(1.0-smoothstep(7.0,12.25,d2))
				image.set_pixel(x,y,(image.get_pixel(x,y)+tint*gain).clamp())
	halos.multimesh=mm
	if light_map==null or light_map.get_width()!=n:
		light_map=ImageTexture.create_from_image(image)
	else:light_map.update(image)
	city.models.mat.set_shader_parameter("lamp_field",light_map)
	city.models.mat.set_shader_parameter("lamp_extent",float(city.map_size))

func _update_lights(city):
	var night:=smoothstep(0.08,0.80,city.atmosphere_darkness)
	glow_mat.albedo_color=Color(1,1,1,night*0.87)
	halos.visible=night>0.01 and light_count>0
	city.models.mat.set_shader_parameter("lamp_strength",night if light_count else 0.0)

func advance_santa(city,delta:float):
	# Same 8–15 minute initial / 20–35 minute repeat windows as Preview 39.
	# Real-time only; not stored or tied to simulation ticks/game speed.
	if not city.festive:
		santa_wait=0
		santa_elapsed=-1
		santa.hide()
		return
	if santa_wait<=0 and santa_elapsed<0:santa_wait=local_rng.randf_range(480,900)
	if santa_elapsed<0:
		santa_wait-=delta
		if santa_wait<=0:
			santa_elapsed=0
			santa_wait=local_rng.randf_range(1200,2100)
			santa_origin=city.focus
			santa_extent=clampf(city.distance*1.5,13.0,32.0)
			santa_heading=Vector3(cos(city.yaw),0,-sin(city.yaw))
	if santa_elapsed<0:return
	santa_elapsed+=delta
	if santa_elapsed>=16.5:
		santa_elapsed=-1
		santa.hide()
		return
	var t:=santa_elapsed/16.5
	santa.position=santa_origin+santa_heading*lerpf(-santa_extent,santa_extent,t)+Vector3.UP*(4.0+0.7*sin(t*PI)+0.14*sin(t*26))
	santa.rotation.y=atan2(-santa_heading.z,santa_heading.x)
	santa.mesh=city.models.get_mesh(414,int(santa_elapsed*10.5)%8)
	santa.show()

func update_scene(city,delta:float):
	var enabled:bool=not city.distant_overview and not city.hide_buildings and not city.property_view and city.layer==0
	visible=enabled
	if city.animations_disabled:
		santa.hide()
	else:
		advance_santa(city,delta)
		play_seconds+=maxf(delta,0.0)
	if not enabled:
		city.models.mat.set_shader_parameter("lamp_strength",0.0)
		_hide_motion()
		return
	refresh_elapsed+=delta
	if refresh_elapsed>=0.40 or not has_signature:
		refresh_elapsed=0
		rebuild(city)
	_update_lights(city)
	if not city.animations_disabled and city.atmosphere_darkness<0.46 and city.people_visible:
		_animate_children(city)
	else:
		for node in child_nodes:node.hide()
		for node in snowballs:node.hide()
