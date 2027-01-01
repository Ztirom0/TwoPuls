extends RefCounted

static func _finishes(w):
	for key in ["bluing","walnut"]:
		if w.paint.has(key):continue
		var m:=ShaderMaterial.new()
		m.shader=preload("res://assets/gunfinish.gdshader")
		m.set_shader_parameter("flecks",w.FIELD)
		m.set_shader_parameter("wood",key=="walnut")
		w.paint[key]=m

# A battered pump shotgun, displayed in the world and as a separate viewmodel.
static func make(w,parent:Node3D,held:=false)->Node3D:
	var weapon:Node3D=w.group(parent)
	_finishes(w)
	w.sculpt(weapon,"stock",Vector3.ZERO,"walnut",Vector3.ONE,Vector3(PI/2,0,0))
	w.sculpt(weapon,"foreend",Vector3(0,-.024,-.282),"walnut",Vector3.ONE,Vector3(PI/2,0,0))
	w.sculpt(weapon,"guard",Vector3.ZERO)
	w.sculpt(weapon,"sleeve",Vector3(0,0,.006),"bluing",Vector3(.081,.234,.099),Vector3(PI/2,0,0))
	w.sculpt(weapon,"sleeve",Vector3(0,-.069,.413),"rubber",Vector3(.083,.017,.127),Vector3(PI/2,0,0))
	for item in [
		["b","rubber",0,.049,-.003,.064,.022,.227,0],
		["b","dark",.041,.012,-.015,.004,.046,.128,0],
		["b","brass",.044,.011,-.043,.005,.033,.057,0],
		["b","dark",0,.063,-.08,.054,.027,.05,0],
		["b","warm",0,.077,-.085,.009,.009,.01,0],
		["b","rubber",0,.056,-.59,.024,.044,.032,0],
		["b","warm",0,.081,-.59,.008,.01,.018,0]]:
		w.shape(weapon,item[0],item[1],Vector3(item[2],item[3],item[4]),Vector3(item[5],item[6],item[7]),Vector3(item[8],0,0))
	for data in [["bluing",.024,-.36,.044,.55],["dark",.024,-.64,.038,.02],["bluing",-.026,-.34,.039,.49],["rubber",-.026,-.58,.043,.046]]:
		w.shape(weapon,"t",data[0],Vector3(0,data[1],data[2]),Vector3(data[3],data[4],data[3]),Vector3(PI/2,0,0))
	for j in 10:
		w.shape(weapon,"b","bluing",Vector3(0,.068,.102-j*.018),Vector3(.066,.008,.009))
	for z in [-.603,-.492,-.148]:
		w.shape(weapon,"t","dark",Vector3(0,.024,z),Vector3(.048,.018,.048),Vector3(PI/2,0,0))
	for s in [-1,1]:
		w.shape(weapon,"b","bluing",Vector3(.024*s,.076,.085),Vector3(.012,.029,.019))
		w.shape(weapon,"t","dim",Vector3(.024*s,.084,.096),Vector3.ONE*.005,Vector3(PI/2,0,0))
		w.shape(weapon,"b","rubber",Vector3(.041*s,.01,.049),Vector3(.004,.042,.063))
		w.shape(weapon,"t","brass",Vector3(.038*s,-.056,.317),Vector3(.018,.008,.018),Vector3(0,0,PI/2))
		for q in 7:
			w.shape(weapon,"b","bluing",Vector3(.044*s,.008,.023+q*.008),Vector3(.004,.03,.004),Vector3(.14,0,0))
		for j in 3:
			w.shape(weapon,"t","brass",Vector3(s*.041,-.027,-.06+j*.062),Vector3(.009,.005,.009),Vector3(0,0,PI/2))
	if held:
		for piece in weapon.get_children():
			piece.layers=2
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return weapon
