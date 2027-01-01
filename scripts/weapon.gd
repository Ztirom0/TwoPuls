extends RefCounted

# Rounded silhouette shared by the prop and the first-person model.
static func _stock(w,weapon:Node3D):
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous:=PackedVector3Array()
	for ring in [[.091,-.007,.036,.041],[.123,-.008,.038,.045],[.148,-.026,.034,.042],[.18,-.045,.031,.038],[.205,-.054,.031,.031],[.23,-.059,.033,.039],[.299,-.063,.036,.052],[.4,-.067,.041,.061],[.409,-.068,.039,.058]]:
		var contour:=PackedVector3Array()
		for j in 17:
			var a:float=TAU*float(j)/16.
			var x:=cos(a)
			var y:=sin(a)
			contour.append(Vector3(signf(x)*pow(absf(x),.61)*ring[2],ring[1]+signf(y)*pow(absf(y),.61)*ring[3],ring[0]))
			if previous.size() and j>0:
				for v in [previous[j-1],contour[j-1],previous[j],previous[j],contour[j-1],contour[j]]:
					surface.add_vertex(v)
		previous=contour
	surface.index()
	surface.generate_normals()
	var stock:=MeshInstance3D.new()
	stock.mesh=surface.commit()
	stock.material_override=w.paint.rust
	weapon.add_child(stock)

# A battered pump shotgun, displayed in the world and as a separate viewmodel.
static func make(w,parent:Node3D,held:=false)->Node3D:
	var weapon:Node3D=w.group(parent)
	_stock(w,weapon)
	for item in [
		["b","rubber",0,-.069,.412,.084,.124,.021,-.05],
		["b","steel",0,0,.006,.081,.099,.234,0],
		["b","rubber",0,.049,-.003,.064,.022,.227,0],
		["b","rubber",0,-.063,.033,.036,.012,.08,0],
		["b","brass",0,-.053,.041,.013,.028,.012,.36],
		["b","dark",.041,.012,-.015,.004,.046,.128,0],
		["b","brass",.044,.011,-.043,.005,.033,.057,0],
		["b","dark",0,.063,-.08,.054,.027,.05,0],
		["b","warm",0,.077,-.085,.009,.009,.01,0],
		["b","rubber",0,.056,-.59,.024,.044,.032,0],
		["b","warm",0,.081,-.59,.008,.01,.018,0]]:
		w.shape(weapon,item[0],item[1],Vector3(item[2],item[3],item[4]),Vector3(item[5],item[6],item[7]),Vector3(item[8],0,0))
	for data in [["steel",.024,-.36,.044,.55],["dark",.024,-.64,.038,.02],["steel",-.026,-.34,.039,.49],["rubber",-.026,-.58,.043,.046],["rust",-.024,-.282,.082,.23]]:
		w.shape(weapon,"t",data[0],Vector3(0,data[1],data[2]),Vector3(data[3],data[4],data[3]),Vector3(PI/2,0,0))
	for j in 10:
		w.shape(weapon,"t","grip" if w.paint.has("grip") else "rubber",Vector3(0,-.024,-.18-j*.022),Vector3(.084,.009,.084),Vector3(PI/2,0,0))
		w.shape(weapon,"b","steel",Vector3(0,.068,.102-j*.018),Vector3(.066,.008,.009))
	for z in [-.603,-.492,-.148]:
		w.shape(weapon,"t","dark",Vector3(0,.024,z),Vector3(.048,.018,.048),Vector3(PI/2,0,0))
	for s in [-1,1]:
		w.shape(weapon,"b","steel",Vector3(.024*s,.076,.085),Vector3(.012,.029,.019))
		w.shape(weapon,"s","dim",Vector3(.024*s,.084,.096),Vector3.ONE*.005)
		w.shape(weapon,"b","rubber",Vector3(.041*s,.01,.049),Vector3(.004,.042,.063))
		w.shape(weapon,"t","brass",Vector3(.038*s,-.056,.317),Vector3(.018,.008,.018),Vector3(0,0,PI/2))
		for q in 7:
			w.shape(weapon,"b","steel",Vector3(.044*s,.008,.023+q*.008),Vector3(.004,.03,.004),Vector3(.14,0,0))
		for j in 3:
			w.shape(weapon,"t","brass",Vector3(s*.041,-.027,-.06+j*.062),Vector3(.009,.005,.009),Vector3(0,0,PI/2))
	if held:
		for piece in weapon.get_children():
			piece.layers=2
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return weapon
