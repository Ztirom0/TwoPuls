extends "res://scripts/station.gd"

const Course=preload("res://scripts/course.gd")
const Gun=preload("res://scripts/weapon.gd")
var sliding:Node3D
var gun:Node3D
var pistons:=[]
var shutter:Node3D
var lever:Node3D
var relay:OmniLight3D
var side_room:=false
var flare_box:Node3D
var hatch:Node3D
var belt_strips:=[]

func road(d:float)->float:
	return Course.route(deck,d)

func trail(d:float,offset:=0.)->Vector3:
	return Vector3(road(d)+offset,0,-d)

func width(d:float)->float:
	if side_room and d< -1.7: return 6.28
	if deck==4:return 7.1
	if not Course.duct_at(deck,d).is_empty():return 1.04
	return 3.28

func _ready():
	rng.seed=5007+deck
	theme=deck%4
	_environment()
	_materials()
	env.ambient_light_energy=.103
	env.volumetric_fog_density=.028
	env.fog_density=.023
	env.fog_light_color=[COLD,Color("284655"),Color("1a4553"),Color("72442b"),Color("2d3f48")][deck]
	env.fog_light_energy=.46
	side_room=deck in [1,3]
	var length:float=Course.LENGTH[deck]
	for j in range(0 if side_room else -2,ceili(length/4.)+1):
		_section(j)
	root=Transform3D(Basis.IDENTITY,trail(-7.8))
	if side_room: _shelter()
	else: box(Vector3(0,3.8,0),Vector3(23,8,.4),"wall")
	if deck==4: _armory()
	else: _gate(length)
	if deck==1:_conveyor()
	Course.obstacles(self,deck)
	_flush()

func _section(j:int):
	var start:=4.*j
	var a:=trail(start)
	var b:=trail(start+4.)
	var center:=(a+b)*.5
	var yaw_rad:=atan2(a.x-b.x,4.)
	var half:float=8. if deck==4 else 6.7
	root=Transform3D(Basis.IDENTITY,center)
	box(Vector3(0,-.099,0),Vector3(24,.19,4.002),"floor")
	box(Vector3(0,7.5,0),Vector3(24,.35,4.002),"wall")
	for s in [-1,1]:
		var edge:=half+(1.6 if deck!=4 and j%5==1 else 0.)
		root=Transform3D(Basis(Vector3.UP,yaw_rad),center+Vector3.RIGHT*edge*s)
		box(Vector3(0,3.68,0),Vector3(.51,7.59,a.distance_to(b)+2.),"wall")
		box(Vector3(0,3.7,1.96),Vector3(1.,7.4,.51),"steel")
		if j%5==1: box(Vector3(0,3.68,0),Vector3(4.,7.59,4.53),"wall")
		root=Transform3D(Basis(Vector3.UP,yaw_rad),center)
		var inward:=Vector3.RIGHT*float(s)
		for y in [5.8,6.37,6.94]:
			pipe(inward*(half-.91)+Vector3.UP*y,.49,a.distance_to(b)+1.2,"rust",2)
		if deck!=4:
			for u in 3:
				var pos:=trail(start+u*1.33333,s*3.67)
				root=Transform3D(Basis.IDENTITY,pos)
				box(Vector3(0,.61,0),Vector3(.091,1.22,.091),"steel")
				var next:=trail(start+(u+1)*1.33333,s*3.67)
				var dy:=atan2(pos.x-next.x,pos.z-next.z)
				for y in [.11,.72,1.17]:
					box((next-pos)*.5+Vector3.UP*y,Vector3(.09,.1,pos.distance_to(next)+.13),"brass" if y>1. else "steel",Vector3(0,dy,0))
		root=Transform3D(Basis(Vector3.UP,yaw_rad-PI*.5*s),center+inward*(half-2.6))
		if deck==3 and j%2==0: _furnace()
		elif deck==2 and j%3!=0: _pipes()
		elif (j+s)%5==0: _racks()
		else: _machine(j,s)
	root=Transform3D(Basis.IDENTITY,center)
	box(Vector3(0,6.85,-1.7),Vector3(2*half,.51,.28),"steel")
	if j%2==0:
		var warm:bool=j%6==0 or deck==3
		pipe(Vector3(0,5.67,0),.099,2.4,"warm" if warm else "cold",1)
		box(Vector3(0,5.84,0),Vector3(2.84,.22,.48),"steel")
		for x in [-1.,1.]: pipe(Vector3(x,6.52,0),.04,1.52,"rust")
		var l:=light(Vector3(0,4.87,0),WARM if warm else COLD,5.2,8.35)
		if j%4==0: flickers.append([l,5.2,float(j)])
	if j%6==1 and deck!=4:
		box(Vector3(0,4.33,0),Vector3(3.88,.75,.22),"rubber")
		for x in [-1.6,1.6]: pipe(Vector3(x,5.8,0),.045,2.91,"steel")
		var msg:=label(Vector3(0,4.32,.15),["","KRANHALLE","PUMPWERK","WERKSCHUTZ"][deck]+"   >>",.34,SAFE)
		msg.shaded=false

func _machine(j:int,s:int):
	box(Vector3(0,.53,-1.65),Vector3(3.39,1.08,1.6),"steel")
	box(Vector3(0,1.09,-1.67),Vector3(3.34,.16,1.65),"stripe")
	for x in [-1.43,1.43]:
		pipe(Vector3(x,3.45,-1.66),.29,5.1,"steel")
	box(Vector3(0,5.21,-1.65),Vector3(3.4,.71,1.65),"rust")
	var m:=group(self,root*Vector3(0,2.9,-1.65),root.basis.get_euler().y)
	shape(m,"b","rust",Vector3.ZERO,Vector3(2.52,.62,1.39))
	shape(m,"b","stripe",Vector3(0,-.29,0),Vector3(2.51,.19,1.44))
	shape(m,"t","steel",Vector3.UP*1.83,Vector3(.83,3.3,.83))
	pistons.append([m,float(j*3+s)])
	if j%2==0:
		pipe(Vector3(0,1.38,-1.37),.057,2.6,"warm",1)
		light(Vector3(0,1.56,-.92),WARM,1.31,4.)

func _conveyor():
	# Rollers and slats follow the curve of the gallery in one-metre sections.
	for d in range(Course.BELT_START,Course.BELT_END):
		root=Transform3D(Basis.IDENTITY,trail(d+.5))
		box(Vector3(0,.026,0),Vector3(7.5,.065,1.001),"rubber")
		for side in [-1,1]:
			box(Vector3(3.47*side,.087,0),Vector3(.34,.14,1.01),"stripe")
			if d%3==0:
				pipe(Vector3(3.57*side,1.25,0),.09,.21,"warm",2)
				light(Vector3(3.32*side,.82,0),WARM,.66,2.4)
		var bar:=group(self,root.origin)
		for j in 9:
			shape(bar,"b","steel",Vector3(-3.2+j*.8,.064,0),Vector3(.063,.028,.97))
		belt_strips.append(bar)
	for edge in [Course.BELT_START,Course.BELT_END]:
		root=Transform3D(Basis.IDENTITY,trail(edge))
		box(Vector3(0,.061,0),Vector3(7.21,.13,.2),"stripe")
	root=Transform3D(Basis.IDENTITY,trail(Course.BELT_START+1))
	box(Vector3(0,3.38,0),Vector3(5.6,.89,.24),"rubber")
	for s in [-1,1]:pipe(Vector3(2.42*s,5.51,0),.07,3.94,"steel")
	label(Vector3(0,3.41,.148),"<<  QUERBAND  <<",.45,Color("ffb755")).shaded=false

func duct(d:float,finish:float):
	root=Transform3D(Basis.IDENTITY,trail(d))
	for s in [-1,1]:
		box(Vector3(2.76*s,3.,0),Vector3(2.8,6.,.41),"steel")
		box(Vector3(1.33*s,1.65,.21),Vector3(.13,1.61,.12),"stripe")
	box(Vector3(0,.5,0),Vector3(2.66,1.,.51),"steel")
	box(Vector3(0,.97,.16),Vector3(2.62,.16,.34),"stripe")
	box(Vector3(0,4.45,0),Vector3(3.1,4.39,.51),"steel")
	if deck==2 and d==Course.HAZARDS[2][0][0]:
		hatch=group(self,trail(d))
		shape(hatch,"b","steel",Vector3(0,1.61,0),Vector3(2.71,1.37,.13))
		for y in [1.19,2.04]:
			shape(hatch,"b","stripe",Vector3(0,y,-.09),Vector3(2.7,.15,.07))
		hatch.visible=false
	label(Vector3(0,2.91,.28),"LUFTSCHACHT",.35,SAFE)
	light(Vector3(0,2.,.84),SAFE,1.47,3.)
	for i in range(int(d),int(finish)):
		var p:=trail(i)
		var q:=trail(i+1)
		var l:=p.distance_to(q)
		root=Transform3D(Basis(Vector3.UP,atan2(p.x-q.x,1.)),(p+q)*.5)
		for side in [-1,1]:
			box(Vector3(side*1.42,1.61,0),Vector3(.16,1.48,l+.59),"steel")
			box(Vector3(side*1.23,1.7,0),Vector3(.061,1.29,.1),"rust")
		for y in [.91,2.32]:
			box(Vector3(0,y,0),Vector3(2.99,.16,l+.41),"steel")
			box(Vector3(0,y+.079 if y<1. else y-.09,.2),Vector3(2.52,.044,.18),"rubber")
		if i%6==0:
			pipe(Vector3(0,2.19,0),.041,1.08,"cold",1)
			light(Vector3(0,1.99,0),COLD,.48,3.3)

func _gate(d:float):
	root=Transform3D(Basis.IDENTITY,trail(d))
	box(Vector3(0,3.7,-.5),Vector3(21,8,.78),"dark")
	for s in [-1,1]:
		box(Vector3(s*5.,3.7,0),Vector3(6.,7.6,.6),"steel")
		box(Vector3(s*2.,2.,.31),Vector3(.19,4.,.23),"stripe")
	box(Vector3(0,5.7,0),Vector3(4.7,3.6,.52),"steel")
	label(Vector3(0,4.7,.3),preload("res://scripts/itinerary.gd").title(preload("res://scripts/itinerary.gd").next(deck)),.53,SAFE)
	pipe(Vector3(0,4.19,.51),.112,2.72,"safe",1)
	light(Vector3(0,3.47,1.42),SAFE,3.4,6.1)
	sliding=group(self,trail(d))
	shape(sliding,"b","rust",Vector3(0,2.,.26),Vector3(4.,4.,.32))
	for i in 12:
		shape(sliding,"b","steel",Vector3(0,.18+i*.314,.44),Vector3(4.,.076,.12))
	shape(sliding,"b","stripe",Vector3(0,.23,.47),Vector3(4.,.28,.071))

func _armory():
	root=Transform3D.IDENTITY
	box(Vector3(0,3.63,-39.),Vector3(21.,7.62,1.),"steel")
	box(Vector3(0,2.19,-38.4),Vector3(7.7,4.4,.3),"rubber")
	label(Vector3(0,5.37,-38.15),"KEIN  AUSGANG",.92,WARM)
	for s in [-1,1]:
		pipe(Vector3(3.75*s,2.33,-38.14),.17,4.6,"warm")
		light(Vector3(3.75*s,2.,-37.1),WARM,4.,6.)
	box(Vector3(0,1.,-9.),Vector3(2.54,.15,1.16),"steel")
	box(Vector3(0,.93,-8.4),Vector3(2.52,.18,.065),"stripe")
	for x in [-1.,1.]:
		for z in [-9.4,-8.6]: box(Vector3(x,.48,z),Vector3(.15,.96,.15),"rust")
	gun=Gun.make(self,self)
	gun.position=Vector3(0,1.22,-9.)
	gun.rotation=Vector3(0,PI/2,-.89)
	gun.scale=Vector3.ONE*1.49
	var lamp:=light(Vector3(0,2.52,-9.),Color("ffcc92"),2.6,4.3)
	lamp.shadow_enabled=true

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	for strip in belt_strips:
		strip.position.x=road(-strip.position.z)+.4-fposmod(t*Course.BELT_SPEED,.8)
	for piston in pistons:
		piston[0].position.y=1.61+pow(.5+.5*sin(piston[1]+t*2.7),.45)*2.12

func _shelter():
	root=Transform3D.IDENTITY
	box(Vector3(0,-.12,12),Vector3(16,.24,24),"floor")
	box(Vector3(0,5.51,12),Vector3(16,.24,24),"wall")
	box(Vector3(0,2.7,24),Vector3(16,5.5,.4),"wall")
	var signum:float=-1. if deck==1 else 1.
	for s in [-1,1]:
		box(Vector3(s*7.7,2.72,12),Vector3(.32,5.5,24),"wall")
		box(Vector3(s*4.96,2.72,0),Vector3(5.94,5.5,.46),"steel")
		for j in 6:
			var z:=j*3.86+2.25
			root=Transform3D(Basis(Vector3.UP,-s*PI/2),Vector3(s*5.49,0,z))
			box(Vector3(-1.85,2.67,-1.59),Vector3(.32,5.4,.48),"steel")
			if j==2: continue
			if j==3 and s!=signum: _hang()
			elif j%2==0: _racks()
			else: _pipes()
		root=Transform3D.IDENTITY
		for z in [6.,17.]:
			box(Vector3(s*3.,.53,z),Vector3(2.,1.06,2.),"rust")
			box(Vector3(s*3.,1.11,z),Vector3(2.07,.15,2.05),"stripe")
			for i in 3:
				pipe(Vector3(s*(2.44+i*.59),1.68,z),.51,.99,"steel")
		pipe(Vector3(s*4.,4.91,12),.47,24.,"rust",2)
	for z in [3.,11.,20.]:
		pipe(Vector3(0,5.,z),.105,2.4,"cold",1)
		light(Vector3(0,4.51,z),COLD,5.,8.)
	box(Vector3(0,4.64,0),Vector3(4.05,1.66,.47),"steel")
	label(Vector3(0,4.61,.3),"PRESSWERK" if deck==1 else "GIESSEREI",.42,SAFE)
	shutter=group(self)
	shape(shutter,"b","steel",Vector3(0,2.,0),Vector3(3.96,4.,.23))
	for i in 13: shape(shutter,"b","rust",Vector3(0,.15+i*.298,.11),Vector3(3.96,.11,.08))
	shape(shutter,"b","stripe",Vector3(0,.24,.14),Vector3(4.,.37,.09))
	label(Vector3(0,2.,.18),"<   STROM" if deck==1 else "KÜHLUNG   >",.46,Color("ebcc95"),shutter)
	root=Transform3D(Basis(Vector3.UP,-signum*PI/2),Vector3(6.96*signum,1.53,10.))
	targets.append(root.origin)
	box(Vector3.ZERO,Vector3(1.48,1.65,.42),"steel")
	box(Vector3(0,0,.24),Vector3(1.36,1.54,.1),"rubber")
	box(Vector3(0,-.61,.36),Vector3(1.22,.19,.09),"stripe")
	for x in [-.46,.46]:
		box(Vector3(x,0,.36),Vector3(.14,.74,.1),"rust")
	lever=group(self,root.origin,root.basis.get_euler().y)
	shape(lever,"t","red",Vector3(0,.27,.68),Vector3(.159,1.11,.159),Vector3(0,0,PI/2))
	for s in [-1,1]: shape(lever,"b","brass",Vector3(s*.43,.135,.48),Vector3(.105,.5,.122),Vector3(.91,0,0))
	label(Vector3(0,.55,.31),"HAUPTSTROM" if deck==1 else "KÜHLPUMPE",.166,Color("ffcca4"))
	relay=light(Vector3(0,1.19,.67),WARM,4.,5.6)
	pipe(Vector3(0,.96,0),.21,1.18,"warm",1)
	label(Vector3(0,1.69,.13),"NUR IM NOTFALL",.33,Color("f9d1a2"))
	root=Transform3D(Basis(Vector3.UP,signum*PI/2),Vector3(-6.96*signum,1.53,10.))
	targets.append(root.origin)
	box(Vector3.ZERO,Vector3(1.05,1.49,.42),"steel")
	box(Vector3(0,0,.24),Vector3(.88,1.26,.14),"rubber")
	flare_box=group(self,root.origin,root.basis.get_euler().y)
	shape(flare_box,"t","red",Vector3(0,0,.4),Vector3(.146,.7,.146))
	shape(flare_box,"t","warm",Vector3(0,.39,.4),Vector3(.157,.17,.157))
	for y in [-.24,.23]:box(Vector3(0,y,.49),Vector3(.78,.087,.12),"brass")
	label(Vector3(0,1.12,.21),"NOTFACKEL",.272,Color("ffd39c"))
	label(Vector3(0,.817,.21),"BEIDE  LINKS",.127,Color("ffd39c"))
	light(Vector3(0,.78,.85),Color("ffcc80"),2.9,5.3)
	root=Transform3D.IDENTITY
	label(Vector3(0,2.1,23.75),"TRANSPORT   /   02" if deck==1 else "WAFFENKAMMER   /   OST",.61,Color("cdc1ac")).rotation.y=PI

func set_power(time:float):
	if not side_room:return
	var amount:=smoothstep(.0,1.44,time)
	shutter.position.y=amount*4.1
	lever.rotation.x=smoothstep(.0,.32,time)*.84
	relay.light_color=SAFE if time>0 else WARM
