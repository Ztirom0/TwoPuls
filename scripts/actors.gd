extends RefCounted

var w
var stalker:Node3D
var spine:Node3D
var head:Node3D
var jaw:Node3D
var elbows := []
var knees := []
var arms := []
var legs := []
var hands := []
const Glove = preload("res://scripts/glove.gd")
var crown := []
var aura: OmniLight3D
var timewalk := 0.0
var swing := 0.0
var action := 0
var shift := 0.0

func part(p:Node,mat:String,at:Vector3,size:Vector3,angle:=Vector3.ZERO,kind:="s"):
	var a=w.shape(p,kind,mat,at,size,angle)
	return a

var wrists:=[]
var pupils:=[]
var flesh:ShaderMaterial
var marrow:ShaderMaterial
var glisten:ShaderMaterial
var sections:={}
var cold_glint:OmniLight3D
var convulsion:=0.

# Sweep irregular cross sections along a bone. Parallel transport keeps a flat
# strand flat even around a bend. Combine all strips sharing a joint and material.
func strip(parent:Node3D,key:String,points:Array,radii:Array,depth:=1.,sides:=8):
	if not sections.has(parent):sections[parent]={}
	if not sections[parent].has(key):
		sections[parent][key]=[PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedInt32Array()]
	var data:Array=sections[parent][key]
	var verts:PackedVector3Array=data[0]
	var norms:PackedVector3Array=data[1]
	var coords:PackedVector2Array=data[2]
	var indices:PackedInt32Array=data[3]
	var start:=verts.size()
	var x:=Vector3.RIGHT
	var last:=points.size()-1
	for j in points.size():
		var a:=maxi(0,j-1)
		var b:=mini(last,j+1)
		var axis:Vector3=points[b]-points[a]
		var slope:float=(radii[b]-radii[a])/maxf(.001,axis.length())
		axis=axis.normalized()
		if absf(x.dot(axis))>.98:x=Vector3.UP if absf(axis.y)<.8 else Vector3.FORWARD
		x=(x-axis*x.dot(axis)).normalized()
		var z:=axis.cross(x)
		for k in sides:
			var angle:=TAU*k/sides
			var delta:=x*cos(angle)+z*sin(angle)*depth
			verts.append(points[j]+delta*radii[j])
			norms.append((x*cos(angle)+z*sin(angle)/depth-axis*slope).normalized())
			coords.append(Vector2(float(k)/sides,float(j)/last))
			if j==0:continue
			var n:=start+j*sides+k
			var m:=start+j*sides+(k+1)%sides
			indices.append_array(PackedInt32Array([n,m,n-sides,n-sides,m,m-sides]))

func flush():
	for parent in sections:
		for key in sections[parent]:
			var data:Array=sections[parent][key]
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=data[0]
			arrays[Mesh.ARRAY_NORMAL]=data[1]
			arrays[Mesh.ARRAY_TEX_UV]=data[2]
			arrays[Mesh.ARRAY_INDEX]=data[3]
			var geometry:=ArrayMesh.new()
			geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var instance:=MeshInstance3D.new()
			instance.mesh=geometry
			instance.material_override=w.paint[key]
			parent.add_child(instance)
	sections.clear()

func surface(key:String,kind:int,tint:String)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://assets/face.gdshader")
	mat.set_shader_parameter("field_tex",w.FIELD)
	mat.set_shader_parameter("mode",kind)
	mat.set_shader_parameter("tint",Color(tint))
	w.paint[key]=mat
	return mat

func make(world,cam:Camera3D):
	w=world
	stalker=w.group(w)
	spine=w.group(stalker,Vector3(0,1.01,0))
	flesh=surface("mask",0,"a19279")
	surface("hide",1,"433c38")
	surface("sinew",1,"845449")
	surface("ash",1,"756557")
	surface("gum",2,"531915")
	surface("enamel",3,"bd9865")
	surface("locks",4,"140e0f")
	marrow=surface("cord",6,"702520")
	glisten=surface("slick",7,"887673")
	surface("pit",5,"180605")
	surface("orbit",2,"0b0506")
	surface("talon",3,"332d26")
	# Tapered waist, flared rib cage, hunched back and raised vertebrae.
	strip(spine,"hide",[Vector3(0,-.077,.018),Vector3(0,.01,0),Vector3(0,.14,.012),Vector3(0,.25,.014),Vector3(0,.38,-.006),Vector3(0,.51,-.034),Vector3(0,.62,-.052),Vector3(0,.70,-.064),Vector3(0,.78,-.056),Vector3(0,.82,-.039)],[.035,.188,.122,.114,.179,.251,.278,.244,.144,.012],.69,23)
	strip(spine,"hide",[Vector3(0,.58,-.06),Vector3(0,.68,.019),Vector3(0,.79,.112),Vector3(0,.867,.14)],[.136,.128,.088,.048],1.,14)
	strip(spine,"ash",[Vector3(0,.224,.107),Vector3(0,.318,.146),Vector3(0,.485,.148),Vector3(0,.607,.152),Vector3(0,.687,.126)],[.005,.028,.024,.044,.014],.63,12)
	for k in 9:
		part(spine,"ash",Vector3(0,.21+.067*k,-.108-.125*sin(.27*k)),Vector3(.048,.075,.09),Vector3(.38,0,0))
	for s in [-1,1]:
		for i in 7:
			var y:=.282+.05*i
			var x:=.127+.022*i
			strip(spine,"ash" if i%3 else "hide",[Vector3(.018*s,y+.04,.139),Vector3(x*.48*s,y+.018,.161+.006*cos(i*3.1)),Vector3(x*.81*s,y-.012,.116),Vector3(x*s,y-.018,.015),Vector3(x*.86*s,y+.047,-.144)],[.01,.021,.013,.024,.004],.77)
		for i in 4:
			strip(spine,"sinew",[Vector3(.032*s,.19,.085),Vector3(.037*s,.32,.153),Vector3(.028*s,.56,.165),Vector3((.02+.013*i)*s,.692,.124),Vector3((.041+.015*i)*s,.846,.183)],[.004,.012,.017,.008,.003],.85)
		for j in 4:
			strip(spine,"hide",[Vector3(.028*s,.657-.012*j,.136),Vector3(.108*s,.686-.01*j,.147-.004*j),Vector3(.21*s,.683-.011*j,.12),Vector3(.324*s,.641-.013*j,.084)],[.008,.014,.017,.007])
		# Asymmetric splintered spurs project from each shoulder blade.
		for j in 6:
			var base:=Vector3(s*(.154+j*.029),.67-j*.014,-.06)
			var tip:=base+Vector3(s*(.101+j*.025),.283-.065*j+.035*sin(s+j),-.202+.04*cos(j))
			strip(spine,"hide",[base,base.lerp(tip,.3)+Vector3.UP*.046,base.lerp(tip,.69)+Vector3.UP*.024,tip],[.056,.048,.025,.001],.67)
		_limb(s)
	_skull()
	flush()
	aura=w.light(Vector3(0,1.6,-.52),Color("cc4728"),1.3,2.4,stalker)
	cold_glint=w.light(Vector3(-.26,2.10,.44),Color("acd8e5"),.025,.84,stalker)
	cold_glint.light_volumetric_fog_energy=0.
	for s in [-1,1]:
		var hand:=Glove.new()
		cam.add_child(hand)
		hands.append(hand)
		hand.fit(s)
		hand.visible=false

func _limb(s:int):
	var upper=w.group(spine,Vector3(.294*s,.635,.019))
	arms.append(upper)
	strip(upper,"hide",[Vector3(-.12*s,.055,0),Vector3(-.012*s,.016,0),Vector3(.071*s,-.106,0),Vector3(.099*s,-.263,-.017),Vector3(.112*s,-.445,-.022),Vector3(.114*s,-.571,-.05)],[.051,.119,.099,.076,.048,.052],.96,12)
	strip(upper,"sinew",[Vector3(-.044*s,.016,.045),Vector3(.025*s,-.16,.071),Vector3(.052*s,-.31,.048),Vector3(.112*s,-.54,-.01)],[.014,.042,.032,.006],.72)
	for j in 5:
		var u:float=.02*j
		strip(upper,"hide",[Vector3(-.06*s,.045-u,.11),Vector3(u*s,-.067,.111-u*.44),Vector3((.052+u)*s,-.237,.081-u*.56),Vector3((.083+u*.44)*s,-.473,.02)],[.002,.012,.008,.001])
	var elbow=w.group(upper,Vector3(.114*s,-.56,-.05))
	elbows.append(elbow)
	strip(elbow,"hide",[Vector3(0,.037,0),Vector3(.002*s,-.053,0),Vector3(.004*s,-.164,.025),Vector3(-.02*s,-.291,.042),Vector3(-.048*s,-.47,.062),Vector3(-.053*s,-.574,.086)],[.061,.077,.081,.053,.032,.04],.88,12)
	strip(elbow,"ash",[Vector3(.018*s,-.068,.011),Vector3(.035*s,.002,-.053),Vector3(.051*s,.097,-.108)],[.052,.049,.001])
	for j in 3:
		strip(elbow,"sinew",[Vector3(.043*s,-.036,.01),Vector3((.028+j*.02)*s,-.226,.074-j*.024),Vector3((-.041+j*.012)*s,-.51,.092-j*.02)],[.008,.012,.006])
	if s<0:
		# The ripped metal restraint is still cutting into one wrist.
		for index in 3:
			var y:=.397+.043*index
			strip(elbow,"rust" if index!=1 else "rubber",[Vector3(-.047*s,-y,.058),Vector3(-.047*s,-y-.008,.061),Vector3(-.047*s,-y-.033,.062),Vector3(-.047*s,-y-.043,.063)],[.045,.058,.058,.047],1.,15)
		for j in 5:
			var loop:=Vector3(.113+.023*sin(j),-.473-.052*j,.063)
			part(elbow,"rust",loop,Vector3(.036,.077,.034),Vector3(.3*j,.55,.13))
	var wrist=w.group(elbow,Vector3(-.053*s,-.568,.083))
	wrists.append(wrist)
	strip(wrist,"hide",[Vector3.ZERO,Vector3(.004*s,-.063,.01),Vector3(0,-.14,.026),Vector3(0,-.172,.028)],[.039,.061,.084,.032],.55,12)
	for j in 5:
		var x:float=(j-2.0)*s
		var length:=.16+.047*(2-absf(j-2))
		var root:=Vector3(.033*x,-.128,.027)
		var knuckle:=root+Vector3(.023*x,-length*.53,.038)
		var tip:=knuckle+Vector3(.013*x,-length*.42,.067)
		strip(wrist,"ash",[root+Vector3(0,.043,0),root,knuckle,tip],[.019,.021,.014,.011],.79)
		strip(wrist,"talon",[tip-(tip-knuckle)*.12,tip,tip+Vector3(.004*x,-.022,.052),tip+Vector3(-.003*x,-.011,.092)],[.011,.014,.008,.0003])
	var thigh=w.group(stalker,Vector3(.119*s,1.041,0))
	legs.append(thigh)
	strip(thigh,"hide",[Vector3(0,.068,0),Vector3(.012*s,-.07,0),Vector3(.033*s,-.207,.034),Vector3(.05*s,-.401,.048),Vector3(.052*s,-.51,.046)],[.068,.111,.106,.066,.059],1.18,13)
	strip(thigh,"sinew",[Vector3(.021*s,-.055,.009),Vector3(.076*s,-.2,.094),Vector3(.068*s,-.347,.099),Vector3(.058*s,-.48,.078)],[.007,.06,.035,.005])
	var knee=w.group(thigh,Vector3(.052*s,-.504,.046))
	knees.append(knee)
	strip(knee,"hide",[Vector3(0,.05,.01),Vector3(.009*s,-.005,0),Vector3(.016*s,-.153,-.046),Vector3(.014*s,-.288,-.082),Vector3(-.014*s,-.46,-.123),Vector3(-.019*s,-.497,-.097)],[.028,.069,.086,.049,.038,.057],1.05,12)
	strip(knee,"ash",[Vector3(0,.021,.064),Vector3(0,-.041,.063),Vector3(.01*s,-.212,.019),Vector3(-.011*s,-.448,-.084)],[.032,.039,.018,.009])
	for toe in 4:
		var x:float=.027*(toe-1.6)
		strip(knee,"talon",[Vector3(x,-.521,.057),Vector3(x*1.34,-.517,.132),Vector3(x*1.55,-.532,.185-.011*toe)],[.018,.015,.001])
	strip(knee,"hide",[Vector3(-.019*s,-.49,-.164),Vector3(-.019*s,-.49,-.083),Vector3(-.013*s,-.512,.035),Vector3(-.004*s,-.526,.154)],[.027,.058,.068,.011],.57,12)

func _skull():
	head=w.group(spine,Vector3(0,.841,.14))
	var face:=MeshInstance3D.new()
	var skull:=SphereMesh.new()
	skull.rings=105
	skull.radial_segments=156
	skull.radius=.153
	skull.height=.415
	face.mesh=skull
	face.material_override=flesh
	head.add_child(face)
	part(head,"locks",Vector3(0,.075,-.056),Vector3(.289,.273,.197))
	part(head,"pit",Vector3(0,-.109,.021),Vector3(.158,.157,.052))
	jaw=w.group(head)
	for s in [-1,1]:
		# Two lids, a deeply inset socket and a pale, reflective pinprick.
		part(head,"orbit",Vector3(s*.056,.037,.119),Vector3(.078,.039,.037),Vector3(0,0,s*.14))
		var eye:Node3D=w.group(head,Vector3(s*.056,.031,.138))
		pupils.append(eye)
		part(eye,"orbit",Vector3.ZERO,Vector3(.028,.021,.008))
		part(eye,"pit",Vector3(0,0,.005),Vector3(.014,.014,.004))
		part(eye,"eye",Vector3(0,0,.007),Vector3(.007,.009,.003))
		for y in [-1,1]:
			strip(head,"orbit",[Vector3(.014*s,.022,.145),Vector3(.039*s,.029+y*.017,.136),Vector3(.055*s,.033+y*.023,.133),Vector3(.069*s,.037+y*.021,.129),Vector3(.083*s,.042+y*.017,.115),Vector3(.098*s,.049,.097)],[.001,.007,.006,.003,.003,.001])
		strip(head,"pit",[Vector3(.009*s,-.018,.17),Vector3(.014*s,-.016,.175),Vector3(.012*s,-.005,.175),Vector3(.011*s,.002,.171)],[.001,.006,.004,.001])
		strip(head,"gum",[Vector3(.002*s,-.043,.152),Vector3(.028*s,-.046,.151),Vector3(.044*s,-.048,.14),Vector3(.059*s,-.065,.118),Vector3(.067*s,-.106,.094)],[.007,.008,.01,.006,.002])
		strip(jaw,"gum",[Vector3(.001*s,-.159,.103),Vector3(.028*s,-.155,.101),Vector3(.048*s,-.141,.089),Vector3(.064*s,-.108,.081)],[.009,.008,.007,.003])
		for j in 6:
			var x:float=s*(.037+.004*j)
			strip(head,"cord",[Vector3(x,-.05,.138-j*.003),Vector3(x*1.22,-.078,.124-j*.004),Vector3(x*1.2,-.13,.098-j*.005),Vector3(x*.91,-.153,.086)],[.003,.0012,.001,.005],.62,5)
		for j in 2:
			var x:float=s*(.022+.018*j+.005*s)
			strip(head,"slick",[Vector3(x,-.052,.145),Vector3(x*1.2,-.084,.128),Vector3(x*1.28,-.109,.12),Vector3(x*1.14,-.138,.108),Vector3(x,-.156,.098)],[.0016,.00054,.00028,.00043,.0016],.86,5)
		for j in 33:
			var u:float=j/32.
			var xt:float=(.086+.053*sin(u*PI)+.007*cos(j*4.12))*s
			var start:=Vector3(xt*.68,.137+.028*u,.024-.063*u)
			var mid:=Vector3(xt*1.17,.029-.123*u,.106-.125*u)
			var end:=Vector3(xt*1.2,-.21-.224*u+.036*sin(j*4.),.049-.092*u)
			strip(head,"locks",[start,start.lerp(mid,.51)+Vector3(.021*s,.037,.008),mid,mid.lerp(end,.48)+Vector3(.016*sin(j),.02,.018*cos(j)),end],[.005,.01,.006,.003,.0003],.53,5)
		for j in 4:
			var root:=Vector3(.117*s,j*.021,.014)
			var tip:=Vector3((.183+j*.044)*s,.42-j*.105,-.051)
			var tine:Node3D=w.group(head)
			crown.append(tine)
			strip(tine,"talon",[root,root.lerp(tip,.46)+Vector3(.04*s,.009,-.058),tip],[.022,.013,.0001])
	for j in 15:
		var x:float=(j-7)*.0077
		var deep:=x*x*10.6
		var fang:=.026 if j in [1,12] else .0
		var length:=.016+fmod(j*.014,.015)+fang
		var base:=Vector3(x,-.045-deep*.25,.154-deep)
		var point:=base+Vector3(x*.108+.002*sin(j),-length,.005*cos(j*4.))
		strip(head,"enamel",[base+Vector3(0,.006,-.003),base,base.lerp(point,.57)+Vector3(0,0,.003),point],[.002,.0049,.0038,.00034],1.22,7)
		var lower:=Vector3(x,-.158+deep*.63,.108-deep*.66)
		var end:=lower+Vector3(.003*sin(j*5.),length*.93,.009)
		strip(jaw,"enamel",[lower-Vector3(0,.004,.004),lower,lower.lerp(end,.62),end],[.002,.0045,.0029,.00021],1.33,7)
	for j in 24:
		var k:=j/23.*PI
		var root:=Vector3(.119*cos(k),.127,-.078*sin(k))
		var delta:=Vector3(.035*cos(k),-.4-.28*absf(sin(j*11.)),-.136)
		strip(head,"locks",[root,root+Vector3(.035*cos(k),-.11,-.106),root+delta*.64+Vector3(0,.04,-.087),root+delta],[.017,.026,.016,.001],.67,6)

func pose(t:float,dt:float,pos:Vector3,target:Vector3,pace:float,frozen:bool,deck:int,kill:float):
	stalker.position=pos
	stalker.rotation.y=atan2(target.x-pos.x,target.z-pos.z)
	shift=lerpf(shift,pace,1.-exp(-dt*13.))
	var lunge:=smoothstep(.21,.89,kill)
	var stride_weight:=clampf(shift*.32,0.,1.)*(1.-lunge)
	timewalk=fmod(timewalk+dt*clampf(3.2+shift*1.92,0.,16.8),TAU)
	var stride:=sin(timewalk)
	var plant:=cos(timewalk)
	var sway:=sin(t*2.7)
	var breath:=sin(t*3.1)+.26*sin(t*7.)
	# Sporadic double twitch, then an unnaturally still stare.
	var jolt:=sin(t*57.)*pow(maxf(0.,cos(t*2.36)),29.)
	convulsion=lerpf(convulsion,1. if frozen else 0.,1.-exp(-dt*10.))
	var bow:=.086+.24*stride_weight+.47*convulsion*(1.-lunge)
	spine.rotation=Vector3(bow+.023*breath,.195*stride*stride_weight+.034*sway,.083*plant*stride_weight+.027*breath)
	spine.position.y=1.023+(.067*stride*stride-.036)*stride_weight+.012*breath
	spine.position.x=.033*plant*stride_weight
	head.rotation=Vector3(-bow-.081+.057*sway,-spine.rotation.y+.05*sin(t*1.72)+.24*jolt,.086+.162*sin(t*2.)+.43*jolt)
	head.rotation.z+=lunge*.147*sin(t*16.)
	head.rotation.y*=1.-.77*lunge
	var gape:=clampf(.17+.088*breath+.17*stride_weight+.73*lunge+.114*jolt,0.,1.)
	flesh.set_shader_parameter("gape",gape)
	marrow.set_shader_parameter("gape",gape)
	glisten.set_shader_parameter("gape",gape)
	jaw.position.y=-gape*.048
	jaw.position.z=-gape*.009
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var step:=side*stride
		var lift:=side*plant
		var drive:=step*stride_weight
		var curl:=maxf(0.,-lift)*stride_weight
		legs[i].position.y=1.041+.029*stride_weight*(stride*stride-.48)
		legs[i].rotation=Vector3(drive*.83-.29*stride_weight,side*.057,side*(.064+.052*curl))
		knees[i].rotation.x=.075+1.17*curl+.15*maxf(0.,drive)
		arms[i].rotation.z=side*(.093+sin(t*1.4)*.068+lunge*.37+.137*stride_weight)
		arms[i].rotation.x=-drive*.94-lunge*1.24-.19*stride_weight+.08*breath
		elbows[i].rotation.x=-.48-.171*sin(t*3.3+i)-lunge*.41-.67*maxf(0.,drive)
		wrists[i].rotation=Vector3(.268-.31*lift*stride_weight-lunge*.51,side*(.35+.19*sway),side*.073*jolt)
		pupils[i].position.x=side*.056+.0018*jolt-.003*head.rotation.y
	for bar in crown:bar.visible=deck%2==1
	aura.light_energy=1.12+sin(t*4.1)*.39+lunge*3.37
	cold_glint.light_energy=.008+.006*lunge

func reach(hand:int):
	action=hand
	swing=1.

func show_hands(on:bool,t:float,dt:float,bob:float,fast:float,pending:int):
	swing=maxf(0,swing-dt*2.15)
	for i in 2:
		if not on:
			hands[i].visible=false
			continue
		var strength:float=sin(swing*PI) if action==i+1 else 0.
		hands[i].pose(t,dt,bob,fast,strength,pending==i+1)
