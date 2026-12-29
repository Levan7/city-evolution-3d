# SPDX-License-Identifier: GPL-2.0-or-later
# Optional 2D art comparison. Uses the same world, simulation frames and camera focus.
extends Control
var world
var saved:Dictionary={}
var count:=0
var cursor:=Polygon2D.new()

func _ready():
	add_child(cursor)
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
uniform float snow=0.;
uniform int visual_season=2;
uniform float dusk=0.;
varying float category;
void vertex(){
	category=COLOR.r;
}
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	vec3 rgb=c.rgb*255.0;
	float light=dot(rgb,vec3(0.3,0.6,0.1));
	float green=smoothstep(-4.,12.,rgb.g-rgb.r)*smoothstep(0.,18.,rgb.g-rgb.b);
	float patch=0.5+0.25*sin(UV.x*33.0+sin(UV.y*19.0))+0.25*cos(UV.y*27.0);
	if(category<0.25){
		float strength=green*(category<0.15 ? 0.45 : 0.85);
		if(visual_season==3) c.rgb=mix(c.rgb,vec3(1.45,0.79+0.35*patch,0.25)*(light/255.),strength);
		if(visual_season==1) c.rgb+=vec3(0.06,0.13,0.02)*strength;
		if(visual_season==0) c.rgb=mix(c.rgb,vec3(0.91,1.03,0.99)*(light/255.),strength);
	}
	float amount=0.0;
	if(category<0.15) amount=150.0+70.0*patch;
	else if(category<0.25) amount=green*(35.0+0.38*light+max(0.,UV.y-0.65)*320.);
	else if(category<0.35) amount=green*(120.0+55.0*patch);
	else if(category<0.45) amount=31.0+42.0*patch;
	else if(category<0.55) amount=20.0+green*max(0.,UV.y-0.31)*170.+(1.-UV.y)*32.;
	vec3 frost=(vec3(184.,193.,201.)+vec3(65.,60.,52.)*(light/255.))/255.;
	c.rgb=mix(c.rgb,frost,snow*clamp(amount,0.,210.)/255.);
	c.rgb*=mix(vec3(1.),vec3(0.49,0.57,0.76),dusk);
	COLOR=c;
}
"""
	material=ShaderMaterial.new()
	material.shader=shader
	hide()

func toggle():
	if visible:
		hide()
		world.yaw=saved.yaw
		world.pitch=saved.pitch
		world.camera.projection=saved.projection
		world.distance=saved.distance
		world.keep_in_city()
	else:
		if world.fly: world.toggle_fly()
		saved={"yaw":world.yaw,"pitch":world.pitch,"projection":world.camera.projection,"distance":world.distance}
		world.yaw=PI/4
		world.pitch=PI/6
		world.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		world.distance=clampf(world.distance,1.4,28)
		world.keep_in_city()
		show()
		queue_redraw()

func _process(_delta):
	if not visible:return
	if world.fly or absf(world.yaw-PI/4)>0.0001 or absf(world.pitch-PI/6)>0.0001 or world.camera.projection!=Camera3D.PROJECTION_ORTHOGONAL or world.distance>28.1:
		hide()
		return
	material.set_shader_parameter("visual_season",world.models.mat.get_shader_parameter("visual_season"))
	material.set_shader_parameter("snow",world.snow)
	material.set_shader_parameter("dusk",world.darkness)
	queue_redraw()

func family(asset:String)->float:
	if asset in ["Green","Desert"]:return 0.1
	if asset.begins_with("Tree"):return 0.2
	if asset in ["Water","ParklandLake"]:return 0.3
	if asset in ["Road","Track","Rail","RoadBridge","TrackBridge","RailBridge"]:return 0.4
	if asset.begins_with("Actor/") or asset in ["HorseTraffic","Bluecar","Fire","GraySmoke","BlackSmoke","PowerLine"]:return 1.0
	return 0.5

func _draw():
	if not visible or not world.visible:return
	var factor:float=size.y*sqrt(2.0)/(128.0*world.camera.size)
	var radius:=ceili((size.x/128.0+size.y/64.0)*0.5/factor)+10
	var region:=Rect2i(world.center_tile()-Vector2i.ONE*radius,Vector2i.ONE*(2*radius+1))
	var rec:PackedInt32Array=world.engine.render_tiles(region,world.hide_buildings,world.layer)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#435544"))
	var zero:Vector2=world.camera.unproject_position(Vector3.ZERO)
	var viewport:=Rect2(Vector2.ZERO,size)
	count=0
	for i in range(0,rec.size(),8):
		var idx:=rec[i+2]
		var pt:=zero+Vector2((rec[i]-rec[i+1])*64+rec[i+4],(rec[i]+rec[i+1])*32+rec[i+5])*factor
		if idx<0:
			for j in 4:
				if rec[i+3]&(1<<j):
					draw_line(pt,pt+Vector2([32,-32,-32,32][j],[16,16,-16,-16][j])*factor,Color("#455564"),12*factor)
			continue
		var frames:Array=world.art.frames[idx]
		if frames.is_empty():continue
		var frame:Array=frames[posmod(rec[i+3],frames.size())]
		var tex:Texture2D=world.art.texture(frame[0])
		if not tex:continue
		var rect:=Rect2(pt+Vector2(-frame[1],32-frame[2])*factor,tex.get_size()*factor)
		if not viewport.intersects(rect):continue
		if absf(factor-1.0)<0.0001:rect.position=rect.position.round()
		draw_texture_rect(tex,rect,false,Color(family(world.art.resources[idx]),1,1))
		count+=1
	cursor.visible=world.marker.visible
	if cursor.visible:
		var point:Vector3=world.marker.position
		var half:Vector3=world.marker.scale*0.5
		var corners:=PackedVector2Array()
		for side in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			corners.append(world.camera.unproject_position(Vector3(point.x+side.x*half.x,0,point.z+side.y*half.z)))
		cursor.polygon=corners
		cursor.color=world.marker.material_override.albedo_color
