extends Node3D
# Fitted mirrored gloves. All sections, trims and seams are dimensioned in mm.
# Build one draw surface per moving bone, then reuse it for both sides and
# across rooms. The mirrored glove has its own lamp and animation state.
const LEATHER = preload("res://assets/glove.gdshader")
const FIELD = preload("res://assets/field.png")
const SEGMENTS := 20
enum { LEATHER_HIDE, SUEDE, RUBBER, CANVAS, STEEL, THREAD, LAMP, KNIT, TAPE }
const HIDE := "8e5536"
const TRIM := "563324"
const GRAIN := "b07b50"
const SHADE := "38251e"
const GRIP := "232326"
const PLATE := "393d3b"
const EDGE := "11191d"
const STITCH := "c4ab80"
const MUSTARD := "d5943d"
const ALLOY := "9c917b"
static var forms:Array[ArrayMesh]=[]
var bones:Array[Node3D]=[]
var digits:=[]
var thumb:Node3D
var thumb_tip:Node3D
var thumb_root:Node3D
var side:float
var ready_height:=0.
var lamp:ShaderMaterial
var _verts:=[]
var _faces:=[]
var _colors:=[]
var _uvs:=[]
var _sleeve_joint:Node3D
var _drive:=0.
var _follow:=0.
var _pace:=0.
var _last_run:=0.
var _hold:=0.
var _fist:=0.
var _last_reach:=0.
var _grip:=0.
var _gaze:=Vector2.ZERO
var _lag:=Vector2.ZERO

func fit(hand_side:float):
	side=hand_side
	lamp=ShaderMaterial.new()
	lamp.shader=LEATHER
	lamp.set_shader_parameter("grain_map",FIELD)
	lamp.set_shader_parameter("indicator",Color("ff6c30") if side<0 else Color("84e8ec"))
	var hand:=_pivot(self,Vector3.ZERO)
	hand.scale.x=side
	_sleeve_joint=_pivot(hand,Vector3.ZERO)
	if forms.is_empty():
		_sleeve(_sleeve_joint)
		_cuff(hand)
		_palm(hand)
	for j in 4:
		var x:float=[-40,-14,11,33][j]
		var z:float=[-93,-98,-95,-85][j]
		var radius:float=[13.1,13.3,12.4,11.1][j]
		var scale_len:float=[.961,1.,.927,.757][j]
		var a:=_pivot(hand,Vector3(x,1.,z))
		var b:=_pivot(a,Vector3(0,0,-40*scale_len))
		var c:=_pivot(b,Vector3(0,0,-25*scale_len))
		if forms.is_empty():
			_knuckle(hand,Vector3(x,17,z+7),radius,j)
			_finger(a,radius,42*scale_len,0)
			_finger(b,radius*.92,27*scale_len,1)
			_finger(c,radius*.85,23*scale_len,2)
		digits.append([a,b,c])
	thumb_root=_pivot(hand,Vector3(-30,-7,-26))
	thumb=_pivot(thumb_root,Vector3(0,0,-47))
	thumb_tip=_pivot(thumb,Vector3(0,0,-32))
	if forms.is_empty():
		_loft(thumb_root,HIDE,LEATHER_HIDE,[[10,18,19,0,0],[0,29,25,0,0],[-19,27,26,0,0],[-39,20,19,0,0],[-54,16,16,0,0]],.9)
		_pad(thumb_root,TRIM,LEATHER_HIDE,Vector3(0,19,-27),Vector3(35,10,42),-.18)
		_pad(thumb_root,TRIM,LEATHER_HIDE,Vector3(-19,3,-23),Vector3(15,35,38),-.21)
		_pad(thumb_root,GRIP,KNIT,Vector3(-22,3,-22),Vector3(11,28,34),-.21)
		_pad(thumb_root,GRAIN,SUEDE,Vector3(0,22,-25),Vector3(29,8,36),-.18)
		_sew(thumb_root,Vector3(10,25,-12),Vector3(9,23,-38))
		_finger(thumb,17,34,0)
		_finger(thumb_tip,15.2,31,2)
		for i in bones.size():forms.append(_surface(i))
		_verts.clear()
		_faces.clear()
		_colors.clear()
		_uvs.clear()
	for i in bones.size():
		var piece:=MeshInstance3D.new()
		piece.mesh=forms[i]
		piece.material_override=lamp
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.layers=2
		bones[i].add_child(piece)

func _pivot(parent:Node,offset:Vector3)->Node3D:
	var joint:=Node3D.new()
	parent.add_child(joint)
	joint.position=offset*.001
	bones.append(joint)
	if forms.is_empty():
		_verts.append([])
		_faces.append([])
		_colors.append([])
		_uvs.append([])
	return joint

func _sleeve(p:Node3D):
	_loft(p,"454e44",CANVAS,[[460,101,103,112,-206],[312,89,87,64,-124],[202,81,75,31,-81],[170,78,67,22,-61],[157,72,65,21,-55],[139,77,68,16,-49],[123,68,61,14,-37],[112,67,61,12,-36],[100,77,66,8,-33],[91,70,60,9,-28],[82,61,55,7,-24],[71,70,58,4,-21],[63,66,54,4,-18],[51,55,51,2,-13],[45,60,50,2,-12],[24,49,46,0,-6]],.84)
	_loft(p,"262c29",KNIT,[[65,48,42,4,-18],[48,51,42,1,-11],[32,50,43,0,-8],[13,48,38,0,-4],[-5,42,33,0,0]])
	# Double-topstitched welt along the rain shell.
	var seam:=[Vector3(-19,1,157),Vector3(-21,14,139),Vector3(-24,16,123),Vector3(-24,15,112),Vector3(-26,24,100),Vector3(-27,24,91),Vector3(-27,20,82),Vector3(-27,29,71),Vector3(-27,27,63),Vector3(-27,28,51),Vector3(-26,23,45)]
	var rings:=[]
	for i in seam.size():
		var a:Vector3=seam[i]
		rings.append([a.z,8,4,a.x,a.y])
		if i>0:
			_sew(p,seam[i-1]+Vector3(2.,3.8,0),a+Vector3(2.,3.8,0))
	_loft(p,"363e37",CANVAS,rings,.55)

func _cuff(p:Node3D):
	_loft(p,TRIM,LEATHER_HIDE,[[45,55,44,1,-9],[40,58,46,1,-9],[30,55,45,0,-7],[12,51,40,0,-3],[-1,46,36,0,0],[-14,43,32,0,0]],.87)
	_loft(p,EDGE,RUBBER,[[35,57,46,0,-7],[33,59,48,0,-7],[6,52,43,0,-3],[4,50,41,0,-3]],.85)
	_loft(p,PLATE,KNIT,[[31,59,48,0,-7],[29,60,49,0,-7],[9,53,44,0,-3],[7,52,43,0,-3]],.85)
	_pad(p,EDGE,RUBBER,Vector3(0,40,19),Vector3(54,10,33))
	_pad(p,ALLOY,STEEL,Vector3(0,44,19),Vector3(47,6,29))
	_pad(p,GRIP,RUBBER,Vector3(0,47,19),Vector3(42,5,24))
	for j in 3:
		_pad(p,EDGE,RUBBER,Vector3(9*j-9,49,19),Vector3(9,2,16),-.22)
		_pad(p,"ffffff",LAMP,Vector3(9*j-9,50,19),Vector3(5,2,12),-.22)
	for s in [-1,1]:
		_pad(p,"766c59",STEEL,Vector3(s*17,49,19),Vector3(3.1,2.4,3.1))
		_pad(p,EDGE,RUBBER,Vector3(s*17,50.4,19),Vector3(1.,.45,2.7),.67)
		_sew(p,Vector3(s*26,39,9),Vector3(s*43,29,9))
		_sew(p,Vector3(s*26,40,29),Vector3(s*44,30,29))
	for i in 3:
		var z:=float(i)*3.-5.
		_loft(p,TRIM,LEATHER_HIDE,[[z+2,46,36,0,0],[z+1,47,37,0,0],[z,46,36,0,0]],.82)

func _palm(p:Node3D):
	_loft(p,HIDE,LEATHER_HIDE,[[9,44,33,0,0],[-4,42,30,0,0],[-18,45,31,-1,1],[-32,51,32,-4,2],[-51,55,30,-5,2],[-67,54,27,-4,3],[-79,52,24,-3,3],[-90,49,21,-4,1],[-99,42,16,-7,0],[-104,33,12,-9,0]],.78)
	_pad(p,GRIP,RUBBER,Vector3(-3,-19,-53),Vector3(96,27,83))
	# Wide layered leather yoke, gathering into a narrow wrist opening.
	_loft(p,SHADE,LEATHER_HIDE,[[-4,27,4,-1,29],[-14,36,7,-2,29],[-36,45,9,-4,28],[-63,49,9,-4,24],[-72,46,7,-4,20],[-79,39,5,-4,17]],.53)
	_loft(p,GRAIN,SUEDE,[[-7,26,4,-1,30],[-15,33,7,-2,30],[-37,43,8,-4,30],[-61,46,8,-4,26],[-70,45,6,-4,23],[-75,39,5,-4,20]],.53)
	for s in [-1,1]:
		var inner:=Vector3(-2+26*s,36,-15)
		var corner:=Vector3(-4+36*s,36.5,-39)
		_sew(p,inner,corner)
		_sew(p,corner,Vector3(-4+39*s,32,-64))
		_sew(p,Vector3(-3+s*37,28,-61),Vector3(-3+s*50,19,-65))
	# Layered impact ribs over the metacarpals, tapered towards the wrist.
	for i in 4:
		var a:=Vector3(-3+(i-1.5)*15.,36,-44.)
		var h:float=[37.,48.,44.,32.][i]
		var angle:float=(1.5-i)*.062
		_pad(p,TRIM,LEATHER_HIDE,a,Vector3(16,6,h+5.),angle)
		_pad(p,GRIP,RUBBER,a+Vector3.UP*2.,Vector3(12.8,7.5,h),angle)
		for j in 3:
			_pad(p,PLATE,KNIT,a+Vector3(0,5.,(j-1)*h*.27),Vector3(10.,3.,h*.218),angle)
	_pad(p,TRIM,LEATHER_HIDE,Vector3(-3,36,-15),Vector3(30,5,9))
	_pad(p,MUSTARD,TAPE,Vector3(-3,38.5,-15),Vector3(25,1.9,5))
	for j in 3:_pad(p,TRIM,LEATHER_HIDE,Vector3(3+j*3,39.6,-15),Vector3(1.7,.64,6),.48)

func _knuckle(p:Node3D,a:Vector3,r:float,j:int):
	var angle:float=(1.5-j)*.069
	_pad(p,SHADE,LEATHER_HIDE,a,Vector3(r*2.,20,30),angle)
	_pad(p,HIDE,LEATHER_HIDE,a+Vector3.UP*3,Vector3(r*1.94,17,29),angle)
	_pad(p,GRIP,RUBBER,a+Vector3.UP*8,Vector3(r*1.68,13,22),angle)
	_pad(p,PLATE,RUBBER,a+Vector3.UP*11,Vector3(r*1.47,9,19),angle)
	for k in 3:
		_pad(p,EDGE,RUBBER,a+Vector3(0.,15.,-4.+k*4),Vector3(r*1.06,2.1,1.96),.22)

func _finger(p:Node3D,r:float,h:float,segment:int):
	_loft(p,GRIP if segment==2 else HIDE,LEATHER_HIDE,[[r*.78,r*.3,r*.28,0,0],[r*.4,r*.89,r*.91,0,0],[0,r,r,0,0],[-h*.27,r*1.01,r*.97,0,0],[-h*.68,r*.93,r*.92,0,0],[-h*.84,r*.9,r*.89,0,0],[-h,r*.78,r*.77,0,0],[-h-r*.36,r*.47,r*.48,0,0],[-h-r*.46,r*.08,r*.07,0,0]],.88)
	if segment<2:
		var a:=Vector3(0,r*.86,-h*.46)
		_pad(p,TRIM,LEATHER_HIDE,a,Vector3(r*1.63,r*.49,h*.78))
		_pad(p,GRAIN,SUEDE,a+Vector3.UP*1.8,Vector3(r*1.47,r*.4,h*.67))
		_pad(p,GRIP,KNIT,Vector3(0,-r*.76,-h*.5),Vector3(r*1.61,r*.57,h*.83))
		for k in 2:
			var z:float=-h*(.78+k*.112)
			_loft(p,TRIM,LEATHER_HIDE,[[z+.94,r*.93,r*.94,0,0],[z,r*.96,r*.98,0,0],[z-.95,r*.89,r*.91,0,0]])
		_sew(p,Vector3(-r*.51,r*1.14,-h*.21),Vector3(-r*.51,r*1.14,-h*.69))
		if segment==0:
			_pad(p,HIDE,LEATHER_HIDE,a+Vector3(1.,4.5,-4.),Vector3(10.,1.4,2.),.15)
			_pad(p,HIDE,LEATHER_HIDE,a+Vector3(1.,4.5,-8.),Vector3(10.,1.4,2.),.15)
	else:
		_pad(p,HIDE,LEATHER_HIDE,Vector3(0,r*.83,-h*.25),Vector3(r*1.39,r*.42,h*.55))
		_pad(p,EDGE,RUBBER,Vector3(0,-r*.52,-h*.68),Vector3(r*1.5,r*.93,h*.88))

func _pad(node:Node,hex:String,kind:int,at:Vector3,span:Vector3,yaw:=0.):
	var rings:=[]
	for d in [[.5,.56],[.46,.86],[.34,1.],[-.34,1.],[-.46,.86],[-.5,.56]]:
		rings.append([span.z*d[0],span.x*.5*d[1],span.y*.5*d[1],0.,0.])
	_loft(node,hex,kind,rings,.55,at,Basis(Vector3.UP,yaw),12)

func _sew(node:Node,a:Vector3,b:Vector3):
	var delta:=b-a
	var n:=maxi(1,roundi(delta.length()/3.6))
	var h:=delta.length()*.34/n
	var rot:=Basis(Quaternion(Vector3.BACK,delta.normalized()))
	for i in n:
		_loft(node,STITCH,THREAD,[[h,.53,.53,0.,0.],[-h,.53,.53,0.,0.]],1.,a+delta*((i+.5)/n),rot,5)

func _loft(node:Node,hex:String,kind:int,rings:Array,roundness:=1.,at:=Vector3.ZERO,orient:=Basis.IDENTITY,steps:=SEGMENTS):
	var idx:=bones.find(node)
	var pts:Array=_verts[idx]
	var faces:Array=_faces[idx]
	var colors:Array=_colors[idx]
	var uv:Array=_uvs[idx]
	var offset:=pts.size()
	var dye:=Color(hex)
	for i in rings.size():
		var v:Array=rings[i]
		var crease:=.63 if i==0 or i==rings.size()-1 else 1.
		for j in steps:
			var a:=TAU*j/steps
			var x:=signf(cos(a))*pow(absf(cos(a)),roundness)
			var y:=signf(sin(a))*pow(absf(sin(a)),roundness)
			var pt:=(orient*Vector3(v[3]+v[1]*x,v[4]+v[2]*y,v[0])+at)
			pts.append(pt*.001)
			colors.append(dye)
			uv.append(Vector2(kind,crease))
			if i==0: continue
			var k:=offset+(i-1)*steps+j
			var l:=offset+(i-1)*steps+(j+1)%steps
			faces.append_array([k,l,k+steps,l,l+steps,k+steps])
	var end:=pts.size()-steps
	for j in range(1,steps-1):
		faces.append_array([offset,offset+j+1,offset+j,end,end+j,end+j+1])

func _surface(idx:int)->ArrayMesh:
	var pts:=PackedVector3Array(_verts[idx])
	var faces:=PackedInt32Array(_faces[idx])
	var normals:=PackedVector3Array()
	normals.resize(pts.size())
	for i in range(0,faces.size(),3):
		var a:=faces[i]
		var b:=faces[i+1]
		var c:=faces[i+2]
		var n:=(pts[c]-pts[a]).cross(pts[b]-pts[a]).normalized()
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	for i in normals.size():normals[i]=normals[i].normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=faces
	arrays[Mesh.ARRAY_COLOR]=PackedColorArray(_colors[idx])
	arrays[Mesh.ARRAY_TEX_UV]=PackedVector2Array(_uvs[idx])
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func pose(t:float,dt:float,bob:float,run:float,reach:float,primed:bool):
	var camera:=get_parent() as Camera3D
	if camera:
		var gaze:=Vector2(camera.rotation.y,camera.rotation.x)
		if visible and dt>0.:
			var delta:=Vector2(angle_difference(_gaze.x,gaze.x),gaze.y-_gaze.y)
			_lag=(_lag+delta).limit_length(.25)*exp(-dt*12.)
		else:_lag=Vector2.ZERO
		_gaze=gaze
	# Recover a steady gait envelope across the zero crossings of the foot
	# cycle. Very short holds keep a sprint from opening the fist each step.
	if not visible:
		_drive=0.
		_follow=0.
		_pace=0.
		_last_run=0.
		_hold=0.
	var pumping:=absf(run)>absf(_last_run)
	if pumping or absf(run)>.9:
		_hold=.11
	elif absf(run)<.001 and absf(_last_run)<.001:_hold=0.
	else:_hold=maxf(0.,_hold-dt)
	_last_run=run
	_pace=maxf(absf(run),_pace-dt*(5.8 if _hold<=0. else .11))
	var jog:=smoothstep(.08,.81,_pace)
	_fist=lerpf(_fist,smoothstep(.86,1.31,_pace),1.-exp(-dt*13.))
	_drive=lerpf(_drive,clampf(run*side,-1.4,1.4),1.-exp(-dt*32.))
	_follow=lerpf(_follow,_drive,1.-exp(-dt*12.))
	var lift:=_drive-_follow
	var stretch:=smoothstep(.0,.97,reach)
	ready_height=lerpf(ready_height,1. if primed else .0,1.-exp(-dt*17.))
	var steady:=maxf(stretch,ready_height)
	var arm:=_drive*(1.-steady)
	var speed:=_fist*(1.-steady)
	var front:=maxf(0.,arm)
	var breath:=sin(2.16*t+.34*side)
	# Work on the right, then reflect left. The elbow swings from the
	# shoulder and the forearm folds ahead of the wrist as the arm advances.
	var shoulder:=Vector3(.264,-.204+.003*side+.004*breath,.035)
	shoulder+=Vector3(.046*_lag.x*side,-.043*_lag.y-.28*bob,0.)
	var swing:=.387+.029*side*(1.-jog)-.096*speed+.221*arm
	var spread:=.14-.067*front+.07*speed
	var upper:=Vector3(sin(spread),-cos(spread)*cos(swing),-cos(spread)*sin(swing))
	var elbow:=shoulder+.274*upper
	var elevation:=.582+.025*side*(1.-jog)-.058*speed+.157*arm+.086*lift
	var inward:=.205+.051*front+.025*speed+.011*sin(1.43*t+side)
	var lower:=Vector3(-sin(inward)*cos(elevation),sin(elevation),-cos(inward)*cos(elevation))
	var wrist:=elbow+.279*lower
	wrist=wrist.lerp(Vector3(.248,-.228,-.331),ready_height)
	wrist=wrist.lerp(Vector3(.127,-.133,-.46),stretch)
	var aimed:=Vector3(
		elevation-.282+.093*speed-.074*lift+.019*breath,
		inward+.078+.092*speed+.05*lift,
		-.18-.09*jog-.074*speed+.039*_follow+.019*sin(1.82*t+side))
	aimed=aimed.lerp(Vector3(.30,.39,-.27),ready_height)
	aimed=aimed.lerp(Vector3(.123,.205,-.09),stretch)
	aimed+=Vector3(-_lag.y,-_lag.x*side,_lag.x*side*.57)*.27
	var goal:=Vector3(side*wrist.x,wrist.y,wrist.z)
	var tilt:=Vector3(aimed.x,side*aimed.y,side*aimed.z)
	if not visible or position==Vector3.ZERO:
		position=goal
		rotation=tilt
	visible=true
	position=position.lerp(goal,1.-exp(-dt*35.))
	rotation=rotation.lerp(tilt,1.-exp(-dt*25.))
	# Keep the fabric on the forearm when the wrist turns in its cuff.
	var forearm:=Basis.from_euler(aimed).inverse()*(elbow-wrist).normalized()
	var seam:=Vector3(.22,-.43,1.).normalized()
	_sleeve_joint.quaternion=_sleeve_joint.quaternion.slerp(Quaternion(seam,forearm),1.-exp(-dt*22.))
	lamp.set_shader_parameter("glow",.54+1.23*ready_height+1.85*reach)

	# The little finger closes first. The thumb rests against the curled
	# index, then moves clear before a reach. Close on the return stroke.
	var close:=minf(1.,maxf(0.,_last_reach-reach)/maxf(.001,dt)*.2)
	_grip=lerpf(_grip,close,1.-exp(-dt*17.))
	_last_reach=reach
	for i in 4:
		var j:float=i
		var curl:=clampf(.42+.091*j+.235*jog+.461*_fist+.029*sin(t*2.43+j*.55+side)-stretch*(.83-j*.037)-.23*ready_height+_grip*.54,.02,1.11)
		var rot:=Vector3(-.92*curl+.047*lift,.088*(1.4-i)*(1.-.7*curl),.027*(1.5-i)*curl)
		var response:=1.-exp(-dt*(27.-j*2.))
		digits[i][0].rotation=digits[i][0].rotation.lerp(rot,response)
		digits[i][1].rotation.x=lerpf(digits[i][1].rotation.x,-curl*1.32,response)
		digits[i][2].rotation.x=lerpf(digits[i][2].rotation.x,-curl*.684,response)
	var tuck:=(.36*jog+.64*_fist)*(1.-steady)
	thumb_root.rotation=Vector3(-.21-.235*tuck,.72-.02*tuck+.12*stretch,-.43+.18*tuck)
	thumb.rotation=Vector3(-.29-.037*lift+.14*stretch+.12*tuck,-.73+.33*stretch+.075*tuck,.12)
	thumb_tip.rotation=Vector3(-.38+.23*stretch-.17*_grip+.10*tuck,-.11-.74*tuck,.0)

# Keep both wrists on their handles even when the lookout turns around.
func grip_oar(shaft:Transform3D,elbow:Vector3):
	global_transform=shaft.translated_local(Vector3(0,.043,.103))
	var target:Vector3=_sleeve_joint.get_parent().to_local(elbow)
	_sleeve_joint.quaternion=Quaternion(Vector3(.22,-.43,1.).normalized(),target.normalized())
	_sleeve_joint.scale.z=clampf(target.length()/.51,.82,1.58)
	for i in 4:
		digits[i][0].rotation=Vector3(-.84-i*.027,.033*(1.5-i),0)
		digits[i][1].rotation=Vector3(-1.28,0,0)
		digits[i][2].rotation=Vector3(-.91,0,0)
	thumb_root.rotation=Vector3(-.32,.68,-.63)
	thumb.rotation=Vector3(-.26,-.97,.28)
	thumb_tip.rotation=Vector3(-.41,-.88,0)
