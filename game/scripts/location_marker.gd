# SPDX-License-Identifier: GPL-2.0-or-later
# Project the parcel each frame so the marker survives camera and chunk changes.
extends Control

var camera:Camera3D
var parcel:Rect2
var terrain:Node
const GOLD:=Color("#ffd158")
const INK:=Color("#452e18")

func mark(view:Camera3D,origin:Vector2i,width:int,map:Node=null):
	camera=view
	terrain=map
	parcel=Rect2(Vector2(origin)-Vector2.ONE*0.5,Vector2.ONE*width)
	show()
	queue_redraw()

func _process(_delta:float):
	if visible:queue_redraw()

func _draw():
	if not is_instance_valid(camera) or not camera.current:return
	var points:=PackedVector2Array()
	for corner:Vector2 in [parcel.position,Vector2(parcel.end.x,parcel.position.y),parcel.end,Vector2(parcel.position.x,parcel.end.y),parcel.position]:
		var world:=Vector3(corner.x,0.06,corner.y)
		if is_instance_valid(terrain):
			var sample:=corner.lerp(parcel.get_center(),0.001)
			world.y+=terrain.surface_height(sample.x,sample.y)
		if camera.is_position_behind(world):return
		points.append(camera.unproject_position(world))
	draw_polyline(points,INK,5,true)
	draw_polyline(points,GOLD,2.5,true)
	var tip:=points[0]
	for p in points:
		if p.y<tip.y:tip=p
	var arrow:=PackedVector2Array()
	for offset:Vector2 in [Vector2(0,-3),Vector2(-11,-16),Vector2(-5,-16),Vector2(-5,-31),Vector2(5,-31),Vector2(5,-16),Vector2(11,-16)]:
		arrow.append(tip+offset)
	draw_colored_polygon(arrow,GOLD)
	arrow.append(arrow[0])
	draw_polyline(arrow,INK,1.8,true)
