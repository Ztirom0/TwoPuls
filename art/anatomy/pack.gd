extends SceneTree
func _initialize():
	var folder:=OS.get_cmdline_user_args()[0]
	for name in ["hull","skull"]:
		var f:=FileAccess.open(folder.path_join(name+".dat"),FileAccess.READ)
		var count:=f.get_32()
		var num:=f.get_32()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		var points:=PackedVector3Array()
		var norms:=PackedVector3Array()
		var colors:=PackedColorArray()
		for i in count:points.append(Vector3(f.get_float(),f.get_float(),f.get_float()))
		for i in count:norms.append(Vector3(f.get_float(),f.get_float(),f.get_float()))
		for i in count:colors.append(Color(f.get_float(),f.get_float(),f.get_float(),f.get_float()))
		var plane:=PackedVector2Array()
		var relief:=PackedVector2Array()
		for p in points:
			plane.append(Vector2(p.x,p.y))
			relief.append(Vector2(p.z,0.))
		data[Mesh.ARRAY_TEX_UV]=plane
		data[Mesh.ARRAY_TEX_UV2]=relief
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_NORMAL]=norms
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_BONES]=f.get_buffer(count*16).to_int32_array()
		data[Mesh.ARRAY_WEIGHTS]=f.get_buffer(count*16).to_float32_array()
		data[Mesh.ARRAY_INDEX]=f.get_buffer(num*4).to_int32_array()
		var model:=ArrayMesh.new()
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var err:=ResourceSaver.save(model,"res://assets/stalker_"+name+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			quit(1)
			return
		print(name," => ",count, " vertices ", model.get_aabb(), " status ",err)
	quit()
