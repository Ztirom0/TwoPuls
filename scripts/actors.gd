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

# Two dense continuous meshes, sculpted in rest space and weighted to
# 17 pivots. A single rig drives skin, teeth, nails, hair and restraints.
const HULL=preload("res://assets/stalker_hull.res")
const SKULL=preload("res://assets/stalker_skull.res")
const DERMIS=preload("res://assets/dermis.gdshader")
var rig:Skeleton3D
var bones:Array[Node3D]=[]
var heels:Array[Node3D]=[]
var neck:Node3D
var chains:Array[Node3D]=[]
var iris:ShaderMaterial
var wrappings:Node3D

func _skin(asset:ArrayMesh,material:ShaderMaterial,offset:Vector3):
	var binding:=Skin.new()
	for i in bones.size():
		var rest:=rig.get_bone_rest(i)
		binding.add_bind(i,rest.affine_inverse()*Transform3D(Basis.IDENTITY,offset))
	var part_mesh:=MeshInstance3D.new()
	part_mesh.mesh=asset
	part_mesh.skin=binding
	part_mesh.skeleton=NodePath("..")
	part_mesh.material_override=material
	# Flexible digits, the raised hands and the forward lunge all exceed
	# the mesh's neutral bounds at some point in the chase.
	part_mesh.custom_aabb=AABB(Vector3(-1.6,-.38,-1.23),Vector3(3.2,2.95,3.55))
	rig.add_child(part_mesh)

func _palette(key:String,kind:int)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=DERMIS
	mat.set_shader_parameter("grain",w.FIELD)
	mat.set_shader_parameter("region",kind)
	w.paint[key]=mat
	return mat

func make(world,cam:Camera3D):
	make_creature(world,world)
	for s in [-1,1]:
		var hand:=Glove.new()
		cam.add_child(hand)
		hands.append(hand)
		hand.fit(s)
		hand.visible=false

func make_creature(world,parent:Node3D)->Node3D:
	w=world
	stalker=w.group(parent)
	spine=w.group(stalker,Vector3(0,1.01,0))
	neck=w.group(spine,Vector3(0,.622,-.059))
	head=w.group(neck,Vector3(0,.219,.199))
	jaw=w.group(head)
	bones.assign([stalker,spine,neck,head,jaw])
	flesh=_palette("mask",1)
	var hide:=_palette("hide",0)
	iris=_palette("iris",2)
	surface("gum",2,"481615")
	surface("enamel",3,"bbac84")
	_palette("locks",3)
	_palette("wrapping",4)
	marrow=surface("cord",6,"702520")
	glisten=surface("slick",7,"887673")
	surface("pit",5,"260506")
	surface("orbit",2,"220f10")
	surface("talon",3,"463831")
	for s in [-1,1]:_limb(s)
	_restraint()
	_skull()
	flush()
	rig=Skeleton3D.new()
	stalker.add_child(rig)
	# The Node3D hierarchy already propagates the parents' transforms.
	# Each skin matrix therefore takes a pose in stalker space.
	var local:=stalker.global_transform.affine_inverse()
	for i in bones.size():
		rig.add_bone("joint_%02d"%i)
		var rest:=local*bones[i].global_transform
		rig.set_bone_rest(i,rest)
		rig.set_bone_pose(i,rest)
	_skin(HULL,hide,Vector3.ZERO)
	_skin(SKULL,flesh,Vector3(0,1.851,.14))
	aura=w.light(Vector3(0,1.6,-.52),Color("cc4728"),1.3,2.4,stalker)
	cold_glint=w.light(Vector3(-.26,2.10,.44),Color("acd8e5"),.025,.84,stalker)
	cold_glint.light_volumetric_fog_energy=0.
	return stalker

func _limb(s:int):
	var upper:Node3D=w.group(spine,Vector3(.302*s,.632,.005))
	var elbow:Node3D=w.group(upper,Vector3(.206*s,-.555,-.09))
	var wrist:Node3D=w.group(elbow,Vector3(.039*s,-.525,.161))
	var thigh:Node3D=w.group(stalker,Vector3(.111*s,1.003,-.018))
	var knee:Node3D=w.group(thigh,Vector3(.056*s,-.445,.091))
	var heel:Node3D=w.group(knee,Vector3(.015*s,-.43,-.175))
	bones.append_array([upper,elbow,wrist,thigh,knee,heel])
	arms.append(upper)
	elbows.append(elbow)
	wrists.append(wrist)
	legs.append(thigh)
	knees.append(knee)
	heels.append(heel)
	for j in 4:
		var x:float=.135+.032*j
		var toe:=Vector3(s*(x+.005*(j-2)-.182),-.097,.262-.016*j)
		strip(heel,"talon",[toe-Vector3.BACK*.024,toe,toe+Vector3(.004*s,-.007,.036),toe+Vector3(.009*s,-.018,.046)],[.012,.017,.007,.0004],.64)
		var u:float=(j-1.42)*.031
		var length:float=[.205,.257,.227,.162][j]
		var tip:=Vector3(s*(.505+.038*j+u-.547),-.122-length,.145)
		_claw(wrist,tip,s,.095-.009*j)
	_claw(wrist,Vector3(-.126*s,-.172,.124),s,.052)
	# Broken manacle with five interlocking, swinging links.
	if s<0:
		for i in 3:
			var p:=Vector3(-.034,.137-.034*i,.125+.01*i)
			strip(elbow,"rust" if i!=1 else "rubber",[p+Vector3(0,-.507,-.011),p+Vector3(0,-.516,-.007),p+Vector3(0,-.54,-.003),p+Vector3(0,-.546,0)],[.054,.061,.061,.054],1.,20)
		var pivot:=elbow
		for i in 5:
			pivot=w.group(pivot,Vector3(-.092,-.414,.122) if i==0 else Vector3(0,-.064,0))
			chains.append(pivot)
			var points:=[]
			var radii:=[]
			for j in 15:
				var a:=TAU*j/14.
				points.append(Vector3(.021*cos(a),-.036+.039*sin(a),0))
				radii.append(.0055)
			strip(pivot,"rust",points,radii,1.,7)

func _claw(node:Node3D,p:Vector3,side:float,length:float):
	var bend:=Vector3(.008*side,.019,length*.62)
	strip(node,"talon",[p+Vector3(0,-.003,-.029),p,p+bend*.55-Vector3.UP*.009,p+bend,p+Vector3(-.006*side,.068,length)],[.007,.013,.012,.008,.00023],.78,10)

# Tattered remains of a patient restraint. Layers use their own pivot
# so the trailing ends lag behind the pelvis when the creature turns.
func _restraint():
	var hip:Node3D=w.group(stalker,Vector3(0,1.005,-.015))
	wrappings=hip
	for j in 6:
		var y:=.153-.037*j
		var r:=.135+.015*j
		var p:=Vector3(0,y,-.021)
		var dy:=Vector3(0,.026,0)
		strip(hip,"wrapping",[p+dy,p,p-dy],[r-.009,r+.007,r+.012],.81,31)
	for i in 25:
		var a:=i*TAU/25.
		var dir:=Vector3(sin(a),0,cos(a))
		var across:=Vector3(cos(a),0,-sin(a))
		var fall:=.165+.086*sin(i*7.7)+.094*cos(i*.717)
		var base:=Vector3(dir.x*.209,-.006,.17*dir.z-.014)
		var middle:=base+dir*.031-Vector3.UP*.096
		var tip:=base+dir*.076+across*.023-Vector3.UP*fall
		strip(hip,"wrapping",[base+Vector3.UP*.095-dir*.034,base,middle,tip],[.047,.063,.045,.009],.213,8)
		if i%2==0:
			strip(hip,"wrapping",[middle,tip,tip-Vector3.UP*.043],[.006,.004,.0003],.53,6)
	strip(hip,"rubber",[Vector3(0,.095,-.021),Vector3(0,.078,-.021),Vector3(0,.04,-.021),Vector3(0,.026,-.021)],[.18,.187,.198,.192],.87,29)
	for i in 3:
		part(hip,"rust",Vector3(.049,.061,.145),Vector3(.097-i*.017,.068-i*.018,.006+i*.007),Vector3(0,.22,.025),"b")
	for i in 8:
		var a:float=-1.52+i*.19
		var x:=Vector3(.198*sin(a),.067,.169*cos(a)-.02)
		strip(hip,"rust",[x-Vector3.UP*.013,x,x+Vector3.UP*.013],[.003,.009,.002])
	# Stitches track the high, angled seam along the left upper arm.
	for i in 9:
		var v:=i/8.
		var p:=Vector3(-.052-v*.102,-v*.3,.095-.016*v)
		var span:=Vector3(.023,-.01,0.)
		strip(arms[0],"steel",[p-span-Vector3.BACK*.024,p-span,p+span,p+span-Vector3.BACK*.023],[.0014,.002,.0017,.0014],1.,6)

func _skull():
	# A second, dark arch sits behind the teeth. The aperture and the
	# sockets themselves are holes carved into the skinned mesh.
	strip(head,"pit",[Vector3(0,-.024,.059),Vector3(0,-.067,.053),Vector3(0,-.135,.038),Vector3(0,-.204,.023)],[.018,.082,.078,.024],.68,27)
	strip(jaw,"gum",[Vector3(0,-.165,.046),Vector3(0,-.124,.069),Vector3(.003,-.127,.084),Vector3(.009,-.135,.098)],[.014,.033,.031,.003],.32,16)
	for s in [-1,1]:
		var eye:Node3D=w.group(head,Vector3(s*.059,.042+.002*s,.125))
		pupils.append(eye)
		# Flattened, convex cornea that disappears behind its almond-shaped lids.
		var profile:=[]
		var radii:=[]
		for j in 17:
			var u:float=(j-8)/8.
			profile.append(Vector3(s*u*.038,.006*u,-.011*u-.004*u*u))
			radii.append(.001+.0186*pow(1.-u*u,.68))
		strip(eye,"iris",profile,radii,.87,22)
		for y in [-1,1]:
			var line:=[]
			var sizes:=[]
			for j in 15:
				var u:float=(j-7)/7.
				var a:=1.-u*u
				line.append(Vector3(.038*u*s,.006*u+a*(.021*y+.0007),-.011*u+.002*a))
				sizes.append(.001+.004*a)
			strip(eye,"orbit",line,sizes,1.,9)
		strip(head,"pit",[Vector3(.007*s,-.022,.172),Vector3(.012*s,-.019,.169),Vector3(.018*s,-.016,.168)],[.002,.004,.001],.63)
		strip(head,"gum",[Vector3(0,-.043,.148),Vector3(.026*s,-.046,.142),Vector3(.043*s,-.055,.128),Vector3(.055*s,-.067,.106)],[.006,.007,.008,.003])
		strip(jaw,"gum",[Vector3(0,-.143,.121),Vector3(.028*s,-.136,.116),Vector3(.046*s,-.122,.096),Vector3(.055*s,-.094,.083)],[.007,.008,.006,.003])
		for j in 5:
			var x:float=s*(.038+.004*j)
			strip(head,"cord",[Vector3(x,-.049,.132-j*.004),Vector3(x*1.12,-.077,.121-j*.004),Vector3(x*1.18,-.116,.104-j*.005),Vector3(x*.89,-.141,.088)],[.0033,.0013,.0009,.004],.73,6)
		for j in 2:
			var x:float=s*(.024+.017*j+.006*s)
			strip(head,"slick",[Vector3(x,-.049,.138),Vector3(x*1.2,-.073,.117),Vector3(x*1.29,-.107,.11),Vector3(x,-.139,.102)],[.0016,.00051,.00029,.0016],.77,6)
		_locks(s)
	_teeth()
	# Oxidised staples on the left side of the scalp.
	for i in 8:
		var y:=.071+i*.01
		var x:=-.034+.015*sin(y*25.)-.19*y
		var z:float=[.14,.144,.142,.137,.133,.131,.126,.118][i]
		var at:=Vector3(x,y,z)
		var bar:=Vector3(.006,.002+sin(i*13.)*.002,.002)
		strip(head,"steel",[at-bar-Vector3.BACK*.008,at-bar+Vector3.BACK*.003,at+Vector3.BACK*.004,at+bar+Vector3.BACK*.003,at+bar-Vector3.BACK*.008],[.0007,.001,.0011,.001,.0008],1.,7)

func _teeth():
	for row in 2:
		var parent:=jaw if row==1 else head
		for j in 16:
			var phase:=sin(j*3.64+row*2.39)
			var x:float=(j-7.5)*.00685
			var deep:=x*x*10.8
			var high:=row==0
			var root:=Vector3(x,-.043-.63*deep,.146-deep*1.24) if high else Vector3(x,-.143+.81*deep,.117-deep*.88)
			var n:=1. if high else -1.
			var fang:bool=j in [2,13] if high else j in [3,14]
			var length:=.016+.005*phase+(.018 if fang else 0.)
			var tip:=root+Vector3(-x*.066+.0014*phase,-length*n,.002+.003*phase)
			var sharp:=.00028 if fang else .0012+.00065*cos(7.*j)
			strip(parent,"enamel",[root+Vector3(0,.006*n,-.004),root,root.lerp(tip,.47)+Vector3.BACK*.002,tip,tip+Vector3(0,-.0013*n,-.001)],[.0017,.00386,.00324,sharp,.00021],1.28,10)
			if not j in [1,5,11]:
				root.z-=.013
				strip(parent,"enamel",[root,root+Vector3(0,-.008*n,0),tip+Vector3(.002,-.006*n,-.014)],[.002,.003,.0001],.97,7)

func _locks(s:int):
	# A ragged widow's peak with clumped strands swept away from one eye.
	for i in 54:
		var u:=float(i)/53.
		var phi:=1.13+u*1.95
		var p:=Vector3(.093*s*sin(phi),.173-.03*u,.092*cos(phi)-.006)
		var brow:=Vector3(s*(.139+.011*sin(i)),.09-.048*u,.123*cos(phi)+.013)
		var extreme:=Vector3(s*(.143+.017*sin(i*2.42)),.014-.083*u,brow.z+.017)
		var end:=Vector3(s*(.133+.039*cos(i*5.31)),-.26-.22*absf(sin(i*3.72)),.012-.194*u+.024*sin(i))
		var w:=.0026+.0047*absf(cos(i*11.74))
		strip(head,"locks",[p,p.lerp(brow,.45)+Vector3(.011*s,.021,.015),brow,extreme,extreme.lerp(end,.53)+Vector3(.027*s,.01,-.011),end],[w,w*1.44,w,w*1.2,w*.68,.0002],.54,6)
	for i in 43:
		var f:=float(i)/42.
		var p:=Vector3(s*(.012+.075*f),.166-.04*f,.019)
		var crest:=Vector3(s*(.039+.081*f+.013*sin(i)),.167-.033*f+.012*sin(7.7*i),.048+.036*cos(i*4.7))
		var temple:=Vector3(.129*s,.111-.05*f,.082-.061*f)
		var loose:=Vector3(s*(.11+.058*f),-.127+.172*sin(i),.123-.109*f)
		var curve:=[]
		var radii:=[]
		for j in 17:
			var u:=j/16.
			var root:=p.lerp(crest,smoothstep(0.,.26,u))
			var bend:=root.lerp(temple,smoothstep(.21,.62,u))
			var v:=bend.lerp(loose,smoothstep(.54,1.,u))
			v+=Vector3(.01*s*sin(u*PI),.008*sin(u*TAU+i*.51),.019*sin(u*PI+.2*i*u))
			curve.append(v)
			radii.append(.00009+.0034*(1.-u*u))
		strip(head,"locks",curve,radii,.48,5)
	for i in 25:
		var a:=i*.06
		var b:=Vector3(.12*s*sin(a),.128,-.123*cos(a))
		var mid:=Vector3(.147*s*sin(a),.019,-.176*cos(a))
		var end:=mid-Vector3(.018*s,.34+.21*absf(sin(i*3.47)),.036)
		strip(head,"locks",[b*.74+Vector3.UP*.071,b,mid,mid.lerp(end,.53)+Vector3(.017*s,.021,-.029),end],[.006,.011,.014,.009,.0001],.6,6)
	for j in 3:
		var root:=Vector3(.108*s,j*.021,.014)
		var tip:=Vector3((.162+j*.046)*s,.298-j*.084,-.074)
		var tine:Node3D=w.group(head)
		crown.append(tine)
		strip(tine,"talon",[root,root.lerp(tip,.34)+Vector3(.047*s,.012,-.041),root.lerp(tip,.68)+Vector3(.031*s,.034,-.061),tip],[.017,.014,.008,.00018])

func pose(t:float,dt:float,pos:Vector3,target:Vector3,pace:float,frozen:bool,deck:int,kill:float):
	stalker.position=pos
	stalker.rotation.y=atan2(target.x-pos.x,target.z-pos.z)
	shift=lerpf(shift,pace,1.-exp(-dt*13.))
	var lunge:=smoothstep(.21,.89,kill)
	var stride_weight:=clampf(shift*.32,0.,1.)*(1.-lunge)
	timewalk=fmod(timewalk+dt*clampf(2.4+shift*2.08,0.,16.8),TAU)
	var stride:=sin(timewalk)
	var plant:=cos(timewalk)
	var sway:=sin(t*2.7)
	var breath:=sin(t*3.1)+.26*sin(t*7.)
	# A double tic travels down the neck. During the charge the eyes lock
	# onto the camera before the jaw opens and the shoulders surge ahead.
	var twitch:=pow(maxf(0.,cos(t*2.36)),29.)
	var jolt:=sin(t*57.)*twitch
	var tilt:=smoothstep(.67,.89,sin(t*1.52+.22*sway))
	convulsion=lerpf(convulsion,1. if frozen else 0.,1.-exp(-dt*10.))
	var bow:=.108+.294*stride_weight+.46*convulsion*(1.-lunge)
	var hip:=1.001+(.056*stride*stride-.069)*stride_weight+.008*breath
	wrappings.position=Vector3(.017*plant*stride_weight,hip+.002,-.015)
	wrappings.rotation=Vector3(.031*breath,.076*stride*stride_weight,-.049*plant*stride_weight)
	spine.rotation=Vector3(bow+.017*breath,.16*stride*stride_weight+.021*sway,.083*plant*stride_weight+.024*breath)
	spine.position=Vector3(.034*plant*stride_weight,hip+.007,0.)
	neck.rotation=Vector3(-.25*bow-.032*breath,.043*jolt,.034*sway-.17*tilt)
	head.rotation=Vector3(-.75*bow-.043+.051*sway,-spine.rotation.y+.04*sin(t*1.72)+.19*jolt,.094+.102*sin(t*2.)+.39*jolt)
	head.rotation.z+=lunge*.116*sin(t*16.)-.08*tilt
	head.rotation.y*=1.-.77*lunge
	var gape:=clampf(.043+.054*breath+.21*stride_weight+.89*lunge+.105*jolt,0.,1.)
	marrow.set_shader_parameter("gape",gape)
	glisten.set_shader_parameter("gape",gape)
	iris.set_shader_parameter("glance",Vector2(.0018*jolt-.008*head.rotation.y,-.004+.001*tilt))
	jaw.position=Vector3(.0019*jolt,-gape*.048,-gape*.009)
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var lift:=side*plant
		var drive:=side*stride*stride_weight
		var curl:=maxf(0.,lift)*stride_weight
		_plant_foot(i,side,hip,drive,curl)
		arms[i].rotation.z=side*(.018+sin(t*1.4)*.042+lunge*.37+.119*stride_weight)
		arms[i].rotation.x=drive*.83-lunge*1.24-.15*stride_weight+.06*breath+.082*side*sway
		elbows[i].rotation.x=-.28-.094*side-.11*sin(t*3.3+i)-lunge*.41-.83*maxf(0.,-drive)
		wrists[i].rotation=Vector3(.19-.34*lift*stride_weight-lunge*.51,side*(.27+.25*sway),side*.16*jolt)
	for i in chains.size():
		var loose:=.08*sin(t*5.-.33*i)+.1*stride_weight*cos(timewalk-i*.42)
		chains[i].rotation=Vector3(.21+loose,PI*.5 if i%2 else .0,.057+loose)
	for bar in crown:bar.visible=deck%2==1
	aura.light_energy=1.12+sin(t*4.1)*.39+lunge*3.37
	cold_glint.light_energy=.019+.011*lunge
	var local:=stalker.global_transform.affine_inverse()
	for i in bones.size():rig.set_bone_pose(i,local*bones[i].global_transform)

func _plant_foot(i:int,s:float,hip:float,drive:float,curl:float):
	# Two-link leg lengths and neutral bends taken from the sculpt. Ankle
	# height controls toe-off, independent of the rotation of the spine.
	var z:=-.084+.329*drive
	var drop:=hip-.126-.241*curl*curl
	var bend:=acos(clampf((z*z+drop*drop-.454*.454-.464*.464)/(2.*.454*.464),-.99,.996))
	var angle:=atan2(-z,drop)-atan2(.464*sin(bend),.454+.464*cos(bend))+.202
	legs[i].position.y=hip
	legs[i].rotation=Vector3(angle,s*.054,s*(.017+.054*curl))
	knees[i].rotation.x=bend-.589
	heels[i].rotation.x=-angle-knees[i].rotation.x+.63*curl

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
