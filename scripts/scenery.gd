extends "res://scripts/district.gd"

const Trip=preload("res://scripts/itinerary.gd")
const WATER=preload("res://assets/current.gdshader")
const HUES:=["274854","453a2e","164751","416779","1a4652","432d30","293745"]
var kind:int
var length_m:int
var pace:float
var second:bool
var gates:Array=[]
var platforms:Array=[]
var vehicle:Node3D
var oars:Array=[]
var bottle:Node3D
var bottle_from:=Vector3.ZERO
var bottle_to:=Vector3.ZERO
var bottle_clock:=0.
var fans:Array=[]
var sliding:Node3D
var glow:OmniLight3D
var wet:=false
var speed_dial:Node3D
var brake:Node3D
var previous_frame:=-1.
var meter_speed:=0.

func road(d:float)->float:
	var f:=smoothstep(2.,21.,d)*(1.-smoothstep(length_m-22.,length_m-6.,d))
	if kind==Trip.BRIDGE:return f*(1.55*sin(d*.091)+.69*cos(d*.117))
	var u:=float(deck)*1.31
	return f*(7.5*sin(d*.041+u)+3.3*sin(d*.087-u)+1.4*cos(d*.138+u))

func trail(d:float,off:=0.)->Vector3:
	return Vector3(road(d)+off,0,-d)

func _ready():
	var leg:Array=Trip.LEGS[deck-5]
	kind=leg[0]
	length_m=leg[1]
	pace=leg[2]
	second=deck>=12
	wet=kind in [Trip.BOAT,Trip.DIVE]
	theme=deck%4
	rng.seed=177640+deck
	_environment()
	_materials()
	env.ambient_light_energy=.118
	env.fog_light_color=Color(HUES[kind])
	env.fog_density=.024 if kind!=Trip.COLD else .044
	env.fog_light_energy=.46
	env.volumetric_fog_density=.023
	env.background_color=Color(HUES[kind])*.32
	if kind==Trip.COLD:
		paint.wall.set_shader_parameter("paint",Color("a7c7ce"))
		paint.floor.set_shader_parameter("paint",Color("9fb3bb"))
		dust.process_material.gravity=Vector3(.34,-.51,0)
		dust.amount=2200
	if wet:
		var water:=ShaderMaterial.new()
		water.shader=WATER
		water.set_shader_parameter("field_tex",FIELD)
		paint["water"]=water
	_geometry()
	_design()
	_entrance()
	_flush()
	root=Transform3D.IDENTITY

func _geometry():
	_palette()
	for i in range(-1,ceili(length_m/6.)+1):
		var d:=float(i)*6.+3.
		var a:=trail(d-3.)
		var b:=trail(d+3.)
		var dist:=a.distance_to(b)
		var rot:=atan2(a.x-b.x,6.)
		var wide:float=9.7 if kind==Trip.BRIDGE else (8. if kind==Trip.YARD else 5.9)
		var center:=(a+b)*.5
		root=Transform3D(Basis.IDENTITY,trail(d))
		if wet:
			for u in 6:
				box(Vector3(0,-.18 if kind==Trip.BOAT else .66,u-2.5),Vector3(24,.07,1.008),"water")
			box(Vector3(0,-3.18,0),Vector3(24,.29,6.01),"floor")
		elif kind!=Trip.BRIDGE and deck!=18:
			box(Vector3(0,-.113,0),Vector3(24,.224,6.01),"floor")
		else:
			box(Vector3(0,-13.,0),Vector3(28,.82,6.01),"rubber")
		if deck in [5,6,7,8,9,14]:box(Vector3(0,10.8 if deck==5 else 8.35,0),Vector3(26,.68,6.01),"wall")
		root=Transform3D(Basis(Vector3.UP,rot),center)
		var basis:=root.basis
		if _special(i,dist):continue
		if kind!=Trip.YARD:
			box(Vector3(0,7.36,0),Vector3(wide*2.,.57,.48),"steel")
		if i%2==0:
			var hot:=i%6==0 and deck!=8
			if kind!=Trip.YARD:
				pipe(Vector3(0,5.8,0),.128,2.4,"warm" if hot else "cold",1)
				box(Vector3(0,6.,0),Vector3(2.98,.24,.53),"steel")
				for x in [-1.,1.]:pipe(Vector3(x,6.62,0),.053,1.28,"rust")
			if deck==5 and i%4==0:
				_truss(6.54,19.)
				_gantry(i,7.85)
				_mist(Vector3(0,-1.,0),16.,5.)
			if deck==8 and i%4==0:_mist(Vector3(0,.38,0),13.,2.75)
			var l:=light(Vector3(0,4.82,0),WARM if hot else COLD,5.4,10.8)
			if i%4==2:flickers.append([l,5.4,d])
		for side in [-1,1]:
			root=Transform3D(basis,center+Vector3.RIGHT*wide*side)
			box(Vector3(0,1.72,0),Vector3(.52,25. if kind==Trip.BRIDGE else 12.,dist+2.),"wall" if kind!=Trip.YARD else "rust")
			box(Vector3(0,2.58,2.82),Vector3(.97,12.5,.36),"steel")
			root=Transform3D(Basis(Vector3.UP,rot-side*PI*.5),center+Vector3.RIGHT*4.44*side)
			_wing(i,side)
		if i%7==1 and kind in [Trip.BOAT,Trip.DIVE]:
			root=Transform3D(Basis(Vector3.UP,rot),center)
			for k in 9:
				var p:float=(k-4)*PI/9
				box(Vector3(5.27*sin(p),1.1+5.*cos(p),0),Vector3(1.94,.76,1.48),"steel",Vector3(0,0,-p))
		if i%8==4 and kind!=Trip.BRIDGE:
			root=Transform3D(Basis(Vector3.UP,rot),center)
			for side in [-1,1]:
				box(Vector3(4.52*side,2.,0),Vector3(1.04,7.,.43),"stripe")
				light(Vector3(3.74*side,2.33,.26),WARM,1.5,4.)
			box(Vector3(0,4.81,0),Vector3(10.,1.79,.44),"steel")

func _wing(i:int,side:int):
	if kind==Trip.BRIDGE:
		for y in [-7.,-4.,-1.,2.,5.]:
			pipe(Vector3(0,y,-2.62),.56,7.36,"rust",1)
		box(Vector3(0,0,-2.64),Vector3(.82,23.,.84),"steel")
		for y in [-6.,0.,6.]:
			box(Vector3(0,y,-2.),Vector3(8.99,.23,.26),"steel",Vector3(0,0,side*.77))
		if i%3==0:_furnace()
	elif kind==Trip.STORE:
		for u in [-2.71,0.,2.71]:box(Vector3(u,3.54,0),Vector3(.14,7.08,.14),"rust")
		for j in 5:
			var y:=j*1.41
			box(Vector3(0,y,-.64),Vector3(5.65,.16,1.45),"steel")
			for k in 5:
				if rng.randf()<.17:continue
				var x:float=(k-2)*1.09
				var h:=rng.randf_range(.59,1.27)
				if k%2==0:
					casting("cushion","cloth",Vector3(x,y+.09+h*.5,-.51),Vector3(1.,h,.99))
				else:box(Vector3(x,y+.09+h*.5,-.51),Vector3(1.,h,.99),"rust")
				box(Vector3(x,y+.38,.001),Vector3(.37,.16,.03),"wall")
		if (i+side)%5==0:_hang()
	elif kind==Trip.YARD:
		for n in 14:
			var p:=Vector3(rng.randf_range(-2.87,2.87),rng.randf_range(.08,3.65),rng.randf_range(-2.7,-.85))
			box(p,Vector3(2.3,.57,1.4),"steel" if n%3==0 else "rust",Vector3(rng.randf(),rng.randf(),rng.randf()))
		if i%3==0:
			pipe(Vector3(0,4.74,0),.136,9.52,"rust")
			box(Vector3(0,8.,0),Vector3(1.68,.78,.28),"dim")
			for k in 5:box(Vector3(0,7.65+k*.154,.19),Vector3(1.81,.05,.06),"steel")
		if (i+side)%3==0:
			box(Vector3(0,.82,-1.39),Vector3(4.64,.72,1.88),"cobalt")
			box(Vector3(.31,1.47,-1.47),Vector3(2.48,.76,1.61),"oxide")
			box(Vector3(.31,1.48,-.64),Vector3(2.19,.49,.09),"rubber")
			for x in [-1.4,1.45]:
				casting("tyre","rubber",Vector3(x,.52,-.37),Vector3.ONE,Vector3(PI/2,0,0))
				pipe(Vector3(x,.52,-.13),.56,.071,"steel",2)
			for k in 3:pipe(Vector3(-2.28,.22+k*.34,.02),.81,.32,"rubber")
	elif kind==Trip.COLD:
		for x in [-2.,-.75,.75,2.]:
			pipe(Vector3(x,2.4,-.54),1.07,5.22,"wall")
			for y in [.6,3.65]:pipe(Vector3(x,y,-.54),1.17,.23,"steel")
		if i%3==0:_hang()
		for n in 9:
			var p:=Vector3(rng.randf_range(-2.,2.),4.88,.18)
			casting("ice","wall",p,Vector3(.132,rng.randf_range(.92,3.56),.132))
	else:
		for k in 3:
			pipe(Vector3(0,2.65+k*.76,-.77),.6,7.46,"steel" if k==1 else "rust",1)
		if (i+side)%3==0:
			var p:=root*Vector3(0,1.45,-.58)
			var fan:=group(self,p,root.basis.get_euler().y)
			fans.append(fan)
			pipe(Vector3(0,1.45,-.93),2.82,.38,"rubber",2)
			sculpt(fan,"rotor",Vector3.ZERO,"steel",Vector3.ONE*2.83)
			pipe(Vector3(0,1.45,-.4),.46,.22,"red",2)
			batch("loop","steel",Vector3(0,1.45,-.194),Vector3.ONE*3.06,Vector3(PI/2,0,0))
			for j in 9:
				var a:float=TAU*float(j)/9.
				pipe(Vector3(sin(a)*1.391,1.45+cos(a)*1.391,-.031),.09,.091,"brass",2)
			for n in 11:
				var x:float=(n-5)*.242
				pipe(Vector3(x,1.45,-.18),.037,sqrt(7.7-4.*x*x),"steel")
			light(Vector3(0,1.61,.12),Color("70cede"),1.38,4.)
		elif i%3==0:_pipes()
		else:
			for j in 4:pipe(Vector3(0,j*.63,-.82),.22,7.15,"rust",1)

func _instrumentation(boat:bool):
	for s in [-1,1]:
		var root_x:float=s*1.013
		for j in 9:
			shape(vehicle,"t","brass",Vector3(root_x,.647,-1.77+j*.413),Vector3(.059,.047,.059),Vector3(0,0,PI/2))
		shape(vehicle,"t","steel",Vector3(root_x,.784,-.42),Vector3(.081,2.65,.081),Vector3(PI/2,0,0))
		for z in [-1.72,-.93,.74]:
			shape(vehicle,"b","steel",Vector3(root_x,.496,z),Vector3(.109,.614,.098))
		for y in [.24,.62]:
			shape(vehicle,"t","brass",Vector3(.922*s,y,-1.89),Vector3(.057,.048,.057),Vector3(PI/2,0,0))
		if boat:
			# Mooring cleats, rope and fenders.
			shape(vehicle,"t","steel",Vector3(root_x,.87,-1.43),Vector3(.091,.142,.091))
			shape(vehicle,"t","steel",Vector3(root_x,.921,-1.43),Vector3(.066,.353,.066),Vector3(PI/2,0,0))
			for j in 4:
				shape(vehicle,"loop","enamel",Vector3(root_x,.815+.024*j,-1.43),Vector3(.146,.15,.213))
			for z in [-1.24,.44,1.31]:
				shape(vehicle,"loop","rubber",Vector3(1.335*s,.126,z),Vector3.ONE*.727,Vector3(0,0,PI/2))
		else:
			shape(vehicle,"b","oxide",Vector3(s*.492,.59,-1.869),Vector3(.79,.21,.076))
			for a in 6:
				shape(vehicle,"b","rubber",Vector3(s*(.19+a*.12),.59,-1.824),Vector3(.027,.147,.033))
	for k in 6:
		shape(vehicle,"b","steel",Vector3(0,.204,-1.664+k*.342),Vector3(2.07,.04,.06))
	if boat:
		for j in 5:
			shape(vehicle,"loop","enamel",Vector3(-.564,.25+j*.065,-1.371),Vector3(.675,.51,.685))
		return
	var gauge:=group(vehicle,Vector3(-.196,.943,-1.799))
	gauge.rotation.x=-.26
	for part in [["steel",.382,.17,.0],["brass",.346,.04,.091],["dim",.311,.018,.116]]:
		shape(gauge,"t",part[0],Vector3(0,0,part[3]),Vector3(part[1],part[2],part[1]),Vector3(PI/2,0,0))
	for j in 13:
		var theta:float=(float(j)-6.)*.373
		shape(gauge,"b","dark" if j<10 else "oxide",Vector3(.127*sin(theta),.127*cos(theta),.128),Vector3(.009,.032 if j%2==0 else .019,.006),Vector3(0,0,-theta))
	speed_dial=group(gauge,Vector3(0,0,.135))
	shape(speed_dial,"b","oxide",Vector3(0,.044,0),Vector3(.011,.147,.009))
	shape(speed_dial,"t","rubber",Vector3(0,0,.011),Vector3(.041,.032,.041),Vector3(PI/2,0,0))
	shape(vehicle,"b","steel",Vector3(.704,.79,-1.883),Vector3(.39,.221,.374))
	brake=group(vehicle,Vector3(.704,.85,-1.88))
	shape(brake,"t","brass",Vector3(0,.159,0),Vector3(.046,.362,.046))
	shape(brake,"t","oxide",Vector3(0,.328,0),Vector3(.108,.264,.108),Vector3(0,0,PI/2))
	for side in [-1.,1.]:shape(brake,"t","rubber",Vector3(side*.132,.328,0),Vector3(.125,.038,.125),Vector3(0,0,PI/2))

func _design():
	if kind==Trip.BRIDGE:
		_bridges()
		return
	if kind==Trip.YARD:
		bottle=group(self)
		sculpt(bottle,"glass",Vector3(0,.027,0),"safe",Vector3(.082,.334,.082))
		shape(bottle,"t","steel",Vector3(0,.177,0),Vector3(.037,.089,.037))
		shape(bottle,"t","cloth",Vector3.ZERO,Vector3(.088,.13,.088))
		bottle.visible=false
	if kind in [Trip.BOAT,Trip.TRAIN]:
		vehicle=group(self)
		var boat:=kind==Trip.BOAT
		shape(vehicle,"b","steel",Vector3(0,.01,0),Vector3(2.42,.34,4.14))
		for s in [-1,1]:
			shape(vehicle,"b","rust",Vector3(1.13*s,.34,0),Vector3(.19,.85,4.1))
			shape(vehicle,"b","stripe",Vector3(1.13*s,.77,0),Vector3(.19,.074,4.1))
			for z in [-1.6,-.65,.21,1.22]:
				shape(vehicle,"t","steel",Vector3(1.027*s,.56,z),Vector3(.09,.42,.09))
		shape(vehicle,"b","rust",Vector3(0,.38,-2.),Vector3(2.38,.66,.2))
		shape(vehicle,"b","steel",Vector3(0,.76,-2.),Vector3(2.39,.14,.23))
		shape(vehicle,"b","warm",Vector3(0,.83,-1.98),Vector3(.16,.049,.18))
		glow=light(Vector3(0,1.24,-1.38),WARM,.6,3.,vehicle)
		_instrumentation(boat)
		if boat:
			for s in [-1,1]:
				var paddle:=group(vehicle,Vector3(s*.61,1.,-.74))
				oars.append(paddle)
				shape(paddle,"t","brass",Vector3(0,-.55,0),Vector3(.063,1.97,.063))
				shape(paddle,"t","rubber",Vector3(0,.21,0),Vector3(.078,.38,.078))
				for k in 8:
					shape(paddle,"t","steel",Vector3(0,.047+k*.047,0),Vector3(.082,.009,.082))
				for y in [-1.16,-.95,.389]:
					shape(paddle,"t","oxide",Vector3(0,y,0),Vector3(.077,.037,.077))
				shape(paddle,"b","steel",Vector3(0,-1.37,0),Vector3(.087,.64,.34))
				shape(paddle,"b","stripe",Vector3(0,-1.58,0),Vector3(.095,.12,.348))
				shape(vehicle,"t","rubber",Vector3(1.21*s,.14,0),Vector3(.34,4.21,.34),Vector3(PI/2,0,0))
		else:
			shape(vehicle,"b","rubber",Vector3(-.72,.87,-1.84),Vector3(.71,.34,.32))
			for i in 6:shape(vehicle,"b","safe" if i<4 else "warm",Vector3(-.92+i*.08,.92,-1.67),Vector3(.06,.099,.037))
	var d:=18.
	var step:=0
	while d<length_m-13.:
		var s:=1 if rng.randi()%2==0 else -1
		var pattern:Array
		match kind:
			Trip.STORE:pattern=["glass","block","glass","low","glass","listen" if second else "block"]
			Trip.BOAT:pattern=["block","low","block","block","low" if second else "block"]
			Trip.COLD:pattern=["block","low","beam","block","beam","low"]
			Trip.DIVE:pattern=["sub","block","air","sub","air"]
			Trip.TRAIN:pattern=["rail","low","brake","rail","low","brake" if second else "rail"]
			_:pattern=["bait","block","beam","low","bait","block"]
		var what:String=pattern[step%pattern.size()]
		_gate(d,what,s)
		step+=1
		d+=pace*rng.randf_range(4.5,6.6) if kind!=Trip.DIVE else rng.randf_range(10.3,12.6)

func _gate(d:float,what:String,s:int):
	var id:=gates.size()
	gates.append([d,what,s])
	root=Transform3D(Basis.IDENTITY,trail(d))
	match what:
		"block","glass":
			var glass:=what=="glass"
			box(Vector3(-1.92*s,.025 if glass else 1.52,0),Vector3(4.25,.04 if glass else 4.12,1.23),"steel" if glass else "rust")
			if glass:
				for n in 38:
					box(Vector3(-rng.randf_range(-.12,3.8)*s,.079,rng.randf_range(-.56,.56)),Vector3(.18,.032,.15),"dim" if n%4==0 else "wall",Vector3(randf_range(.1,.4),n,.12))
				box(Vector3(1.96*s,.035,0),Vector3(3.35,.037,2.1),"rubber")
			else:
				for y in [.29,2.79]:box(Vector3(-1.92*s,y,.66),Vector3(4.24,.23,.09),"stripe")
				for k in 6:pipe(Vector3((-.12-.67*k)*s,1.39,.7),.12,3.34,"steel")
			pipe(Vector3(s*3.48,1.86,.39),.104,1.3,"safe")
			light(Vector3(s*2.7,1.96,1.1),SAFE,1.25,4.5)
		"low","sub","beam":
			var y:=.39 if what=="beam" else (1.96 if what=="sub" else 2.12)
			var h:=.73 if what=="beam" else (3.4 if what=="sub" else 1.76)
			box(Vector3(0,y,0),Vector3(9.49,h,.66),"steel")
			box(Vector3(0,y-h*.5+.132,.37),Vector3(9.5,.23,.084),"stripe")
			if what!="beam":
				for i in 12:
					var x:float=(i-5.5)*.783
					box(Vector3(x,y+.13,.351),Vector3(.087,h-.31,.098),"rust")
					for offset in [-1.,1.]:
						pipe(Vector3(x,y+.128+offset*(h*.5-.224),.418),.114,.067,"steel",2)
			for x in [-3.65,3.65]:
				pipe(Vector3(x,1.93,.44),.17,4.85,"rust")
				light(Vector3(x,1.28,.8),WARM,1.59,4.7)
			if what=="sub":
				label(Vector3(0,1.75,.41),"DRUCKTOR",.39,Color("d9b685"))
				for x in [-2.64,2.64]:
					light(Vector3(x,.23,.97),WARM,1.96,4.)
					box(Vector3(x,.38,.39),Vector3(1.09,.092,.057),"warm")
		"bait","rail","brake","listen","air":
			var word:String={"bait":"ALTÖL","rail":"WEICHE","brake":"LANGSAM","listen":"RUHE","air":"LUFT"}[what]
			box(Vector3(0,3.97,-.13),Vector3(6.88,.18,.26),"steel")
			box(Vector3(0,3.11,-.13),Vector3(6.39,.11,.21),"rust")
			box(Vector3(0,3.53,0),Vector3(5.1,.94,.18),"rubber")
			label(Vector3(0,3.53,.14),word,.47,SAFE if what=="air" else WARM)
			for side in [-1,1]:
				pipe(Vector3(3.21*side,1.56,-.1),.18,5.08,"steel")
				box(Vector3(2.84*side,2.77,.018),Vector3(.41,1.54,.22),"rubber")
				box(Vector3(2.97*side,2.06,-.07),Vector3(.63,.13,.28),"rust")
				var c:Color=SAFE if (side==s or what=="air") and what!="brake" else WARM
				pipe(Vector3(2.84*side,2.75,.21),.22,1.37,"safe" if c==SAFE else "warm")
				light(Vector3(2.75*side,2.56,.68),c,3.2,5.5)
				if what=="rail":
					for x in [-.84,.84]:box(Vector3(x+1.23*side,.16,-3.),Vector3(.134,.22,6.5),"steel",Vector3(0,-side*.39,0))
				if what=="air":
					pipe(Vector3(side*2.83,-.25,0),.14,1.72,"safe")
					light(Vector3(side*2.35,-.3,.73),SAFE,3.,5.)
					for n in 14:batch("s","dim",Vector3(randf_range(-1.,1.)+side*1.52,randf_range(-.4,.8),randf_range(-2.,2.)),Vector3.ONE*randf_range(.02,.085))
			if what=="bait":
				for n in 3:
					var v:=Vector3(s*(2.99+n*.27),.72,-.83+n*.79)
					pipe(v,.77,1.44,"red")
					for offset in [-.45,.45]:pipe(v+Vector3.UP*offset,.8,.092,"stripe")
				label(Vector3(3.2*s,1.76,.81),"◎",.61,SAFE)
	if id%6==4:
		for side in [-1,1]:box(Vector3(side*3.7,2.21,-4.),Vector3(.26,5.,.65),"red")

func _bridges():
	var d:float=-5.
	while d<length_m:
		var n:=platforms.size()
		var z:=minf(length_m+3.,d+rng.randf_range(12.,23.))
		if z>=length_m-10.:z=length_m+3.
		var gap:=rng.randf_range(1.16,1.94)
		var swing:=second and n%3==1
		var width:=2.38 if swing else (2.61 if n%3==0 else 3.2)
		var center:=(d+z)*.5
		var pos:=trail(center)
		var slab:=group(self,pos)
		platforms.append([d,z,width,slab,swing])
		var span:=z-d
		shape(slab,"b","steel",Vector3(0,-.34,0),Vector3(width*2.,.68,span))
		shape(slab,"b","rubber",Vector3(0,-.018,0),Vector3(width*1.67,.045,span-.21))
		for s in [-1,1]:
			shape(slab,"b","stripe",Vector3(0,.014,s*(span*.5-.19)),Vector3(2.*width,.04,.32))
			shape(slab,"b","safe",Vector3(0,-.18,s*span*.5),Vector3(2.26,.092,.03))
			for e in [-1,1]:
				var x:float=s*(width-.13)
				var offset:float=e*(span*.5-.69)
				shape(slab,"t","rust",Vector3(x,3.81,offset),Vector3(.085,8.,.085))
				shape(slab,"t","steel",Vector3(x,.23,offset),Vector3(.22,.56,.22))
				shape(slab,"b","oxide",Vector3(x,.082,offset),Vector3(.364,.15,.476))
				shape(slab,"b","steel",Vector3(0,7.79,offset),Vector3(2.*width,.31,.52))
				shape(slab,"t","brass",Vector3(x,7.68,offset),Vector3(.53,.44,.53),Vector3(PI/2,0,0))
				shape(slab,"t","dim",Vector3(s*(width-.13),.71,e*(span*.5-.69)),Vector3(.11,.18,.11))
		for s in [-1,1]:
			for i in 8:
				shape(slab,"b","steel",Vector3(s*(width-.32),.036,-span*.42+i*span*.12),Vector3(.18,.059,span*.106))
		for i in 6:
			shape(slab,"b","brass",Vector3(-1.38+i*.55,.018,-span*.5+.97),Vector3(.18,.027,.69),Vector3(0,.42,0))
		if n%3==0:
			root=Transform3D(Basis.IDENTITY,trail(z+gap*.5))
			box(Vector3(0,-3.92,0),Vector3(12.,.44,4.),"rust")
			box(Vector3(0,-3.66,0),Vector3(6.,.12,3.99),"stripe")
			light(Vector3(0,-2.,0),WARM,1.25,3.)
		d=z+gap

func _entrance():
	root=Transform3D(Basis.IDENTITY,trail(-4.))
	box(Vector3(0,3.,0),Vector3(25.,15.,.41),"steel")
	root=Transform3D(Basis.IDENTITY,trail(length_m))
	for s in [-1,1]:
		box(Vector3(6.*s,2.8,0),Vector3(8.,12.,.43),"steel")
		pipe(Vector3(s*2.,2.,.36),.17,4.5,"safe")
	box(Vector3(0,5.8,0),Vector3(4.,4.,.48),"steel")
	label(Vector3(0,4.67,.32),Trip.title(Trip.next(deck)),.49,SAFE)
	light(Vector3(0,3.5,1.2),SAFE,4.,7.)
	sliding=group(self,trail(length_m))
	for k in 10:shape(sliding,"b","steel",Vector3(0,k*.46-.38,0),Vector3(3.96,.452,.37))
	shape(sliding,"b","stripe",Vector3(0,.31,.2),Vector3(4.,.32,.081))

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	for fan in fans:fan.rotation.z=t*1.45+fan.position.z
	if vehicle:
		if speed_dial and previous_frame>=0. and t>previous_frame:
			var dt:=t-previous_frame
			var speed_ratio:=clampf((vehicle.position.z-player.z)/(dt*pace),0.,1.)
			meter_speed=lerpf(meter_speed,speed_ratio,1.-exp(-dt*7.))
			speed_dial.rotation.z=2.24-4.48*meter_speed
			brake.rotation.x=.54-1.11*meter_speed
		previous_frame=t
		vehicle.position=Vector3(player.x,0,player.z)+Vector3.UP*(.16 if kind==Trip.TRAIN else sin(t*2.83)*.046)
		vehicle.rotation.y=atan2(road(-player.z-1.)-road(-player.z+1.),2.)
		if kind==Trip.BOAT:vehicle.rotation.z=.036*sin(t*1.21)
