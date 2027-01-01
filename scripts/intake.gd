extends "res://scripts/station.gd"

# Werkspforte. All dimensions below are metres. The two transverse halls
# connect every wing without moving the player to a different room.
const PAPER=Color("dfd3a9")
const HONEY=Color("ffb55e")
const SURGICAL=Color("96ccde")
const STOP=Color("dc5a38")
const SPAWN=Vector3(0,0,.24)
const RADIUS=.32
const READER=100
const BOOK=101
const BAG=102
const KEY=103
const LOCKER=104
const BADGE=105
const LOG=106
const PHONE=107
const CAN=108
const FILE=109
const EMPTY=110

var solids:Array[Rect2]=[]
var walls:Array[Rect2]=[]
var points:Dictionary={}
var cupboard:Node3D
var pass_card:Node3D
var personal_key:Node3D
var lid:Node3D
var shutter:Node3D
var reader_light:MeshInstance3D
var curtain:Node3D
var receiver:Node3D
var clock_hand:Node3D
var late_light:OmniLight3D
var ambulance:OmniLight3D
var desk_lamp:OmniLight3D
var locker_glow:OmniLight3D
var patient:Node3D
var indicator:MeshInstance3D
var rotors:=[]
var page:=0
var remaining:=0.
var ring:=0.
var cupboard_angle:=0.
var door_height:=0.
var bag_angle:=0.
var state_bits:=0
var dial:=0.
const OPEN_BAG=1
const HAS_KEY=2
const OPEN_LOCKER=4
const HAS_BADGE=8
const CALLED=16
const ANSWERED=32
const UNLOCKED=64
const READ_BOOK=128
const MOVED=256

func _ready():
	rng.seed=16072
	_environment()
	_materials()
	env.ambient_light_color=Color("729695")
	env.ambient_light_energy=.069
	env.fog_light_color=Color("283d41")
	env.fog_density=.021
	env.volumetric_fog_density=.031
	env.tonemap_exposure=1.17
	for a in [["tile","716f60",0],["jade","39685f",1],["ox","7e302b",1],["ivory","9b9686",2],["enamel","395e5b",2],["blue","335562",2],["wine","5b211e",2],["drape","8f9b88",3],["chalk","b6ab8e",4],["dried","4d1813",4]]:
		var m:=ShaderMaterial.new()
		m.shader=preload("res://assets/intake.gdshader")
		m.set_shader_parameter("pattern",a[2])
		m.set_shader_parameter("undercoat",Color(a[1]))
		m.set_shader_parameter("flecks",FIELD)
		paint[a[0]]=m
	var torus:=TorusMesh.new()
	torus.outer_radius=.5
	torus.inner_radius=.37
	torus.rings=24
	torus.ring_segments=7
	units["hoop"]=torus
	var blood:=StandardMaterial3D.new()
	blood.albedo_color=Color("491611")
	blood.roughness=.21
	paint["stain"]=blood
	_shell()
	_hall()
	_office()
	_ward()
	_changing_room()
	_canteen()
	_docks()
	_flush()
	root=Transform3D.IDENTITY

func begin(g,_spawn:float):
	g.pos=SPAWN
	g.desired_pos=g.pos
	g.yaw=0.
	g.pitch=-.04
	g.safe=true
	g.active=false
	g.threat=0.
	g.steps=0.
	state_bits=0
	page=0
	remaining=0.
	ring=0.
	cupboard_angle=0.
	door_height=0.
	bag_angle=0.
	dial=0.
	display(g)

func state()->Array:
	return [state_bits,page,remaining,ring,cupboard_angle,door_height,bag_angle,dial]

func read_state(p:Array):
	state_bits=int(p[0])
	page=int(p[1])
	remaining=p[2]
	ring=p[3]
	cupboard_angle=p[4]
	door_height=p[5]
	bag_angle=p[6]
	dial=p[7]

func _has(flag:int)->bool:
	return (state_bits&flag)!=0

func _blocked(p:Vector2)->bool:
	if not _has(MOVED) and p.distance_squared_to(Vector2(-6.95,-22.41))<.32:return true
	for rect in solids:
		if rect.has_point(p):return true
	return door_height<2.1 and p.y< -29.92 and absf(p.x)<2.05

func advance(g,dt:float):
	var old:Vector3=g.pos
	var dir:=Basis(Vector3.UP,g.yaw)*Vector3(g.movement.x,0,g.movement.y)
	var rate:=1.6 if g.sliding else (4.87 if g.sprinting else 2.95)
	var step:=Vector2(dir.x,dir.z)*rate*dt
	var point:=Vector2(old.x,old.z)
	var parts:=maxi(1,ceili(step.length()/.12))
	step/=parts
	for i in parts:
		if not _blocked(point+Vector2(step.x,0)):point.x+=step.x
		if not _blocked(point+Vector2(0,step.y)):point.y+=step.y
	g.pos=Vector3(point.x,0,point.y)
	g.eye_height=lerpf(g.eye_height,.81 if g.sliding else 1.57,1.-exp(-dt*12.))
	g.walk_rate=old.distance_to(g.pos)/maxf(.001,dt)
	g._stride(dt)
	remaining=maxf(0.,remaining-dt)
	if remaining<=0 or (page!=0 and g.walk_rate>.6 and remaining<5.55):page=0
	ring=maxf(0.,ring-dt)
	dial+=dt
	if _has(OPEN_BAG):bag_angle=move_toward(bag_angle,1.,dt*1.72)
	if _has(OPEN_LOCKER):cupboard_angle=move_toward(cupboard_angle,1.,dt*1.13)
	if _has(UNLOCKED):
		door_height=move_toward(door_height,3.54,dt*1.5)
		if g.pos.z< -31.1 and g.curtain<=0.:
			g.curtain=.001
			g._event(11)
	if _has(HAS_KEY) and not _has(CALLED) and (point.x> -3.1 or point.y> -12. or point.y< -23.):
		state_bits|=CALLED
		ring=4.2
		g._event(60)
	if _has(CALLED) and not _has(MOVED) and point.x> -1.5:
		state_bits|=MOVED

func _visible_target(n:int)->bool:
	match n:
		BAG:return not _has(OPEN_BAG)
		KEY:return _has(OPEN_BAG) and bag_angle>.68 and not _has(HAS_KEY)
		LOCKER:return not _has(OPEN_LOCKER)
		BADGE:return _has(OPEN_LOCKER) and cupboard_angle>.82 and not _has(HAS_BADGE)
		READER:return not _has(UNLOCKED)
	return true

func target(g)->int:
	var index:=0
	var best:=INF
	var eyes:Vector3=g.pos+Vector3.UP*g.eye_height
	var aim:Vector3=g._aim()
	for n in points:
		if not _visible_target(n):continue
		var point:Vector3=points[n]
		var v:=point-eyes
		var dist:=v.length()
		if dist>2.65 or dist<.02:continue
		var dot:=v.dot(aim)
		var offset:float=(v-dot*aim).length()
		if dot<=0.:continue
		var reach:=.48 if n in [BAG,KEY,BOOK,LOG,FILE,CAN] else .36
		if offset>reach+.058*dist:continue
		var covered:=false
		for rect in walls:
			if AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(rect.size.x,5.,rect.size.y)).intersects_segment(eyes,point)!=null:
				covered=true
				break
		if covered:continue
		var score:=offset+.11*dist
		if score<best:
			best=score
			index=n
	return index

func hand(g)->int:
	return 2 if target(g) in [LOCKER,READER,BAG,PHONE,EMPTY] else 1

func prompt(g)->String:
	var n:=target(g)
	if n==page and remaining>0:return "Ablegen"
	match n:
		READER:return "Ausweis vorhalten" if _has(HAS_BADGE) else "Kartenleser"
		BOOK:return "Schichtbuch"
		BAG:return "Jacke durchsuchen"
		KEY:return "Spindschlüssel"
		LOCKER:return "Spind 17 aufschließen" if _has(HAS_KEY) else "Spind 17"
		BADGE:return "Werksausweis"
		LOG:return "Wachbuch"
		PHONE:return "Hörer abnehmen"
		CAN:return "Postkarte"
		FILE:return "Patientenakte"
		EMPTY:return "Spind 18"
	return ""

func act(g,which:int):
	var n:=target(g)
	if n==0:return
	if hand(g)!=which:
		g._event(1)
		return
	if page==n and remaining>0.:
		page=0
		remaining=0.
		return
	page=n
	remaining=6.4
	match n:
		BAG:
			state_bits|=OPEN_BAG
			page=0
			g._event(41)
		KEY:
			state_bits|=HAS_KEY
			g._event(26)
		LOCKER:
			if _has(HAS_KEY):
				state_bits|=OPEN_LOCKER
				page=0
				g._event(33)
			else:g._event(41)
		BADGE:
			state_bits|=HAS_BADGE
			g._event(26)
		READER:
			if _has(HAS_BADGE):
				state_bits|=UNLOCKED
				page=0
				g._event(11)
			else:g._event(41)
		PHONE:
			state_bits|=ANSWERED
			ring=0.
			g._event(41)
		BOOK:
			state_bits|=READ_BOOK
			g._event(26)
		EMPTY:g._event(41)
		_:g._event(26)

func display(_g):
	cupboard.rotation.y=-1.87*smoothstep(0.,1.,cupboard_angle)
	pass_card.visible=not _has(HAS_BADGE)
	personal_key.visible=not _has(HAS_KEY)
	lid.rotation.x=-1.36*smoothstep(0.,1.,bag_angle)
	shutter.position.y=door_height
	reader_light.material_override=paint.safe if _has(UNLOCKED) else paint.warm
	receiver.position.y=.99+(.006*sin(dial*89.) if ring>0 else 0.)
	receiver.rotation.z=.24 if _has(ANSWERED) else 0.
	receiver.position.x=10.4 if _has(ANSWERED) else 10.
	patient.visible=not _has(MOVED)
	indicator.visible=not _has(HAS_BADGE) and _has(OPEN_LOCKER)

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	late_light.light_energy=1.56 if not _has(HAS_BADGE) else .055
	desk_lamp.light_energy=2.24 if ring<=0. else 4.23+1.6*sin(t*24.)
	ambulance.light_energy=(.37 if _has(MOVED) else 2.54)+.13*sin(t*.71)
	locker_glow.light_energy=1.87 if _has(HAS_KEY) else .33
	clock_hand.rotation.z=-2.56-.025*sin(t*7.)
	patient.rotation.z=.023*sin(t*.86)
	curtain.rotation.y=.035*sin(t*.87)
	for i in rotors.size():rotors[i].rotation.z=t*(.43+.06*i)

func overlay(ui,_g):
	if page==0 or remaining<=0.:return
	var note:Array
	match page:
		LOG:note=["WERKSCHUTZ    /    03.02","Nur die Kranhalle führt noch nach draußen.","R. Kern hat den letzten Ausweis. Siehe Schichtbuch."]
		BOOK:note=["SCHICHTBUCH    /    03.11","Kern, R.   ·   Kranführer   ·   Spind 17","Wegen der Bisswunde zur Sanität gebracht. Bett 2."]
		FILE:note=["SANITÄT    /    BETT 2","R. Kern   ·   Atemstillstand um 03.14 Uhr","03.16 Uhr   Der Patient steht am Fenster."]
		KEY:note=["MESSINGMARKE    /    17","Umkleide   ·   Spind 17",""]
		READER:note=["ZUTRITT GESPERRT","Werksausweis für die Kranhalle erforderlich.",""]
		LOCKER:note=["R. KERN    /    17","Abgeschlossen. Der Schlüssel fehlt.",""]
		PHONE:note=["NEBENSTELLE  02","Jemand atmet am anderen Ende.",""]
		BADGE:note=["WERK 07    /    R. KERN","Kranhalle   ·   Zutritt bei Nachtschicht",""]
		CAN:note=["AN RUDI    /    DONNERSTAG","Paula hat das Licht für dich angelassen.","Fahr vorsichtig. Es wird wieder neblig."]
		EMPTY:note=["H. SEIFERT    /    18","Das Schloss ist zugeschweißt.",""]
		_:return
	var fade:=clampf(remaining*2.,0.,1.)
	var h:int=102 if note[2]=="" else 133
	ui.rect(368,224,704,h,Color(.025,.027,.025,.92*fade))
	ui.rect(368,224,3,h,Color(PAPER,.68*fade))
	ui.txt(395,257,note[0],20,Color(PAPER,fade),true)
	ui.txt(395,293,note[1],19,Color(ui.PAPER,fade))
	if note[2]!="":ui.txt(395,324,note[2],19,Color(ui.PAPER,fade))

func trail(d:float,off:=0.)->Vector3:
	return Vector3(off,0,-d)

func road(_d:float)->float:
	return 0.

func _prop(x:float,z:float,w:float,d:float,wall:=false):
	var rect:=Rect2(x-w*.5,z-d*.5,w,d)
	solids.append(rect.grow(RADIUS))
	if wall:walls.append(rect)

func _wall(x:float,z:float,w:float,d:float,material:="jade"):
	box(Vector3(x,2.4,z),Vector3(w,4.8,d),material)
	box(Vector3(x,.107,z),Vector3(w+.056,.21,d+.056),"rubber")
	box(Vector3(x,3.36,z),Vector3(w+.042,.086,d+.042),"enamel")
	_prop(x,z,w,d,true)

func _sign(at:Vector3,word:String,yaw:=0.,width:=2.46):
	root=Transform3D(Basis(Vector3.UP,yaw),at)
	box(Vector3.ZERO,Vector3(width,.58,.085),"enamel")
	for y in [-.232,.232]:
		box(Vector3(0,y,.045),Vector3(width-.11,.019,.018),"chalk")
	label(Vector3(0,-.013,.061),word,.294,PAPER)
	root=Transform3D.IDENTITY

func _door(x:float,z:float,angle:float,word:String):
	root=Transform3D(Basis(Vector3.UP,angle),Vector3(x,0,z))
	box(Vector3(0,3.89,0),Vector3(2.42,1.83,.24),"jade")
	box(Vector3(0,2.95,0),Vector3(2.47,.15,.39),"steel")
	for s in [-1,1]:
		box(Vector3(s*1.118,1.49,0),Vector3(.17,2.98,.37),"steel")
		box(Vector3(s*1.118,.47,0),Vector3(.18,.92,.38),"rust")
	box(Vector3(0,.012,0),Vector3(2.3,.024,.52),"steel")
	_sign(root*Vector3(0,3.41,.2),word,angle)
	root=Transform3D.IDENTITY

func _tubes(x:float,z:float,y:float,hue:Color,power:float,across:=true)->OmniLight3D:
	root=Transform3D(Basis(Vector3.UP,0. if across else PI/2),Vector3(x,y,z))
	for s in [-1,1]:
		pipe(Vector3(.68*s,(4.8-y)*.5,0),.034,4.8-y,"rust")
		pipe(Vector3(0,-.101,.102*s),.079,1.73,"cold" if hue.b>hue.r else "dim",1)
	box(Vector3.ZERO,Vector3(1.93,.129,.45),"steel")
	box(Vector3(0,-.05,0),Vector3(1.87,.05,.39),"ivory")
	for i in 10:box(Vector3((i-4.5)*.177,-.15,0),Vector3(.018,.04,.48),"steel")
	var l:=light(Vector3(0,-.46,0),hue,power,6.8)
	l.light_volumetric_fog_energy=.88
	root=Transform3D.IDENTITY
	return l

func _shell():
	box(Vector3(0,-.17,-15),Vector3(30.42,.34,34.4),"tile")
	box(Vector3(0,4.96,-15),Vector3(30.45,.32,34.46),"rubber")
	_wall(0,2.,30.4,.24)
	_wall(0,-32.,30.4,.24)
	for s in [-1,1]:
		_wall(15.*s,-15.,.26,34.)
		_wall(2.8*s,-1.,.24,2.4)
		_wall(2.8*s,1.1,.24,1.86)
		_wall(2.8*s,-6.6,.24,2.8)
		_wall(2.8*s,-2.5,.24,.6)
		_door(s*2.8,-4.,-s*PI/2,"UMKLEIDE" if s<0 else "KANTINE")
		_wall(2.8*s,-17.5,.24,11.,"ox" if s<0 else "jade")
		_wall(2.8*s,-28.6,.24,6.8)
		# Two ways through both wings.
		for z in [-8.,-23.,-12.]:
			var center:=11. if z!= -12. else 7.
			_wall(s*(2.8+center-1.2)*.5,z,center-4.,.24)
			_wall(s*(center+1.2+15.)*.5,z,13.8-center,.24)
			var word:String
			if z==-8.:word="UMKLEIDE" if s<0 else "KANTINE"
			else:word="SANITÄT" if s<0 else "SCHICHTBÜRO"
			_door(s*center,z,0. if z==-12. else PI,word)
		for j in 9:
			var z:float=[.93,-1.72,-6.61,-7.72,-14.15,-17.92,-21.69,-26.04,-29.23][j]
			box(Vector3(s*2.59,2.36,z),Vector3(.32,4.73,.34),"steel")
			box(Vector3(s*2.59,.48,z),Vector3(.38,.96,.4),"enamel")
			box(Vector3(s*2.59,3.98,z),Vector3(.51,1.13,.37),"steel",Vector3(0,0,-s*.55))
			_prop(s*2.59,z,.32,.34)
		for j in 4:
			var x:float=s*(1.46+j*.24)
			pipe(Vector3(x,4.29,-15),.19 if j%2 else .25,33.6,"rust" if j else "blue",2)
			for k in 15:
				pipe(Vector3(x,4.29,-k*2.2),.265,.08,"steel",2)
		for z in [.87,-6.4,-12.,-21.7,-28.]:
			box(Vector3(s*1.67,4.09,z),Vector3(1.86,.11,.14),"steel")
	for i in 12:
		var z:=1.-i*2.88
		box(Vector3(0,4.65,z),Vector3(30.,.31,.27),"steel")
		box(Vector3(0,4.46,z),Vector3(30.,.049,.39),"rust")
	for z in [-10.,-24.65]:
		for i in 3:
			pipe(Vector3(0,3.83,z+i*.27),.21,29.89,"rust" if i else "steel",1)
		for x in [-12.,-6.,0.,6.,12.]:
			for i in 3:pipe(Vector3(x,3.83,z+i*.27),.29,.116,"steel",1)
			box(Vector3(x,3.61,z+.27),Vector3(.14,.08,.92),"rust")
		for s in [-1,1]:
			var x:float=14.75*s
			_pipe_rack(x,z,-s*PI/2)
	for x in [-14.74,14.74]:
		for z in [-3.3,-17.63]:
			_window(x,z,signf(-x)*PI/2)
	_tubes(.05,.4,3.91,SURGICAL,3.52)
	_tubes(0.,-13.37,3.88,Color("66bdbe"),2.84,false)
	_tubes(0.,-23.04,3.51,HONEY,2.36)
	for x in [-10.,9.2]:
		_tubes(x,-10.,3.36,Color("8cd3cd"),1.95)
		_tubes(x,-24.71,3.37,Color("ef9460"),1.72)

func _pipe_rack(x:float,z:float,angle:float):
	root=Transform3D(Basis(Vector3.UP,angle),Vector3(x,0,z))
	for j in 6:
		var u:float=(j-2.5)*.49
		pipe(Vector3(u,2.26,.16),.32,4.55,"rust" if j%3 else "wine")
		for y in [.29,1.18,3.16]:
			pipe(Vector3(u,y,.16),.39,.12,"steel")
		if j%2==1:
			pipe(Vector3(u,1.43,.48),.082,.52,"brass",2)
			batch("hoop","wine",Vector3(u,1.43,.75),Vector3.ONE*.48,Vector3(PI/2,0,0))
	root=Transform3D.IDENTITY
	_prop(x,z,1.38,3.3)

func _window(x:float,z:float,angle:float):
	root=Transform3D(Basis(Vector3.UP,angle),Vector3(x,0,z))
	box(Vector3(0,2.33,.02),Vector3(5.9,2.63,.143),"dark")
	for i in 11:
		for j in 5:
			var u:float=(i-5)*.526
			var y:float=2.33+(j-2)*.49
			box(Vector3(u,y,.111),Vector3(.497,.463,.041),"blue" if rng.randf()<.82 else "rubber")
			if rng.randf()<.12:box(Vector3(u,y,.135),Vector3(.49,.013,.008),"ivory",Vector3(0,0,rng.randf_range(-.8,.8)))
		if i%2==0:pipe(Vector3((i-5)*.526,2.33,.196),.048,2.63,"steel")
	for y in [1.01,2.38,3.65]:box(Vector3(0,y,.19),Vector3(6.,.09,.17),"steel")
	for j in 13:pipe(Vector3((j-6)*.141,.51,.26),.125,.79,"ivory")
	for y in [.12,.87]:pipe(Vector3(0,y,.22),.09,2.21,"steel",1)
	light(Vector3(0,2.83,.56),Color("68a7d6"),2.26,5.74)
	root=Transform3D.IDENTITY
	_prop(x,z,.81,5.8)

func _table(x:float,z:float,w:float,d:float):
	box(Vector3(x,.812,z),Vector3(w,.101,d),"ivory")
	box(Vector3(x,.621,z),Vector3(w-.13,.33,d-.07),"enamel")
	for a in [-1,1]:
		for b in [-1,1]:box(Vector3(x+a*(w*.5-.087),.337,z+b*(d*.5-.08)),Vector3(.078,.674,.079),"steel")
	_prop(x,z,w,d)

func _book(x:float,z:float):
	var a:=Vector3(x,.894,z)
	box(a,Vector3(.71,.078,.49),"wine")
	for s in [-1,1]:
		box(a+Vector3(.17*s,.031,0),Vector3(.326,.031,.453),"chalk",Vector3(0,0,s*.044))
		for j in 12:
			box(a+Vector3(.17*s,.05,-.156+.026*j),Vector3(rng.randf_range(.13,.25),.005,.004),"rubber",Vector3(0,0,s*.044))
	pipe(a+Vector3(0,.084,.013),.031,.45,"brass",2)

func _worklight(x:float,z:float)->OmniLight3D:
	pipe(Vector3(x,.89,z),.39,.044,"rubber")
	pipe(Vector3(x,1.21,z),.059,.61,"brass")
	box(Vector3(x,1.485,z+.19),Vector3(.39,.17,.48),"enamel")
	box(Vector3(x,1.391,z+.19),Vector3(.33,.041,.37),"dim")
	return light(Vector3(x,1.28,z+.21),Color("ffbc6f"),1.65,2.61)

func _paper(x:float,z:float,w:float,d:float,count:int):
	for j in count:
		var p:=Vector3(x+rng.randf_range(-w,w),.012+rng.randf_range(.0,.005),z+rng.randf_range(-d,d))
		var yaw:=rng.randf_range(-2.,2.)
		box(p,Vector3(.221,.007,.302),"chalk",Vector3(.016,yaw,.02))
		for line in 5:
			var off:=Vector3(0,.005,.028*line-.1).rotated(Vector3.UP,yaw)
			box(p+off,Vector3(.168,.004,.006),"rubber",Vector3(.016,yaw,.022))

func _hall():
	_table(-1.19,-6.65,2.48,1.18)
	_book(-.86,-6.36)
	points[LOG]=Vector3(-.86,.95,-6.36)
	_worklight(-1.87,-6.95)
	_sign(Vector3(-1.24,.551,-6.026),"WERKSCHUTZ",0.,1.95)
	_paper(-.56,-6.6,1.3,1.96,15)
	_tubes(.3,-6.06,3.63,HONEY,2.82)
	# Hand-built synchronous clock frozen a minute before the crash.
	root=Transform3D(Basis.IDENTITY,Vector3(-.92,.68,0))
	box(Vector3(0,3.67,-8.13),Vector3(.11,1.14,.14),"steel")
	pipe(Vector3(0,3.18,-8.1),1.18,.23,"rust",2)
	pipe(Vector3(0,3.18,-7.95),1.085,.067,"chalk",2)
	for j in 60:
		var a:=float(j)*PI/30.
		box(Vector3(.472*sin(a),3.18+.472*cos(a),-7.9),Vector3(.018,.089 if j%5==0 else .03,.02),"rubber",Vector3(0,0,-a))
	box(Vector3(.16,3.165,-7.89),Vector3(.36,.043,.027),"dark",Vector3(0,0,-.087))
	box(Vector3(.222,3.162,-7.875),Vector3(.455,.027,.02),"dark",Vector3(0,0,-.11))
	clock_hand=group(self,root*Vector3(0,3.18,-7.854))
	shape(clock_hand,"b","wine",Vector3(0,.16,0),Vector3(.017,.52,.021))
	pipe(Vector3(0,3.18,-7.83),.09,.041,"brass",2)
	light(Vector3(.36,3.08,-7.16),HONEY,1.23,3.5)
	root=Transform3D.IDENTITY
	for j in 2:
		var z:float=-10.-14.75*j
		box(Vector3(0,3.24,z),Vector3(4.41,.56,.11),"enamel")
		label(Vector3(-1.18,3.24,z+.071),"‹  SANITÄT",.285,PAPER)
		label(Vector3(.98,3.24,z+.071),"SCHICHTBÜRO  ›",.27,PAPER)
		for s in [-1,1]:pipe(Vector3(1.76*s,3.86,z),.045,.92,"steel")
		if j==0:_sign(Vector3(.0,3.17,z-.13),"UMKLEIDE  ›",PI,4.45)
	for s in [-1,1]:
		for i in 6:
			var z:float=-13.21-i*1.73
			box(Vector3(s*2.586,.53,z),Vector3(.28,.99,.88),"enamel")
			box(Vector3(s*2.586,.97,z),Vector3(.32,.21,.9),"ivory")
			_prop(s*2.586,z,.3,.9)
		_sign(Vector3(s*2.59,2.27,-16.73),"KRANHALLE "+("‹" if s>0 else "›"),-s*PI/2)
	late_light=_tubes(.27,-18.95,3.72,SURGICAL,1.55)
	# Torn fire hose. There is a route around either side of the spill.
	for j in 49:
		var u:=float(j)*.021
		var p:=Vector3(1.27*sin(u*6.28),.012,-12.1-9.83*u)
		batch("s","stain",p,Vector3(.18+rng.randf()*.37,.013,.38))
		for n in 3:
			batch("s","dried",p+Vector3(rng.randf_range(-.7,.7),.002,rng.randf_range(-.52,.52)),Vector3(.063,.009,.094))
	_sign(Vector3(0,2.03,1.801),"WERK   07",PI,4.4)

func _shelf(x:float,z:float,qty:int):
	for j in qty:
		var a:=x+(j-(qty-1)*.5)*1.12
		box(Vector3(a,1.39,z),Vector3(1.1,2.73,.62),"enamel")
		for n in 5:
			var y:=.36+n*.49
			box(Vector3(a,y,z+.312),Vector3(.99,.44,.03),"rubber")
			for k in 7:
				var p:=Vector3(a+(k-3)*.131,y-.037,z+.414)
				box(p,Vector3(.117,.343,.285),["blue","rust","ivory","enamel"][rng.randi_range(0,3)])
				box(p+Vector3(0,.061,.145),Vector3(.079,.081,.013),"chalk")
				pipe(p+Vector3(0,-.113,.149),.029,.017,"rubber",2)
	_prop(x,z,qty*1.12,1.07)

func _office():
	_shelf(6.7,-22.46,5)
	_shelf(13.48,-22.46,1)
	_wall(9.7,-15.76,6.35,.17,"jade")
	_door(5.33,-15.76,0.,"MEISTER")
	_wall(3.47,-15.76,1.34,.17)
	_table(9.54,-20.,3.92,1.2)
	_book(8.91,-19.72)
	points[BOOK]=Vector3(8.91,.956,-19.72)
	desk_lamp=_worklight(8.08,-20.3)
	# Bakelite telephone and hanging receiver cord.
	box(Vector3(10.,.924,-20.),Vector3(.37,.121,.32),"dark")
	pipe(Vector3(10.,.99,-19.95),.201,.031,"brass")
	for j in 10:pipe(Vector3(10.+.072*sin(j*.627),1.008,-19.95+.072*cos(j*.627)),.031,.009,"dark")
	receiver=group(self,Vector3(10.,.99,-20.12))
	shape(receiver,"b","rubber",Vector3(0,.126,0),Vector3(.46,.081,.077))
	for s in [-1,1]:
		shape(receiver,"t","dark",Vector3(.196*s,.079,0),Vector3(.121,.15,.13))
	for j in 27:batch("hoop","rubber",Vector3(10.21+.0139*j,.902+.011*sin(j*.5),-20.12+.05*cos(j*.32)),Vector3.ONE*.043,Vector3(0,0,1.27))
	points[PHONE]=Vector3(10.,1.12,-20.)
	# Old CRT and tape cartridges.
	box(Vector3(11.,1.18,-20.06),Vector3(.664,.622,.682),"ivory")
	box(Vector3(11.,1.22,-19.704),Vector3(.541,.409,.046),"rubber")
	box(Vector3(11.,1.22,-19.675),Vector3(.441,.338,.026),"dark")
	box(Vector3(11.16,.986,-19.707),Vector3(.05,.025,.048),"safe")
	_tubes(8.59,-13.75,3.34,SURGICAL,2.34)
	_tubes(11.73,-18.22,3.64,HONEY,2.17)
	_paper(8.81,-18.91,2.61,1.84,34)
	_sign(Vector3(6.75,3.1,-22.77),"PERSONALAKTEN",0.,3.31)
	for j in 3:
		var x:=9.65+j*1.25
		box(Vector3(x,1.83,-15.58),Vector3(1.12,1.31,.12),"rust")
		for k in 8:
			box(Vector3(x+rng.randf_range(-.35,.35),rng.randf_range(1.35,2.22),-15.494+.004*k),Vector3(.28,.34,.009),"chalk",Vector3(0,0,rng.randf_range(-.21,.2)))

func _bed(x:float,z:float,number:int):
	_prop(x,z,1.14,2.41)
	box(Vector3(x,.624,z),Vector3(1.13,.13,2.38),"steel")
	box(Vector3(x,.805,z),Vector3(1.06,.22,2.32),"chalk")
	box(Vector3(x,.934,z-.87),Vector3(.88,.16,.41),"cloth",Vector3(.15,0,0))
	for a in [-1,1]:
		for s in [-1,1]:
			var p:=Vector3(x+.528*s,.61,z+1.141*a)
			pipe(p,.061,1.03,"ivory")
			pipe(p-Vector3.UP*.47,.226,.103,"rubber",1)
			pipe(p-Vector3.UP*.47,.119,.13,"steel",1)
		for y in [.49,1.135]:pipe(Vector3(x,y,z+a*1.142),.059,1.125,"ivory",1)
		for j in 9:pipe(Vector3(x+.11*(j-4),.894,z+a*1.142),.036,.49,"steel")
	box(Vector3(x,1.016,z+1.18),Vector3(.471,.241,.046),"blue")
	label(Vector3(x,1.027,z+1.218),"%02d"%number,.176,PAPER)
	for j in 8:
		box(Vector3(x,.916,z+.155*j-.32),Vector3(1.11,.09,.16),"drape",Vector3(.155*sin(j*2.7),.018,.03*cos(j*.4)))
	# Glass infusion bottle, adjustable stand, tubing and roller valve.
	var stand:=Vector3(x+.762,0,z-.53)
	pipe(stand+Vector3.UP*1.07,.043,2.146,"steel")
	pipe(stand+Vector3.UP*.56,.059,1.09,"ivory")
	pipe(stand+Vector3.UP*.056,.457,.069,"steel")
	pipe(stand+Vector3.UP*2.11,.04,.47,"brass",1)
	pipe(stand+Vector3(.208,1.891,0),.171,.364,"ivory")
	pipe(stand+Vector3(.208,1.903,0),.174,.054,"wine")
	pipe(stand+Vector3(.208,1.671,0),.059,.091,"rubber")
	pipe(stand+Vector3(.208,1.174,0),.013,.931,"rust")
	pipe(stand+Vector3(.208,1.28,0),.045,.092,"blue")
	_prop(stand.x,stand.z,.29,.34)

func _ward():
	_tubes(-6.19,-14.53,3.54,SURGICAL,3.28)
	ambulance=_tubes(-9.28,-19.58,3.26,Color("85e3ca"),2.54)
	_sign(Vector3(-7.,2.83,-22.77),"SANITÄT",0.,3.4)
	for i in 2:
		var x:float=-11.63 if i==0 else -4.38
		# Wall-mounted medicine cabinets placed away from the doors.

		box(Vector3(x,1.82,-12.34),Vector3(1.73,1.107,.4),"ivory")
		for side in [-1,1]:box(Vector3(x+.405*side,1.84,-12.556),Vector3(.77,.92,.05),"enamel")
		box(Vector3(x,1.83,-12.593),Vector3(.63,.152,.04),"red")
		box(Vector3(x,1.83,-12.593),Vector3(.152,.63,.04),"red")
		_prop(x,-12.34,1.736,.43)
	_bed(-4.78,-21.38,1)
	_bed(-8.39,-21.38,2)
	# Behind the second bed the missing patient's silhouette will be gone
	# when the corridor phone starts ringing.
	patient=group(self,Vector3(-6.95,0,-22.41))
	shape(patient,"s","rubber",Vector3(0,1.18,0),Vector3(.51,1.05,.29))
	shape(patient,"s","dark",Vector3(.073,1.79,-.062),Vector3(.26,.36,.25),Vector3(.15,0,-.52))
	for s in [-1,1]:
		shape(patient,"t","dark",Vector3(.134*s,.46,0),Vector3(.159,.91,.168))
		shape(patient,"s","rubber",Vector3(.287*s,1.11,.03),Vector3(.12,.84,.121),Vector3(-.2,.0,.163*s))
	# Frayed hospital gown, hanging chin and open fingers in the backlight.
	shape(patient,"s","rubber",Vector3(.139,1.709,.012),Vector3(.188,.248,.18),Vector3(.11,.18,-.34))
	shape(patient,"t","dark",Vector3(.025,1.563,0),Vector3(.175,.255,.165))
	shape(patient,"s","dark",Vector3(0,1.419,0),Vector3(.627,.258,.313),Vector3(.0,.13,-.11))
	for j in 17:
		var a:=j*TAU/17.
		var p:=Vector3(.212*sin(a),1.049+.02*sin(a*3.),.148*cos(a))
		shape(patient,"s","dark",p,Vector3(.146,.921+.116*sin(a*5.),.098),Vector3(-.14*cos(a),0,.153*sin(a)))
	for s in [-1,1]:
		var h:=Vector3(.364*s,.647,.113)
		shape(patient,"s","dark",h,Vector3(.097,.205,.117),Vector3(-.15,.0,.13*s))
		for j in 4:
			shape(patient,"t","dark",h+Vector3(.011*s,-.136,-.04+.026*j),Vector3(.018,.165+.042*cos(j*2.7),.018),Vector3(.11*j,.0,-.165*s))
		shape(patient,"s","dark",Vector3(.126*s,.088,.079),Vector3(.167,.174,.311))
	light(Vector3(-6.83,1.43,-22.72),Color("ff6437"),1.58,2.73)
	# Track and pleated screen between the two beds.
	curtain=group(self,Vector3(-6.32,0,-22.68))
	pipe(Vector3(-6.32,3.06,-21.16),.046,3.37,"steel",2)
	for j in 21:
		var p:=Vector3(.063*sin(j*1.06),1.51,.121*j+.105)
		shape(curtain,"b","drape",p,Vector3(.074,2.514+.047*cos(j),.193),Vector3(0.,.61*cos(j*1.06),0.))
		shape(curtain,"t","steel",p+Vector3.UP*1.39,Vector3(.017,.341,.017))
	_prop(-6.32,-21.37,.18,2.77)
	_table(-7.74,-19.53,1.93,.78)
	var at:=Vector3(-7.96,.944,-19.42)
	box(at,Vector3(.81,.125,.51),"cloth",Vector3(0.,-.068,0.))
	for s in [-1,1]:
		batch("s","enamel",at+Vector3(s*.492,.053,-.037),Vector3(.261,.18,.654),Vector3(.015,.39*s,.0))
	lid=group(self,at+Vector3(0,.098,-.237))
	shape(lid,"b","enamel",Vector3(0,.0,.223),Vector3(.83,.059,.461))
	shape(lid,"b","chalk",Vector3(.106,.03,.254),Vector3(.279,.021,.132),Vector3(0,-.1,0))
	personal_key=group(self,at+Vector3(.014,.081,.036),-.15)
	shape(personal_key,"hoop","brass",Vector3.ZERO,Vector3.ONE*.157)
	shape(personal_key,"b","brass",Vector3(.139,0,0),Vector3(.169,.032,.026))
	shape(personal_key,"b","brass",Vector3(.207,0,.026),Vector3(.039,.032,.059))
	shape(personal_key,"b","dim",Vector3(-.135,0,.0),Vector3(.15,.024,.105))
	points[BAG]=at+Vector3.UP*.139
	points[KEY]=at+Vector3.UP*.126
	_worklight(-7.13,-19.61)
	_table(-12.29,-15.93,2.29,1.2)
	_book(-12.03,-15.61)
	points[FILE]=Vector3(-12.03,.96,-15.61)
	_worklight(-13.08,-16.29)
	for j in 9:
		var p:=Vector3(-12.91+j*.181,.981,-16.25+rng.randf_range(-.14,.11))
		pipe(p,.104,.219,"wine")
		pipe(p,.108,.107,"chalk")
		pipe(p+Vector3.UP*.139,.083,.061,"steel")
	_paper(-10.93,-16.57,1.49,2.02,16)
	for i in 56:
		batch("s","stain",Vector3(-8.43+rng.randf_range(-.42,.39),.997,-20.71+rng.randf_range(-.41,.4)),Vector3(.112,.044,.182))

func _locker(x:float,n:int):
	var at:=Vector3(x,0,-7.411)
	box(at+Vector3(0,1.249,-.286),Vector3(.815,2.39,.161),"dark")
	for s in [-1,1]:
		box(at+Vector3(.401*s,1.249,0),Vector3(.044,2.39,.722),"enamel")
	for y in [.144,1.076,1.78,2.432]:box(at+Vector3(0,y,0),Vector3(.813,.057,.69),"steel")
	if n==17:
		pass_card=group(self,at+Vector3(.017,1.47,.128))
		shape(pass_card,"b","chalk",Vector3.ZERO,Vector3(.237,.157,.028))
		shape(pass_card,"b","wine",Vector3(0,.051,.021),Vector3(.232,.044,.011))
		shape(pass_card,"b","dark",Vector3(-.059,-.014,.024),Vector3(.073,.084,.013))
		for s in [-1,1]:shape(pass_card,"b","rust",Vector3(s*.067,.18,0),Vector3(.022,.289,.021),Vector3(0,0,-s*.18))
		indicator=shape(pass_card,"b","dim",Vector3(.057,-.021,.024),Vector3(.107,.017,.024))
		points[BADGE]=at+Vector3(0,1.455,.2)
		points[LOCKER]=at+Vector3(0,1.42,.45)
		cupboard=group(self,at+Vector3(-.371,.0,.389))
		shape(cupboard,"b","blue",Vector3(.379,1.269,0),Vector3(.751,2.281,.073))
		shape(cupboard,"b","ivory",Vector3(.38,1.95,.05),Vector3(.416,.241,.035))
		label(Vector3(.38,1.95,.081),"17",.2,Color("191a18"),cupboard)
		label(Vector3(.38,1.665,.053),"R. KERN",.131,PAPER,cupboard)
		shape(cupboard,"b","brass",Vector3(.651,1.265,.066),Vector3(.051,.242,.067))
		for k in 6:shape(cupboard,"b","dark",Vector3(.38,.49+k*.069,.039),Vector3(.413,.021,.019))
		locker_glow=light(at+Vector3(.21,1.775,.561),HONEY,.33,1.94)
	else:
		box(at+Vector3(0,1.266,.39),Vector3(.752,2.282,.073),"enamel")
		box(at+Vector3(.277,1.265,.452),Vector3(.051,.242,.061),"brass")
		box(at+Vector3(0,1.95,.445),Vector3(.38,.24,.036),"chalk")
		label(at+Vector3(0,1.95,.477),str(n),.193,Color("191a18"))
		for k in 6:box(at+Vector3(0,.49+k*.069,.431),Vector3(.412,.025,.02),"rubber")
		if n==18:points[EMPTY]=at+Vector3(0,1.42,.47)

func _changing_room():
	_tubes(-8.,-3.82,3.15,Color("79bbb6"),3.12)
	_tubes(-5.,-6.19,3.5,HONEY,1.96,false)
	for j in 7:_locker(-6.28+.863*(j-3),14+j)
	_prop(-6.28,-7.47,6.03,1.09)
	_sign(Vector3(-6.28,2.94,-7.78),"SPINDE      14 – 20",0.,3.99)
	for i in 2:
		var x:float=-6.66-i*4.74
		for j in 4:box(Vector3(x,.531,-2.16+.148*j),Vector3(3.47,.077,.139),"rust")
		for s in [-1,1]:
			box(Vector3(x+1.36*s,.247,-1.971),Vector3(.093,.494,.567),"steel")
		_prop(x,-1.937,3.47,.602)
	for k in 9:
		var p:=Vector3(-4.2-k*1.14,2.04,1.54)
		pipe(p,.059,.434,"brass",2)
		if k in [0,2,5,6]:
			batch("s","cloth",p-Vector3.UP*.643,Vector3(.57,1.24,.251))
			for s in [-1,1]:
				batch("s","enamel",p+Vector3(.27*s,-.584,0),Vector3(.175,.976,.159),Vector3(.17,0,.12*s))
				pipe(p+Vector3(s*.142,-1.678,.326),.21,.38,"rubber")
	for j in 15:
		var u:=float(j)/15.
		batch("s","stain",Vector3(-6.4+u*3.1,-.002,-6.29+u*2.4+.12*sin(j*3.)),Vector3(.105,.023,.276),Vector3(0,.84,0))

func _canteen():
	_tubes(7.68,-3.35,3.7,Color("bdd9cb"),2.45)
	for x in [6.69,11.75]:
		for z in [-5.62,-.064]:
			_table(x,z,3.14,.91)
			for s in [-1,1]:
				box(Vector3(x,.498,z+s*.865),Vector3(3.11,.104,.41),"rust")
				for k in [-1,1]:pipe(Vector3(x+1.26*k,.249,z+s*.88),.12,.51,"steel")
				_prop(x,z+.865*s,3.13,.41)
			for i in 3:
				var p:=Vector3(x-1.1+i*.84,.88,z+rng.randf_range(-.18,.18))
				pipe(p,.361,.031,"chalk")
				pipe(p,.27,.04,"rust")
				pipe(p+Vector3(.315,.097,.022),.163,.226,"ivory")
				pipe(p+Vector3(.315,.208,.022),.13,.008,"dark")
	points[CAN]=Vector3(7.08,.975,-5.27)
	box(Vector3(7.08,.915,-5.27),Vector3(.34,.012,.22),"dim",Vector3(0,.26,.02))
	_sign(Vector3(7.06,2.83,-7.777),"AUSGABE",0.,2.65)
	for j in 2:
		var p:=Vector3(4.306+j*1.31,1.13,-7.31)
		box(p,Vector3(1.21,2.207,.887),"wine")
		box(p+Vector3(-.074,.133,.45),Vector3(.909,1.66,.08),"dark")
		for k in 6:
			for n in 4:pipe(p+Vector3(-.38+n*.189,k*.24-.479,.498),.151,.214,"rust" if n%2 else "blue")
			box(p+Vector3(-.087,k*.24-.599,.497),Vector3(.839,.019,.181),"steel")
		box(p+Vector3(0,.89,.53),Vector3(.91,.028,.05),"dim")
		_prop(p.x,p.z,1.2,1.06)
	light(Vector3(5.,1.5,-6.51),Color("ef633a"),2.1,3.24)

func _docks():
	for s in [-1,1]:
		_wall(s*8.74,-27.,12.45,.24)
		_wall(s*2.23,-30.41,.73,.31)
		box(Vector3(1.89*s,1.94,-30.41),Vector3(.18,3.82,.38),"steel")
		box(Vector3(1.89*s,1.2,-30.17),Vector3(.182,1.72,.121),"stripe")
		for k in 2:
			var p:=Vector3(s*(6.26+k*5.44),2.1,-26.619)
			pipe(p,3.81,.272,"rubber",2)
			batch("hoop","rust",p+Vector3.BACK*.179,Vector3.ONE*3.65,Vector3(PI/2,0,0))
			var fan:=group(self,p+Vector3.BACK*.211)
			rotors.append(fan)
			for j in 8:
				var a:=j*PI*.25
				shape(fan,"b","enamel",Vector3(.887*sin(a),.887*cos(a),0),Vector3(.344,1.424,.049),Vector3(.0,.52,-a))
			pipe(p+Vector3.BACK*.288,.341,.272,"brass",2)
			for j in range(-10,11):
				var u:=j*.161
				pipe(p+Vector3(u,0,.626),.031,2.*sqrt(3.05-u*u),"steel")
			light(p+Vector3.BACK*.732,Color("5bbcc3"),1.95,4.6)
			_prop(p.x,p.z,3.8,1.381)
	shutter=group(self,Vector3(0,0,-30.41))
	shape(shutter,"b","steel",Vector3(0,1.77,0),Vector3(3.82,3.54,.189))
	for j in 23:shape(shutter,"b","blue",Vector3(0,.137+.151*j,.11),Vector3(3.69,.097,.075))
	shape(shutter,"b","stripe",Vector3(0,.213,.16),Vector3(3.68,.31,.043))
	_sign(Vector3(0,3.829,-30.29),"KRANHALLE",0.,3.87)
	box(Vector3(2.04,1.407,-30.06),Vector3(.45,.673,.208),"dark")
	reader_light=shape(self,"b","warm",Vector3(2.04,1.619,-29.939),Vector3(.297,.048,.045))
	label(Vector3(2.04,1.421,-29.923),"AUSWEIS",.078,PAPER)
	box(Vector3(2.04,1.277,-29.929),Vector3(.334,.061,.041),"brass")
	points[READER]=Vector3(2.04,1.45,-29.864)
	_tubes(0.,-27.48,3.74,Color("ff9354"),2.55)
	light(Vector3(1.77,1.98,-29.34),Color("ff6223"),2.42,3.15)
	light(Vector3(0,2.72,-31.44),SURGICAL,3.,3.)
