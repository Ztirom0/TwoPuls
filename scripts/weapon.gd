extends RefCounted

# A battered pump shotgun, displayed in the world and as a separate viewmodel.
static func make(w,parent:Node3D,held:=false)->Node3D:
	var weapon:Node3D=w.group(parent)
	for item in [
		["b","rust",0,-.041,.232,.078,.099,.36,-.18],
		["b","rubber",0,-.069,.41,.091,.119,.021,-.18],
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
	for s in [-1,1]:
		for j in 3:
			w.shape(weapon,"t","brass",Vector3(s*.041,-.027,-.06+j*.062),Vector3(.009,.005,.009),Vector3(0,0,PI/2))
	if held:
		for piece in weapon.get_children():
			piece.layers=2
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return weapon
