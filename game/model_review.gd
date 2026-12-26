extends SceneTree
# Export the actual Godot triangle meshes for offline art review.
func _initialize():
	var models=load("res://scripts/models.gd").new()
	var result:Dictionary={}
	for id in [1111,0,14,1140,1141,406,400,1150,4,36,37,38,39,40,41,3,5,6,7,11,22,26,30,43,44,45,10,12,106,107,108,109,110,101,102,301,304,305,300]:
		var m:ArrayMesh
		if id in [1140,1141]:m=models.get_mesh(14,id-1139)
		elif id==1150:m=models.get_mesh(5,2)
		else: m=models.get_mesh(11 if id==1111 else id,15 if id==1111 else (5 if id in [7,11] else 0))
		var arrays:Array=m.surface_get_arrays(0)
		var verts:Array=[]
		var colors:Array=[]
		for v in arrays[Mesh.ARRAY_VERTEX]:verts.append([v.x,v.y,v.z])
		for i in verts.size():
			var rg:Vector2=arrays[Mesh.ARRAY_TEX_UV][i]
			var ba:Vector2=arrays[Mesh.ARRAY_TEX_UV2][i]
			colors.append([rg.x,rg.y,ba.x,ba.y])
		result[str(id)]={"vertices":verts,"indices":Array(arrays[Mesh.ARRAY_INDEX]),"colors":colors}
	var f=FileAccess.open("/tmp/ce_meshes.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	quit()
