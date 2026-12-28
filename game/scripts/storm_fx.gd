# SPDX-License-Identifier: GPL-2.0-or-later
# Presentation only. One cloud layer and one transient, branched 3D lightning
# mesh; authoritative weather/flash timing still comes from the C++ simulation.
extends Node3D

const CLOUD_HEIGHT:=24.0
const BOLT_LIFE:=0.70
const CLOUD_SHADER=preload("res://shaders/cloud_banks.gdshader")
var cloud_mesh:=MeshInstance3D.new()
var cloud_material:=ShaderMaterial.new()
var bolt_mesh:=MeshInstance3D.new()
var core:=StandardMaterial3D.new()
var halo:=StandardMaterial3D.new()
var noise_texture:NoiseTexture2D
var drift:=Vector2.ZERO
var bolt_age:=BOLT_LIFE
var paths:Array[PackedVector3Array]=[]
var last_strike:=-1

func _ready():
	noise_texture=NoiseTexture2D.new()
	var noise:=FastNoiseLite.new()
	noise.seed=39095
	noise.frequency=0.027
	noise.fractal_octaves=4
	noise.fractal_gain=0.52
	noise_texture.width=256
	noise_texture.height=256
	noise_texture.seamless=true
	noise_texture.generate_mipmaps=true
	noise_texture.noise=noise
	cloud_material.shader=CLOUD_SHADER
	cloud_material.set_shader_parameter("cloud_map",noise_texture)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(512,512)
	cloud_mesh.mesh=plane
	cloud_mesh.material_override=cloud_material
	cloud_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud_mesh)
	cloud_mesh.hide()
	for material:StandardMaterial3D in [core,halo]:
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.disable_fog=true
		material.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	# Halo is rendered first, then the bright narrow core.
	core.render_priority=2
	halo.render_priority=1
	bolt_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt_mesh)
	bolt_mesh.hide()

func reset():
	drift=Vector2.ZERO
	bolt_age=BOLT_LIFE
	paths.clear()
	last_strike=-1
	bolt_mesh.hide()

static func clip_fade_width(camera:Camera3D)->float:
	# Keep the soft edge several screen pixels wide even when zoomed out.
	return maxf(6.0,camera.size*0.24) if camera.projection==Camera3D.PROJECTION_ORTHOGONAL else 6.0

func advance(delta:float,camera:Camera3D,cover:float,storm:float,night:float,wind:float,fly:bool):
	# Texture coordinates are stable between camera modes. No weather system
	# state or random number generator belonging to the simulation is touched.
	drift+=Vector2(0.0030,0.0014)*maxf(delta,0.0)*(0.55+wind*1.8)
	cloud_mesh.position=Vector3(camera.position.x,CLOUD_HEIGHT,camera.position.z)
	cloud_mesh.visible=cover>0.035
	cloud_material.set_shader_parameter("cloud_cover",cover)
	cloud_material.set_shader_parameter("storm",storm)
	cloud_material.set_shader_parameter("night",night)
	cloud_material.set_shader_parameter("drift",drift)
	# Below the cloud layer, use full sky opacity; above it the map must stay
	# legible while zoning or placing roads. Fade smoothly near the layer.
	var above:=smoothstep(CLOUD_HEIGHT-2.0,CLOUD_HEIGHT+4.0,camera.position.y)
	cloud_material.set_shader_parameter("view_opacity",lerpf(0.90,0.54 if fly else 0.17,above))
	cloud_material.set_shader_parameter("camera_near",camera.near)
	cloud_material.set_shader_parameter("near_fade_width",clip_fade_width(camera))
	bolt_age=minf(BOLT_LIFE,bolt_age+maxf(delta,0.0))
	bolt_mesh.visible=bolt_age<BOLT_LIFE and not paths.is_empty()
	if bolt_mesh.visible:
		var strength:=flash_strength()
		core.albedo_color=Color(0.89,0.95,1.0,strength*0.96)
		halo.albedo_color=Color(0.52,0.73,1.0,strength*0.25)

func flash_strength()->float:
	# One fast onset and a gentle visible decay, not repeated full-screen flashes.
	return 0.0 if bolt_age>=BOLT_LIFE else clampf(1.0-bolt_age/BOLT_LIFE,0.0,1.0)

func strike(event_id:int,focus:Vector3,map_size:int,camera:Camera3D):
	if event_id<0 or event_id==last_strike or map_size<2:return
	last_strike=event_id
	var rng:=RandomNumberGenerator.new()
	rng.seed=39095+event_id*7919
	var edge:=float(map_size-1)
	var end:=Vector3(clampf(focus.x+rng.randf_range(-6,6),0,edge),0.22,clampf(focus.z+rng.randf_range(-6,6),0,edge))
	var top:=end+Vector3(rng.randf_range(-4,4),CLOUD_HEIGHT-0.22,rng.randf_range(-4,4))
	var trunk:=PackedVector3Array([top])
	for i in range(1,12):
		var t:=float(i)/12.0
		trunk.append(top.lerp(end,t)+Vector3(rng.randf_range(-0.95,0.95),0,rng.randf_range(-0.95,0.95)))
	trunk.append(end)
	paths=[trunk]
	for i in [3,6,8]:
		var start:=trunk[i]
		var side:=Vector3(rng.randf_range(-3.8,3.8),-rng.randf_range(2.2,5.0),rng.randf_range(-3.8,3.8))
		var branch:=PackedVector3Array([start])
		for j in range(1,5):
			branch.append(start+side*float(j)/4.0+Vector3(rng.randf_range(-0.34,0.34),0,rng.randf_range(-0.34,0.34)))
		paths.append(branch)
	var mesh:=ArrayMesh.new()
	for glowing in [true,false]:
		var vertices:=PackedVector3Array()
		var indices:=PackedInt32Array()
		for j in paths.size():
			var path:=paths[j]
			var width:float=(0.21 if glowing else 0.055)*(1.0 if j==0 else 0.53)
			for i in range(path.size()-1):
				var a:=path[i]
				var b:=path[i+1]
				var facing:=camera.basis.z if camera.projection==Camera3D.PROJECTION_ORTHOGONAL else (camera.position-(a+b)*0.5).normalized()
				var side_dir:=(b-a).normalized().cross(facing).normalized()
				if side_dir.length_squared()<0.01:side_dir=camera.basis.x
				var offset:=side_dir*width
				var index:=vertices.size()
				vertices.append_array([a-offset,a+offset,b+offset,b-offset])
				indices.append_array([index,index+1,index+2,index,index+2,index+3])
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,halo if glowing else core)
	bolt_mesh.mesh=mesh
	bolt_age=0.0
	core.albedo_color=Color(0.89,0.95,1.0,0.96)
	halo.albedo_color=Color(0.52,0.73,1.0,0.25)
	bolt_mesh.show()
