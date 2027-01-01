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
var fingers := []
var crown := []
var aura: OmniLight3D
var timewalk := 0.0
var swing := 0.0
var action := 0
var shift := 0.0

func part(p:Node,mat:String,at:Vector3,size:Vector3,angle:=Vector3.ZERO,kind:="s"):
	var a=w.shape(p,kind,mat,at,size,angle)
	return a

func bone(p:Node,mat:String,a:Vector3,b:Vector3,r:float):
	var d:=b-a
	var m=part(p,mat,(a+b)*.5,Vector3(r,d.length()+.045,r))
	m.quaternion=Quaternion(Vector3.UP,d.normalized())
	return m

func make(world,cam:Camera3D):
	w=world
	stalker=w.group(w)
	spine=w.group(stalker,Vector3(0,1.01,0))
	part(spine,"dark",Vector3(0,.23,0),Vector3(.34,.76,.27))
	part(spine,"rubber",Vector3(0,.49,.038),Vector3(.55,.55,.31))
	part(spine,"cloth",Vector3(0,.67,.016),Vector3(.67,.16,.23))
	part(spine,"dark",Vector3(0,.07,0),Vector3(.42,.24,.31))
	for i in 12:
		part(spine,"skin",Vector3(0,.12+i*.055,-.106),Vector3(.062,.066,.088))
	for s in [-1,1]:
		for i in 7:
			bone(spine,"cloth",Vector3(s*.023,.34+.046*i,.174),Vector3(s*(.154+i*.014),.29+.047*i,.096),.042)
		var upper=w.group(spine,Vector3(.32*s,.64,.02))
		arms.append(upper)
		bone(upper,"rubber",Vector3.ZERO,Vector3(.115*s,-.62,-.062),.138)
		bone(upper,"cloth",Vector3(.04*s,-.07,0),Vector3(.15*s,-.58,-.06),.059)
		var elbow=w.group(upper,Vector3(.115*s,-.62,-.062))
		elbows.append(elbow)
		part(elbow,"skin",Vector3.ZERO,Vector3(.115,.145,.116))
		bone(elbow,"cloth",Vector3.ZERO,Vector3(-.072*s,-.65,.08),.108)
		bone(elbow,"rubber",Vector3(.048*s,0,0),Vector3(-.052*s,-.65,.08),.055)
		var wrist=w.group(elbow,Vector3(-.071*s,-.66,.08))
		part(wrist,"skin",Vector3(0,-.045,0),Vector3(.105,.205,.135))
		for j in 5:
			var start:=Vector3(s*.012,-.11,(j-2)*.027)
			var tip:=Vector3(s*(j-2)*.05,-.275-.021*(3-absf(j-2)),(j-2)*.061)
			bone(wrist,"skin",start,tip,.024)
			bone(wrist,"dark",tip,tip+Vector3(-s*.04,-.073,.04),.018)
		var thigh=w.group(stalker,Vector3(.135*s,1.048,0))
		legs.append(thigh)
		bone(thigh,"rubber",Vector3.ZERO,Vector3(.05*s,-.5,.092),.176)
		var knee=w.group(thigh,Vector3(.05*s,-.5,.092))
		knees.append(knee)
		part(knee,"cloth",Vector3.ZERO,Vector3(.12,.134,.138))
		bone(knee,"dark",Vector3.ZERO,Vector3(-.015*s,-.488,-.12),.118)
		part(knee,"rubber",Vector3(-.015*s,-.5,-.029),Vector3(.134,.114,.31))
	bone(spine,"cloth",Vector3(0,.63,0),Vector3(0,.846,.16),.15)
	head=w.group(spine,Vector3(0,.843,.144))
	var face:=MeshInstance3D.new()
	var skull:=SphereMesh.new()
	skull.rings=80
	skull.radial_segments=120
	skull.radius=.153
	skull.height=.415
	var flesh:=ShaderMaterial.new()
	flesh.shader=preload("res://assets/face.gdshader")
	flesh.set_shader_parameter("field_tex",w.FIELD)
	face.mesh=skull
	face.material_override=flesh
	head.add_child(face)
	part(head,"dark",Vector3(0,.085,-.067),Vector3(.272,.265,.189))
	part(head,"dark",Vector3(0,-.114,.118),Vector3(.106,.154,.064))
	jaw=w.group(head,Vector3(0,-.09,.049))
	part(jaw,"skin",Vector3(0,-.117,.009),Vector3(.142,.075,.149))
	part(jaw,"dark",Vector3(0,-.063,.052),Vector3(.106,.142,.085))
	for j in 9:
		var x:float=(j-4)*.0104
		part(head,"dim",Vector3(x,-.061,.144-absf(x)*.22),Vector3(.009,.027+j%3*.009,.012))
		part(jaw,"skin",Vector3(x,-.076,.084-absf(x)*.15),Vector3(.009,.042+j%4*.007,.013))
	for s in [-1,1]:
		part(head,"dark",Vector3(s*.058,.038,.113),Vector3(.086,.042,.03),Vector3(0,0,s*.15))
		part(head,"eye",Vector3(s*.058,.037,.13),Vector3(.011,.012,.008))
		bone(head,"skin",Vector3(s*.105,.003,.059),Vector3(s*.061,-.167,.052),.029)
		part(head,"dark",Vector3(s*.012,-.014,.175),Vector3(.011,.024,.016),Vector3(0,0,s*.3))
		for i in 6:
			bone(spine,"dark",Vector3(s*(.19+i*.023),.66,.08),Vector3(s*(.29+i*.018),.34+.055*sin(i),-.045+i*.026),.043)
		for j in 17:
			var u:float=j/16.
			var xt:float=(.09+.049*sin(u*PI))*s
			var start:=Vector3(xt,.125+.042*u,.03-.063*u)
			var mid:=Vector3(xt*1.17,.029-.123*u,.106-.125*u)
			var end:=Vector3(xt*1.2,-.21-.224*u+.033*sin(j*4.),.049-.092*u)
			bone(head,"dark",start,mid,.014)
			bone(head,"dark",mid,end,.007+.003*cos(j))
		for j in 5:
			crown.append(bone(head,"rust",Vector3(.119*s,j*.021,.014),Vector3((.18+j*.044)*s,.42-j*.105,-.051),.024))
	for j in 17:
		var k:=j/16.*PI
		var point:=Vector3(.148*cos(k),.13,-.126*sin(k))
		bone(head,"dark",point,point+Vector3(.044*cos(k),-.4-.28*absf(sin(j*11.)),-.071),.025)
	aura=w.light(Vector3(0,1.6,-.52),Color("cc4728"),1.3,2.4,stalker)
	for s in [-1,1]:
		var hand=w.group(cam)
		hands.append(hand)
		part(hand,"cloth",Vector3(0,-.067,.122),Vector3(.123,.14,.348),Vector3(.49,.04*s,0))
		part(hand,"rubber",Vector3(0,-.013,.028),Vector3(.129,.123,.064),Vector3(PI/2+.39,0,0),"t")
		for j in range(3):
			part(hand,"brass" if j==1 else "dark",Vector3(0,-.022-j*.005,.041+j*.014),Vector3(.131,.012,.124),Vector3(PI*.5+.39,0,0),"t")
		part(hand,"rubber",Vector3(0,.007,-.043),Vector3(.123,.072,.149))
		part(hand,"steel",Vector3(0,.029,-.037),Vector3(.079,.014,.062),Vector3.ZERO,"b")
		part(hand,"warm" if s<0 else "cold",Vector3(0,.037,-.039),Vector3(.043,.002,.006),Vector3.ZERO,"b")
		for j in 4:
			var x:float=(j-1.5)*.026*s
			var f=w.group(hand,Vector3(x,.006,-.092+absf(x)*.42))
			fingers.append(f)
			part(f,"rubber",Vector3(0,.005,-.026),Vector3(.028,.033,.068),Vector3(.18,0,0))
			part(f,"steel",Vector3(0,.019,-.017),Vector3(.025,.013,.031))
			part(f,"rubber",Vector3(0,-.001,-.07+j*.003),Vector3(.026,.029,.053),Vector3(-.48,0,0))
			part(f,"dark",Vector3(0,-.017,-.094+j*.005),Vector3(.024,.024,.036),Vector3(-.87,0,0))
		part(hand,"rubber",Vector3(-.064*s,-.003,-.052),Vector3(.041,.04,.083),Vector3(.29,.64*s,0))
		part(hand,"rubber",Vector3(-.089*s,.012,-.097),Vector3(.034,.04,.055),Vector3(.21,.105*s,0))
		for piece in hand.find_children("*","MeshInstance3D",true,false):
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pose(t:float,dt:float,pos:Vector3,target:Vector3,pace:float,frozen:bool,deck:int,kill:float):
	stalker.position=pos
	stalker.rotation.y=atan2(target.x-pos.x,target.z-pos.z)
	shift=lerpf(shift,pace,.1)
	timewalk+=dt*shift*3.47
	var stride:=sin(timewalk)
	var amount:=clampf(shift*.32,0,1)
	var jolt:=sin(t*71.)*pow(maxf(0.,cos(t*3.6)),9.)
	spine.rotation=Vector3(.095+.22*amount+(.53 if frozen else 0.),stride*.16,.046*sin(t*4.))
	spine.position.y=1.03+.032*absf(stride)+.013*sin(t*4.)
	head.rotation=Vector3(-.17+.12*sin(t*2.7),.12*sin(t*1.72)+.34*jolt,.17*sin(t*2.)+.51*jolt+.19)
	jaw.rotation.x=.14+absf(sin(t*4.))*.16+kill*.23
	for i in 2:
		var signum:float=-1 if i==0 else 1
		var step:float=signum*stride*amount
		legs[i].rotation.x=step*.65
		knees[i].rotation.x=maxf(0.,cos(timewalk)*signum)*amount*.72
		arms[i].rotation.z=signum*(.11+sin(t*1.4)*.092+kill*.51)
		arms[i].rotation.x=-step*.51-kill*.98
		elbows[i].rotation.x=-.47-.27*sin(t*3.3+i)-kill*.35
	for bar in crown: bar.visible=deck%2==1
	aura.light_energy=1.08+sin(t*4.1)*.43+kill*4.

func reach(hand:int):
	action=hand
	swing=1.

func show_hands(on:bool,t:float,dt:float,bob:float,fast:float,pending:int):
	swing=maxf(0,swing-dt*2.15)
	for i in 2:
		var h:Node3D=hands[i]
		h.visible=on
		if not on: continue
		var side:float=i*2-1
		var r:float=sin(swing*PI) if action==i+1 else 0.
		var ready:float=.026 if pending==i+1 else 0.
		var aim:=Vector3(side*(.258-.134*r+.012*sin(t*1.8)),-.245+.103*r+ready+side*bob*.62+.004*sin(t*3.),-.361-.152*r+fast*side*.029)
		h.position=h.position.lerp(aim,minf(dt*18.,1.))
		h.rotation=Vector3(.08+r*.32+.05*sin(t*3.),side*(.35+.19*r),side*(-.54+.15*r))
		for j in 4:
			fingers[i*4+j].rotation.x=-.34-j*.07+.51*r+ready*9
