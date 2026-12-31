# SPDX-License-Identifier: GPL-2.0-or-later
# Continuous native surface corners. Keep the same diagonal as terrain_height_mm.
extends RefCounted

static func quad(x:float,z:float,h:PackedInt32Array,offset:float=0.0)->Array[Vector3]:
	return [Vector3(x-0.5,h[0]/1000.0+offset,z-0.5),Vector3(x+0.5,h[1]/1000.0+offset,z-0.5),Vector3(x+0.5,h[2]/1000.0+offset,z+0.5),Vector3(x-0.5,h[3]/1000.0+offset,z+0.5)]

static func triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,pigment:Color,overlay:bool=false):
	var n:Vector3=(c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c]:
		st.set_normal(n)
		if overlay: st.set_color(pigment)
		else:
			st.set_uv(Vector2(pigment.r,pigment.g))
			st.set_uv2(Vector2(pigment.b,pigment.a))
		st.add_vertex(p)

static func top(st:SurfaceTool,q:Array[Vector3],pigment:Color,overlay:bool=false):
	triangle(st,q[0],q[1],q[2],pigment,overlay)
	triangle(st,q[0],q[2],q[3],pigment,overlay)

static func wall(st:SurfaceTool,a:Vector3,b:Vector3,lo_a:float,lo_b:float,pigment:Color):
	if a.y<=lo_a+0.0001 and b.y<=lo_b+0.0001:return
	var aa:=Vector3(a.x,minf(a.y,lo_a),a.z)
	var bb:=Vector3(b.x,minf(b.y,lo_b),b.z)
	triangle(st,b,a,aa,pigment)
	triangle(st,b,aa,bb,pigment)

static func offset_at(h:PackedInt32Array,x:float,z:float)->float:
	var u:=clampf(x+0.5,0,1)
	var v:=clampf(z+0.5,0,1)
	return ((1-u)*h[0]+(u-v)*h[1]+v*h[2] if u>=v else (1-v)*h[0]+u*h[2]+(v-u)*h[3])/1000.0
