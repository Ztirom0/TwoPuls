extends Node3D
# A fitted left/right pair. Dimensions of each cross-section are in millimetres.
const LEATHER = preload("res://assets/glove.gdshader")
const FIELD = preload("res://assets/field.png")
const SEGMENTS := 20
var mats:={}
var digits:=[]
var thumb:Node3D
var textile:Node3D
var side:float
var ready_height:=0.
var lamp:ShaderMaterial

func fit(hand_side:float):
	side=hand_side
	for d in [["hide","79452a",.36,.41],["suede","a06640",.38,.57],["grip","241e1b",.14,.42],["kevlar","363936",.13,.53],["canvas","48544b",.24,.69],["seam","dabb89",.21,.56],["rubber","12191c",.06,.5],["metal","777267",.17,.23],["led","ff5a23" if side<0 else "5fc9cd",0.,.37]]:
		var m:=ShaderMaterial.new()
		m.shader=LEATHER
		m.set_shader_parameter("grain_map",FIELD)
		m.set_shader_parameter("dye",Color(d[1]))
		m.set_shader_parameter("worn",d[2])
		m.set_shader_parameter("gloss",d[3])
		mats[d[0]]=m
	lamp=mats.led
	textile=_pivot(self,Vector3.ZERO)
	textile.scale.x=side
	# Sleeve, folds, ribbed knit cuff, leather cinch and buckle.
	_loft(textile,"canvas",[[482,103,105,125,-228],[347,92,90,77,-146],[208,83,77,32,-83],[142,74,68,17,-50],[115,68,60,14,-37],[98,77,65,11,-31],[91,70,60,9,-28],[82,61,55,7,-24],[71,70,58,4,-21],[63,66,54,4,-18],[51,55,51,2,-13],[45,60,50,2,-12],[24,49,46,0,-6]],.84)
	_loft(textile,"rubber",[[63,62,54,4,-18],[48,61,51,1,-11],[32,50,43,0,-8],[13,48,38,0,-4],[-5,42,33,0,0]])
	_loft(textile,"hide",[[42,56,46,1,-9],[38,58,46,1,-9],[30,55,45,0,-7],[12,51,40,0,-3],[-1,46,36,0,0],[-13,43,32,0,0]])
	_loft(textile,"grip",[[32,57,46,0,-7],[30,58,47,0,-7],[10,53,43,0,-3],[8,51,42,0,-3]],.85)
	_pad(textile,"metal",Vector3(0,40,19),Vector3(49,8,27))
	_pad(textile,"rubber",Vector3(0,45,19),Vector3(43,5,21))
	for j in 3:
		_pad(textile,"led",Vector3(11*j-11,48,19),Vector3(7,2,11))
	for j in 2:
		_pad(textile,"seam",Vector3(0,38,-j*33+34),Vector3(36,1.8,1.8))
	# Gradually widen the palm at the base of the thumb. Taper at the knuckles.
	_loft(textile,"hide",[[9,44,33,0,0],[-4,42,30,0,0],[-18,45,31,-1,1],[-32,51,32,-4,2],[-51,55,30,-5,2],[-67,54,27,-4,3],[-79,52,24,-3,3],[-90,49,21,-4,1],[-99,42,16,-7,0],[-104,33,12,-9,0]],.78)
	_pad(textile,"grip",Vector3(-3,-19,-53),Vector3(96,27,83))
	_pad(textile,"suede",Vector3(-3,25,-49),Vector3(84,17,59))
	_pad(textile,"grip",Vector3(-3,31,-54),Vector3(78,9,47))
	for j in 3:
		_pad(textile,"kevlar",Vector3(-3,36,-42-j*10),Vector3(54+6*j,4,6))
	for j in 10:
		for s in [-1,1]:
			_pad(textile,"seam",Vector3(-3+s*31,35.65,-34-j*4.3),Vector3(1.4,1.5,2.1))
	# Rigid reinforcements follow the individual phalanges. The overlapping
	# rounded ends keep the fabric continuous when the fingers flex.
	for j in 4:
		var x:float=[-41,-15,11,34][j]
		var z:float=[-94,-98,-95,-86][j]
		var radius:float=[13.4,13.8,12.7,11.3][j]
		var length_scale:float=[.97,1.,.945,.794][j]
		_pad(textile,"grip",Vector3(x,17,z+7),Vector3(radius*1.95,19,29))
		_pad(textile,"suede",Vector3(x,23,z+6),Vector3(radius*1.66,10,23))
		var a:=_pivot(textile,Vector3(x,1,z))
		_finger(a,radius,42*length_scale,0)
		var b:=_pivot(a,Vector3(0,0,-40*length_scale))
		_finger(b,radius*.92,27*length_scale,1)
		var c:=_pivot(b,Vector3(0,0,-25*length_scale))
		_finger(c,radius*.84,23*length_scale,2)
		digits.append([a,b,c])
	var base:=_pivot(textile,Vector3(-32,-7,-24))
	base.rotation=Vector3(-.25,.84,-.49)
	_loft(base,"hide",[[10,18,19,0,0],[0,29,25,0,0],[-19,27,26,0,0],[-39,20,19,0,0],[-54,16,16,0,0]])
	thumb=_pivot(base,Vector3(0,0,-47))
	_finger(thumb,17,34,0)
	var tip:=_pivot(thumb,Vector3(0,0,-32))
	tip.rotation.x=-.44
	_finger(tip,15.2,31,2)

func _pivot(parent:Node,offset:Vector3)->Node3D:
	var joint:=Node3D.new()
	parent.add_child(joint)
	joint.position=offset*.001
	return joint

func _finger(node:Node3D,r:float,h:float,segment:int):
	_loft(node,"grip" if segment==2 else "hide",[[r*.78,r*.3,r*.28,0,0],[r*.4,r*.89,r*.91,0,0],[0,r,r,0,0],[-h*.27,r*1.01,r*.97,0,0],[-h*.68,r*.93,r*.92,0,0],[-h*.84,r*.9,r*.89,0,0],[-h,r*.78,r*.77,0,0],[-h-r*.36,r*.47,r*.48,0,0],[-h-r*.46,r*.08,r*.07,0,0]],.88)
	if segment<2:
		_pad(node,"suede",Vector3(0,r*.86,-h*.46),Vector3(r*1.44,r*.46,h*.76))
		_loft(node,"grip",[[-h*.79,r*.93,r*.94,0,0],[-h*.86,r*.95,r*.96,0,0],[-h*.93,r*.88,r*.91,0,0]])
	else:
		_pad(node,"hide",Vector3(0,r*.83,-h*.26),Vector3(r*1.38,r*.41,h*.55))

func _pad(node:Node,mat:String,at:Vector3,span:Vector3):
	var rings:=[]
	for d in [[.5,.56],[.46,.86],[.34,1.],[-.34,1.],[-.46,.86],[-.5,.56]]:
		rings.append([at.z+span.z*d[0],span.x*.5*d[1],span.y*.5*d[1],at.x,at.y])
	_loft(node,mat,rings,.55)

func _loft(node:Node,mat:String,rings:Array,roundness:=1.):
	var pts:=PackedVector3Array()
	var faces:=PackedInt32Array()
	for i in rings.size():
		var v:Array=rings[i]
		for j in SEGMENTS:
			var a:=TAU*j/SEGMENTS
			var x:=signf(cos(a))*pow(absf(cos(a)),roundness)
			var y:=signf(sin(a))*pow(absf(sin(a)),roundness)
			pts.append(Vector3(v[3]+v[1]*x,v[4]+v[2]*y,v[0])*.001)
			if i==0: continue
			var k:=(i-1)*SEGMENTS+j
			var l:=(i-1)*SEGMENTS+(j+1)%SEGMENTS
			faces.append_array([k,l,k+SEGMENTS,l,l+SEGMENTS,k+SEGMENTS])
	var end:=pts.size()-SEGMENTS
	for j in range(1,SEGMENTS-1): faces.append_array([0,j+1,j,end,end+j,end+j+1])
	var normals:=PackedVector3Array()
	normals.resize(pts.size())
	for i in range(0,faces.size(),3):
		var a:=faces[i]
		var b:=faces[i+1]
		var c:=faces[i+2]
		var n:=(pts[c]-pts[a]).cross(pts[b]-pts[a]).normalized()
		for q in [a,b,c]: normals[q]+=n
	for i in normals.size(): normals[i]=normals[i].normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.material_override=mats[mat]
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.layers=2
	node.add_child(piece)

func pose(t:float,dt:float,bob:float,run:float,reach:float,primed:bool):
	ready_height=lerpf(ready_height,1. if primed else 0.,1.-exp(-dt*15.))
	var stride:=run*side
	var stretch:=reach+.24*ready_height
	var aim:=Vector3(side*(.294-.17*reach+.007*sin(t*1.37+side)),-.234+.106*reach+.029*ready_height+stride*.025+bob*.5+.004*sin(t*2.7+side),-.337-.164*reach-stride*.063)
	if not visible or position==Vector3.ZERO: position=aim
	visible=true
	position=position.lerp(aim,1.-exp(-dt*27.))
	rotation=Vector3(.305+.095*stride-.09*stretch+.028*sin(2.7*t),side*(.29+.15*reach+.08*stride),side*(.30+.16*stretch+.072*sin(1.43*t)))
	lamp.set_shader_parameter("glow",.42+1.27*ready_height+2.01*reach)
	for i in 4:
		var curl:=clampf(.61+i*.078+.087*absf(run)+.045*sin(t*2.7+i*.62)-stretch*.67,0.,1.)
		digits[i][0].rotation=Vector3(-.45*curl+.075,.087*(1.4-i)*(1.-.56*curl),0.)
		digits[i][1].rotation.x=-curl*1.26
		digits[i][2].rotation.x=-curl*.85
	thumb.rotation=Vector3(-.43-.12*stride+.21*reach,-.72+.35*reach,.12)
