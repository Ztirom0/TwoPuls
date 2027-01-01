extends "res://scripts/station.gd"

# Floor plan in nine metre bays. The order follows the service walkway.
# Two damaged fire doors leave the faster paths usable if both players
# manage to get underneath them or over the cable reel.
const BAY:=9.
const PATH:=[
	Vector2i(0,0),Vector2i(0,-3),Vector2i(4,-3),Vector2i(4,-1),Vector2i(7,-1),
	Vector2i(7,-6),Vector2i(5,-6),Vector2i(5,-9),Vector2i(1,-9),Vector2i(1,-6),
	Vector2i(-3,-6),Vector2i(-3,-10),Vector2i(-6,-10),Vector2i(-6,-14),Vector2i(-2,-14),
	Vector2i(-2,-17),Vector2i(2,-17),Vector2i(2,-13),Vector2i(6,-13),Vector2i(6,-16),
	Vector2i(9,-16),Vector2i(9,-19)
]
const BYPASS_A:=[Vector2i(4,-3),Vector2i(7,-3)]
const BYPASS_B:=[Vector2i(2,-17),Vector2i(6,-17),Vector2i(6,-16)]
const SIDES:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const JUMP:=1
const SLIDE:=2
const BLOCK:={5:JUMP,15:SLIDE,24:JUMP,42:JUMP,53:SLIDE,68:SLIDE,74:SLIDE,76:JUMP}
const COLORS:=[Color("90c7db"),Color("e2682a"),Color("93eace"),Color("dbac69"),Color("b1cee3")]
const MARKS:={0:"KRANHALLE",8:"TIEGEL",16:"VORWÄRMER",20:"KONDENSAT",26:"ANLIEFERUNG",34:"TOR  3",40:"WÄSCHEREI",46:"TROCKNUNG",57:"PACKEREI",62:"VERLADUNG",71:"NEGATIVLAGER"}
const MID:=34
const EXIT:=72
const ALERT_RANGE:=16.5
enum Stage { WAIT, HUNT, SEALED, BREAKOUT, DONE }
var phase:=Stage.WAIT
var timer:=0.
var _nodes:Array[Vector2i]=[]
var _index:Dictionary={}
var _out:Dictionary={}
var _edges:Dictionary={}
var _walls:Dictionary={}
var _doors:=[]
var _blades:=[]
var _spools:=[]
var _arc:=[]
var _track:Array[Vector3]=[]
var _distance:=0.
var _spawn:=Vector3.ZERO
var _pressure:=0.
var _rattle:=0.
var _swung:=false

func _ready():
	rng.seed=766222
	theme=3
	_environment()
	_materials()
	env.ambient_light_color=Color("7196ab")
	env.ambient_light_energy=.126
	env.fog_light_color=Color("243543")
	env.fog_density=.021
	env.volumetric_fog_density=.028
	env.volumetric_fog_length=44.
	_paints()
	for path in [PATH,BYPASS_A,BYPASS_B]:_carve(path)
	for i in _nodes.size():_build_bay(i)
	root=Transform3D.IDENTITY
	_flush()

func _paints():
	for s in [["ochre","c08e34"],["aqua","40716c"],["tar","202831"],["bone","ada594"],["wine","893327"]]:
		var enamel:=ShaderMaterial.new()
		enamel.shader=preload("res://assets/ironworks.gdshader")
		enamel.set_shader_parameter("tint",Color(s[1]))
		enamel.set_shader_parameter("flecks",FIELD)
		paint[s[0]]=enamel
	var wet:=ShaderMaterial.new()
	wet.shader=preload("res://assets/manhunt.gdshader")
	wet.set_shader_parameter("field_tex",FIELD)
	paint["wet"]=wet
	var mesh:=TorusMesh.new()
	mesh.ring_segments=12
	mesh.rings=32
	mesh.outer_radius=.5
	mesh.inner_radius=.41
	units["coil"]=mesh

func _carve(path:Array):
	var a:Vector2i=path[0]
	_add_bay(a)
	for b:Vector2i in path:
		var step:=(b-a).sign()
		while a!=b:
			var c:=a+step
			_add_bay(c)
			_out[a].append(step)
			_edges[a].append(step)
			_edges[c].append(-step)
			a=c

func _add_bay(a:Vector2i):
	if _index.has(a):return
	_index[a]=_nodes.size()
	_nodes.append(a)
	_out[a]=[]
	_edges[a]=[]
	_walls[a]=[]

func _point(cell:Vector2i)->Vector3:
	return Vector3(cell.x*BAY,0.,cell.y*BAY)

func _cell(p:Vector3)->Vector2i:
	return Vector2i(roundi(p.x/BAY),roundi(p.z/BAY))

func _orient(v:Vector2i)->Basis:
	return Basis(Vector3.UP,atan2(-float(v.x),-float(v.y)))

func _zone(i:int)->int:
	if i<8:return 0
	if i<18 or i in [73,74]:return 1
	if i<34:return 2
	if i<45:return 0
	if i<55:return 4
	return 3

func _build_bay(i:int):
	var spot:=_nodes[i]
	var base:=_point(spot)
	var zone:=_zone(i)
	var high:float=[10.7,8.8,5.3,9.3,5.8][zone]
	var dir:Vector2i=_out[spot][0] if _out[spot].size()>0 else Vector2i.UP
	var crossroad:bool=_edges[spot].size()>2
	var corner:bool=_edges[spot].size()==2 and not _edges[spot].has(-dir)
	var local:=Transform3D(_orient(dir),base)
	root=local
	box(Vector3(0,-.17,0),Vector3(BAY,.34,BAY),"wet")
	box(Vector3(0,high+.13,0),Vector3(BAY,.28,BAY),"tar")
	# Cold skylights above the crane tracks and steel supports at each bend.
	for signum in [-1,1]:
		var side:float=signum
		box(Vector3(side*3.4,high-.33,0),Vector3(.34,.59,BAY),"steel")
		box(Vector3(side*3.4,high-.62,0),Vector3(.62,.096,BAY),"rust")
		if high>8.:
			box(Vector3(1.7*side,high-.06,0),Vector3(1.2,.12,7.99),"rubber")
			for j in 6:
				box(Vector3(1.7*side,high-.14,-3.18+j*1.25),Vector3(1.1,.036,1.15),"cold" if (j+i)%7==0 else "steel")
		if not corner and not crossroad:
			var x:=2.91*side
			box(Vector3(x,.002,0),Vector3(.22,.006,8.99),"rubber")
			for j in 29:box(Vector3(x,.009,-4.36+j*.31),Vector3(.22,.02,.048),"steel")
	for z in [-3.9,3.9]:
		box(Vector3(0,high-.42,z),Vector3(8.99,.23,.16),"rust")
		if high>=8.:
			for j in 8:
				box(Vector3(-3.92+j*1.12,high-.87,z),Vector3(1.47,.113,.11),"steel",Vector3(0,0,.68 if j%2 else -.68))
			box(Vector3(0,high-1.26,z),Vector3(8.99,.16,.13),"steel")
	for heading:Vector2i in SIDES:
		if _edges[spot].has(heading):
			var dest:int=_index[spot+heading]
			var other:float=[10.7,8.8,5.3,9.3,5.8][_zone(dest)]
			if high>other:
				root=Transform3D(_orient(heading),base+_point(heading)*.5)
				box(Vector3(0,(high+other)*.5,0),Vector3(9.,high-other,.25),"steel")
			continue
		root=Transform3D(_orient(heading),base+_point(heading)*.5)
		_wall(i,heading,zone,high)
	root=local
	if (i==0 or i==MID):_shutter()
	if BLOCK.has(i):_barrier(i,BLOCK[i])
	if high>=8. and i in [1,6,10,12,16,35,41,43,56,60,64,70,77]:
		_hoist(high,i)
	if i in [4,14,20,27,38,47,51,60,66,74]:
		_electric_arc(i)
	if zone==4 or i in [25,31]:
		_sacks(i,high)
	if i in [11,21,28,47,57,65]:
		# A pallet blocks part of an otherwise wide crossing.
		var side:=1. if i%2 else -1.
		_pallet(side)
		var center:Vector3=local*Vector3(2.48*side,0,0)
		_solid(center,Vector2(1.45,1.41))
	var power:=4.3 if i%4 else 3.45
	var hue:Color=COLORS[zone]
	if i%6==3:hue=Color("e3cb99")
	var ceiling:=minf(high-1.16,5.24)
	var x:float=1.84 if i%3==0 else -.78
	for signum in [-1,1]:
		pipe(Vector3(x+signum*.74,(high+ceiling)*.5,0),.036,high-ceiling,"steel")
	box(Vector3(x,ceiling,0),Vector3(1.95,.19,.41),"tar")
	for z in [-.09,.09]:
		pipe(Vector3(x,ceiling-.12,z),.073,1.74,"dim" if hue.r>hue.g else "cold",1)
	var lum:=light(Vector3(x,ceiling-.48,0),hue,power,9.7)
	if i%5==1:flickers.append([lum,power,rng.randf()*3.])
	if MARKS.has(i) and i!=EXIT:
		box(Vector3(0,3.69,-3.85),Vector3(4.6,.87,.15),"tar")
		for sx in [-1.83,1.83]:pipe(Vector3(sx,(4.+high)*.5,-3.85),.049,high-4.,"rust")
		label(Vector3(0,3.64,-3.754),MARKS[i],.44,Color("d9d4bc"))
	if i==EXIT:
		box(Vector3(0,1.95,-4.29),Vector3(5.1,3.9,.63),"dark")
		for signum in [-1,1]:
			box(Vector3(signum*2.56,2.,-3.98),Vector3(.29,4.2,.36),"stripe")
			pipe(Vector3(signum*2.08,1.94,-3.94),.082,3.88,"safe")
		light(Vector3(0,2.1,-3.4),SAFE,4.,7.)
		return
	# Practical green exit lamps mark outgoing openings. Incoming doorways
	# are dark when viewed in reverse, also where the branches rejoin.
	for direction:Vector2i in _out[spot]:
		root=Transform3D(_orient(direction),base)
		_waylight(corner or crossroad or i==0 or BLOCK.has(i),spot)

func _waylight(turn:bool,spot:Vector2i):
	for signum in [-1,1]:
		var x:float=signum*3.62
		box(Vector3(x,.017,-4.38),Vector3(.47,.032,.24),"steel")
		box(Vector3(x,.036,-4.38),Vector3(.29,.012,.12),"dim")
		if turn:
			_solid(root*Vector3(x,0,-4.38),Vector2(.44,.44))
			box(Vector3(x,.54,-4.38),Vector3(.19,1.14,.21),"steel")
			box(Vector3(x,2.17,-4.38),Vector3(.24,2.82,.22),"steel")
			pipe(Vector3(x,2.55,-4.23),.094,1.38,"safe")
			light(Vector3(x*.92,2.1,-3.87),SAFE,1.86,5.58)
	if turn:
		box(Vector3(0,3.4,-4.38),Vector3(7.49,.21,.23),"steel")
		if _index[spot] in [17,29,44,63,69]:
			box(Vector3(0,3.44,-4.24),Vector3(1.85,.56,.064),"aqua")
			label(Vector3(0,3.43,-4.181),"AUSGANG",.29,Color("def6d2"))
		light(Vector3(0,2.45,-4.1),SAFE,1.5,6.6)

func _wall(i:int,normal:Vector2i,zone:int,height:float):
	var room:=_nodes[i]
	var guard:=_point(room)+_point(normal)*.5
	var half:=Vector2(.94,BAY*.5+.4) if normal.x!=0 else Vector2(BAY*.5+.4,.94)
	_solid(guard,half)
	var industrial:=zone in [0,1,3]
	var open:bool=industrial and not _index.has(room+normal) and i not in [EXIT,0]
	var deep:=2.25 if open else .14
	box(Vector3(0,height*.5,-deep),Vector3(BAY,height,.3),"wall")
	for signum in [-1,1]:
		var x:float=signum*4.32
		box(Vector3(x,height*.5,-deep*.5),Vector3(.34,height,deep+.59),"steel")
		box(Vector3(x,1.22,.31),Vector3(.35,2.38,.05),"ochre")
		box(Vector3(x,1.28,.346),Vector3(.36,.36,.04),"stripe")
	if open:
		box(Vector3(0,-.16,-1.2),Vector3(9.,.29,2.54),"steel")
		box(Vector3(0,height,-1.23),Vector3(9.,.18,2.52),"tar")
		for x in [-3.6,-1.8,0.,1.8,3.6]:pipe(Vector3(x,.59,.22),.084,1.16,"ochre")
		for y in [.52,1.109]:pipe(Vector3(0,y,.22),.071,8.94,"ochre",1)
		for y in [4.1,5.78]:
			box(Vector3(0,y,-.7),Vector3(BAY,.21,1.64),"steel")
			pipe(Vector3(0,y+.89,.07),.077,8.94,"rust",1)
			for j in 6:pipe(Vector3(1.59*j-3.99,y+.44,.07),.083,1.04,"rust")
		for j in 9:
			box(Vector3((j-4)*.946,height-1.42,-deep+.18),Vector3(.87,2.17,.09),"dim" if ((i*11+j)%7==1) else "dark")
		if zone==1:
			for x in [-2.7,.0,2.7]:
				pipe(Vector3(x,2.,-1.29),1.69,4.,"rust")
				for y in [.33,1.52,2.93,3.65]:pipe(Vector3(x,y,-1.29),1.78,.149,"steel")
				pipe(Vector3(x,2.21,-1.29),1.72,.87,"warm")
				for j in 6:box(Vector3(x+(j-2.5)*.24,2.19,-.49),Vector3(.082,1.41,.12),"rust")
			flickers.append([light(Vector3(0,2.29,-.13),Color("ff4a14"),10.,7.1),8.5,rng.randf()*7.])
		elif zone==3:
			for j in 4:
				box(Vector3((j-1.5)*2.,1.8,-1.11),Vector3(1.88,3.61,1.5),"aqua" if (i+j)%3 else "wine")
				for k in 6:box(Vector3((j-1.5)*2.+k*.29-.716,1.74,-.36),Vector3(.093,3.38,.11),"steel")
				for y in [.29,1.89,3.43]:box(Vector3((j-1.5)*2.,y,-.32),Vector3(1.92,.1,.11),"tar")
		else:
			if i%2==0:
				for x in [-2.1,2.1]:_fan(Vector3(x,2.,-.79))
				light(Vector3(0,3.8,-.52),Color("73a9c5"),3.,8.)
			else:
				for x in [-2.77,.0,2.77]:
					pipe(Vector3(x,1.86,-1.1),1.35,3.85,"aqua")
					for y in [.24,1.51,2.78,3.58]:pipe(Vector3(x,y,-1.1),1.49,.18,"rust")
					for j in 3:pipe(Vector3(x+(j-1)*.32,2.13,-.36),.12,3.7,"steel")
	elif zone==2:
		for j in 5:
			var y:=.52+j*.58
			pipe(Vector3(0,y,.28),.38,8.93,"aqua" if (j+i)%2 else "steel",1)
			for x in [-3.65,-1.27,1.27,3.65]:pipe(Vector3(x,y,.28),.48,.12,"rust",1)
		for x in [-2.46,2.53]:
			batch("coil","wine",Vector3(x,1.67,.62),Vector3(.73,.73,.73),Vector3(PI*.5,0,0))
			pipe(Vector3(x,1.67,.5),.17,.33,"brass",2)
			for j in 3:box(Vector3(x,1.67,.61),Vector3(.04,.66,.05),"wine",Vector3(0,0,j*PI/3.))
		pipe(Vector3(0,3.79,.16),.23,9.1,"rust",1)
	elif zone==4:
		for j in 6:
			var x:=float(j)*1.41-3.53
			box(Vector3(x,2.33,.052),Vector3(1.32,2.53,.168),"steel")
			for a in 2:
				for b in 3:box(Vector3(x+(a-.5)*.622,2.33+(b-1)*.785,.143),Vector3(.583,.737,.05),"dim" if rng.randf()<.058 else "rubber")
			box(Vector3(x,1.04,.16),Vector3(1.4,.08,.42),"bone")
		for j in 2:pipe(Vector3(0,.35+j*.21,.19),.14,BAY,"steel",1)
	else:
		for y in [.36,3.47,3.82]:
			pipe(Vector3(0,y,.17),.16,BAY,"rust",1)
		if i not in [EXIT,0] and i%3==0:
			box(Vector3(0,2.6,.142),Vector3(4.85,5.2,.19),"steel")
			for j in 29:box(Vector3(0,.115+j*.168,.24),Vector3(4.8,.048,.052),"rust")
			box(Vector3(0,.24,.31),Vector3(4.78,.25,.13),"wine")
			pipe(Vector3(0,3.26,.31),.128,.63,"warm",1)
		elif i not in [0,EXIT]:
			# Cable trays and vertical clamp rails.
			for j in 8:
				var x:=float(j)*.95-3.31
				pipe(Vector3(x,2.,.19),.114,4.,"steel")
				box(Vector3(x,1.34,.33),Vector3(.22,.064,.08),"brass")
	if i!=EXIT and i%7==3:
		box(Vector3(2.34,2.07,.59),Vector3(1.33,.87,.09),"tar")
		label(Vector3(2.34,2.03,.657),"%02d"%i,.54,Color("d4c199"))

func _fan(center:Vector3):
	pipe(center,3.65,.42,"tar",2)
	for r in [3.78,3.32]:batch("coil","steel",center+Vector3.BACK*.23,Vector3.ONE*r,Vector3(PI*.5,0,0))
	var fan:=group(self,root*(center+Vector3.BACK*.32),root.basis.get_euler().y)
	_blades.append(fan)
	for k in 7:
		var rot:=k*TAU/7.
		shape(fan,"b","steel",Vector3(cos(rot),sin(rot),0.),Vector3(1.49,.36,.081),Vector3(.49,0,rot+.19))
	pipe(center+Vector3.BACK*.42,.63,.36,"rust",2)
	for j in 10:
		var x:float=(float(j)-4.5)*.355
		pipe(center+Vector3(x,0.,.66),.039,2.*sqrt(3.21-x*x),"steel")

func _shutter():
	var gate:=group(self,root*Vector3(0,0,-.12+4.5))
	_doors.append(gate)
	for x in [-3.6,3.6]:
		box(Vector3(x,2.88,4.37),Vector3(1.8,5.75,.39),"steel")
		box(Vector3(x*.79,1.92,4.59),Vector3(.17,3.81,.12),"ochre")
	box(Vector3(0,5.22,4.36),Vector3(BAY,2.28,.44),"tar")
	shape(gate,"b","aqua",Vector3(0,2.17,0),Vector3(5.5,4.39,.22))
	for j in 18:
		shape(gate,"b","steel",Vector3(0,.28+j*.23,0),Vector3(5.42,.09,.26))
	shape(gate,"b","stripe",Vector3(0,.21,0),Vector3(5.44,.36,.34))
	shape(gate,"b","warm",Vector3(0,2.3,0),Vector3(1.69,.105,.32))
	for signum in [-1,1]:
		_solid(root*Vector3(signum*3.6,0,4.42),Vector2(1.34,.57))

func _barrier(i:int,kind:int):
	if kind==JUMP:
		if i in [24,76]:
			for x in [-3.,-1.,1.,3.]:
				box(Vector3(x,.245,0),Vector3(1.94,.45,.67),"tar")
				for z in [-.36,.36]:
					for k in 3:box(Vector3(x,.16+k*.18,z),Vector3(1.99,.081,.082),"ochre")
			pipe(Vector3(0,.54,0),.24,8.1,"steel",1)
		else:
			for j in 2:pipe(Vector3(0,.16+.31*j,0),.33,8.2,"rust" if j==0 else "aqua",1)
			for x in [-3.34,-2.14,-1.97,-.31,.31,1.97,2.14,3.34]:
				pipe(Vector3(x,.47,0),.42,.147,"ochre",1)
		for x in [-2.61,2.61]:
			box(Vector3(x,.44,.27),Vector3(.46,.065,.044),"dim")
	else:
		box(Vector3(0,3.17,0),Vector3(8.96,4.1,.38),"tar")
		for j in 20:
			box(Vector3(0,1.3+.19*j,.2),Vector3(8.94,.12,.064),"steel")
		box(Vector3(0,1.21,.21),Vector3(8.97,.24,.21),"stripe")
		for x in [-2.58,2.58]:
			pipe(Vector3(x,1.35,.34),.064,.82,"dim",1)
		light(Vector3(0,.63,-.43),SAFE,3.,5.)
	for x in [-3.57,3.57]:
		_solid(root*Vector3(x,0.,.48),Vector2(.39,.39))
		pipe(Vector3(x,1.78,.48),.17,3.5,"steel")
		pipe(Vector3(x,1.44,.48),.18,.85,"ochre")
		pipe(Vector3(x,2.6,.48),.21,.22,"warm")
		light(Vector3(x*.87,1.34,1.15),WARM,1.5,5.)

func _hoist(high:float,index:int):
	root.origin.y+=high-1.27
	for x in [-.44,.44]:
		box(Vector3(0,x,0),Vector3(8.97,.24,.78),"ochre")
	for j in 12:
		box(Vector3((j-5.5)*.71,0,0),Vector3(.116,1.18,.36),"steel",Vector3(0,0,.68 if j%2 else -.68))
	var lift:=group(self,root.origin,root.basis.get_euler().y)
	_spools.append([lift,root.origin,root.basis.x,float(index)])
	shape(lift,"b","ochre",Vector3(0,-.42,0),Vector3(1.64,.77,1.32))
	for j in [-1,1]:
		shape(lift,"t","dark",Vector3(j*.31,-1.8,0),Vector3(.065,2.59,.065))
	shape(lift,"b","stripe",Vector3(0,-3.04,0),Vector3(1.11,.67,.67))
	shape(lift,"coil","steel",Vector3(0,-3.62,0),Vector3(.81,1.15,1.17),Vector3(PI*.5,0,0))
	root.origin.y-=high-1.27

func _pallet(side:float):
	for j in 6:box(Vector3(2.48*side,.17,(j-2.5)*.29),Vector3(1.79,.25,.26),"rust")
	for z in [-.54,.54]:
		for x in [-.55,.55]:
			var p:=Vector3(2.48*side+x,.97,z)
			pipe(p,.97,1.49,"wine" if z>0 else "aqua")
			for y in [-.68,-.21,.21,.68]:pipe(p+Vector3.UP*y,.99,.065,"steel")
			pipe(p+Vector3.UP*.74,.89,.036,"tar")

func _electric_arc(i:int):
	var at:=Vector3(2.48*(1 if i%2==0 else -1),3.12,-.22)
	pipe(at+Vector3.UP*.84,.098,1.84,"steel")
	var flare:=light(at,Color("ff872d"),3.2,5.1,self)
	flare.position=root*at
	var sparks:=GPUParticles3D.new()
	add_child(sparks)
	sparks.position=root*at
	sparks.amount=52
	sparks.lifetime=.89
	sparks.visibility_aabb=AABB(Vector3(-3,-5,-3),Vector3(6,7,6))
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p:=ParticleProcessMaterial.new()
	p.gravity=Vector3.DOWN*13.4
	p.initial_velocity_min=.19
	p.initial_velocity_max=3.15
	p.spread=72.
	p.direction=Vector3.DOWN
	p.scale_min=.31
	p.scale_max=1.
	sparks.process_material=p
	var b:=BoxMesh.new()
	b.size=Vector3(.016,.076,.016)
	b.material=paint["warm"]
	sparks.draw_pass_1=b
	_arc.append([sparks,flare,float(i)])

func _sacks(i:int,high:float):
	for side in [-1,1]:
		var axis:=root.basis.x*float(side)
		if _edges[_nodes[i]].has(Vector2i(roundi(axis.x),roundi(axis.z))):continue
		for j in 3:
			var rail:=Vector3(3.17*side,high-.6,(j-1)*2.85)
			_solid(root*rail,Vector2(.59,.59))
			var n:=group(self,root*rail,root.basis.get_euler().y-side*1.14+j*.48)
			var length:=high*.49+rng.randf_range(-.37,.37)
			shape(n,"t","steel",Vector3.DOWN*length*.5,Vector3(.047,length,.047))
			# Bundles suspended from the laundry conveyor have disturbingly
			# human proportions. A flattened strap binds the two halves.
			var body:=Vector3.DOWN*length
			shape(n,"s","cloth",body+Vector3(.048,.89,.032),Vector3(.367,.495,.393),Vector3(.1,.0,-.24))
			shape(n,"s","cloth",body+Vector3.UP*.326,Vector3(.731,1.083,.557))
			shape(n,"s","cloth",body+Vector3.DOWN*.423,Vector3(.521,1.272,.463))
			shape(n,"s","cloth",body+Vector3(0.,-.91,.082),Vector3(.387,.421,.419))
			for y in [-.43,.004,.52,.872]:
				var w:=.697 if y<0 else (.628 if y<.1 else (.54 if y<.7 else .41))
				shape(n,"t","wine" if y<-.4 else "rubber",body+Vector3.DOWN*y,Vector3(w,.062,w*.829))
			shape(n,"b","bone",body+Vector3(-.097,.318,.304),Vector3(.101,.162,.014),Vector3(.14,0.,-.19))
			hanging.append(n)

# Walls are registered in every bay they touch. Sweeping X and Z in
# separate passes allows the runner to slide along a wall after a bad turn.
func _solid(center:Vector3,extent:Vector2):
	var p:=Vector2(center.x,center.z)
	var bounds:=Rect2(p-extent,extent*2.)
	for spot:Vector2i in _nodes:
		if Rect2(Vector2(spot)*BAY-Vector2.ONE*4.55,Vector2.ONE*9.1).intersects(bounds):
			_walls[spot].append(bounds)

func _passes(next:Vector3,g,air:float)->bool:
	var cell:=_cell(next)
	if not _index.has(cell):return false
	var id:int=_index[cell]
	var here:=Vector2(next.x,next.z)
	for r:Rect2 in _walls[cell]:
		if r.has_point(here):return false
	if phase in [Stage.SEALED,Stage.BREAKOUT] and id==MID and next.z>_spawn.z-.6:return false
	if BLOCK.has(id):
		var dir:=Vector2(_out[cell][0])
		var z:=absf((here-Vector2(cell)*BAY).dot(dir))
		if z<.69:
			if BLOCK[id]==SLIDE and not g.sliding:return false
			if BLOCK[id]==JUMP and air<.45 and absf((Vector2(g.pos.x,g.pos.z)-Vector2(cell)*BAY).dot(dir))>=.69:return false
	return true

func begin(g,spawn:float):
	phase=Stage.SEALED if spawn>0. else Stage.WAIT
	var id:=MID if spawn>0. else 0
	timer=0.
	_pressure=0.
	_rattle=0.
	_swung=false
	_track.clear()
	g.pos=_point(_nodes[id])
	g.desired_pos=g.pos
	_spawn=g.pos+Vector3.BACK*3.94
	_track.append(g.pos)
	_distance=_spawn.distance_to(g.pos)
	g.monster=_spawn
	g.desired_monster=g.monster
	g.yaw=0.
	g.pitch=-.063
	g.safe=true
	g.active=false
	g.threat=0.
	g.spacing=ALERT_RANGE
	g.steps=0.
	display(g)

func state()->Array:
	return [phase,timer,_pressure]

func read_state(p:Array):
	phase=int(p[0])
	timer=float(p[1])
	_pressure=float(p[2])

func _change_phase(g,to:int):
	phase=to
	timer=0.
	_swung=false
	if phase==Stage.SEALED:
		_spawn=_point(_nodes[MID])+Vector3.BACK*3.94
		_track.clear()
		_track.append(g.pos)
		_distance=g.pos.distance_to(_spawn)
		g.safe=true
		g.active=false
		g.monster=_spawn
		g.threat=0.
		g.spacing=ALERT_RANGE
		g.steps=0.
		g._event(30)
		g._event(56)
		if g.checkpoints:
			g.checkpoint_m=1.
			g._event(23)
	elif phase in [Stage.HUNT,Stage.BREAKOUT]:
		g.safe=false
		g.active=true
		g.stun=1.04
		g._event(20)
		g._event(56)
	elif phase==Stage.DONE:
		g.active=false
		g.threat=0.
		g.steps=0.
		g.safe=true
		g.vitality=mini(100,g.vitality+15)
		g.curtain=.001
		g._event(11)

func _pursue(g,dt:float):
	g.stun=maxf(0.,g.stun-dt)
	# Follow the exact trail around walls and down either branch. Positions
	# are distance-sampled, so the pursuit speed is independent of frame rate.
	var tip:Vector3=_track.back() if not _track.is_empty() else g.monster
	var delta:float=g.pos.distance_to(tip)
	if delta>.17:
		_track.append(g.pos)
		_distance+=delta
		delta=0.
	if not g.active:return
	var pace:float=[4.12,4.93,5.51][g.difficulty]
	if phase==Stage.BREAKOUT:pace+=.26
	g.steps=0. if g.stun>0 else pace+clampf((_distance-ALERT_RANGE)*.42,0.,4.11)
	var travel:float=g.steps*dt
	while travel>0. and not _track.is_empty():
		var length:float=g.monster.distance_to(_track[0])
		var advance_by:=minf(length,travel)
		g.monster=g.monster.move_toward(_track[0],advance_by)
		_distance=maxf(0.,_distance-advance_by)
		travel-=advance_by
		if length<=advance_by+.0001:_track.pop_front()
	g.spacing=_distance+delta
	var direct:float=g.monster.distance_to(g.pos)
	# A player doubling back on the same aisle meets the hunter immediately.
	if _cell(g.pos)==_cell(g.monster):g.spacing=minf(g.spacing,direct)
	g.threat=clampf(1.-g.spacing/24.,.15,1.)
	if g.stun<=0 and g.spacing<=1.05:g._end("kill")

func advance(g,dt:float):
	timer+=dt
	_rattle=maxf(0.,_rattle-dt)
	var old:Vector3=g.pos
	var direction:Vector3=Basis(Vector3.UP,g.yaw)*Vector3(g.movement.x,0,g.movement.y)
	g.jumps=maxf(0.,g.jumps-dt)
	var arc:float=1.-g.jumps/g.Course.DURATION
	var air:float=4.*g.Course.HEIGHT*arc*(1.-arc)
	var pace:=3.92 if g.sliding else (7.94 if g.sprinting else 5.67)
	var step:=direction*pace*dt
	for axis in [0,2]:
		var next:Vector3=g.pos
		next[axis]+=step[axis]
		if _passes(next,g,air):g.pos=next
		elif absf(step[axis])>.035 and _rattle<=0. and BLOCK.has(_index[_cell(g.pos)]):
			_rattle=1.7
			g._event(8)
	var id:int=_index[_cell(g.pos)]
	var head:float=.65 if g.sliding else 1.57+air
	if BLOCK.has(id):
		var dir:=Vector2(_out[_nodes[id]][0])
		var dist:=absf(Vector2(g.pos.x,g.pos.z).dot(dir)-Vector2(_nodes[id]).dot(dir)*BAY)
		if dist<.69:
			head=.65 if BLOCK[id]==SLIDE else maxf(2.04,head)
	g.eye_height=lerpf(g.eye_height,head,1.-exp(-dt*20.))
	g.walk_rate=old.distance_to(g.pos)/maxf(.001,dt)
	g._stride(dt)
	if phase==Stage.HUNT and id==MID and g.pos.z<=_point(_nodes[MID]).z+1.79:
		_change_phase(g,Stage.SEALED)
	if phase in [Stage.WAIT,Stage.SEALED]:
		var first:=phase==Stage.WAIT
		if not _swung and timer>(.8 if first else 2.34):
			g._event(30)
			_swung=true
		if _distance>(16.6 if first else 33.) or timer>(5.7 if first else 8.6):
			_change_phase(g,Stage.HUNT if first else Stage.BREAKOUT)
	_pressure=lerpf(_pressure,1. if g.active else 0.,1.-exp(-dt*2.7))
	_pursue(g,dt)
	if g.screen!="play":return
	if id==EXIT and g.pos.z<_point(_nodes[EXIT]).z-1.6:
		_change_phase(g,Stage.DONE)

func overlay(_ui,_g):pass

func display(g):
	_doors[0].position.y=0. if phase==Stage.WAIT else 4.26*(smoothstep(.0,.73,timer) if phase==Stage.HUNT else 1.)
	_doors[1].position.y=4.26
	if phase==Stage.SEALED:_doors[1].position.y=4.26*(1.-smoothstep(.0,.32,timer))
	if phase==Stage.BREAKOUT:_doors[1].position.y=4.26*smoothstep(.0,.87,timer)
	if phase in [Stage.HUNT,Stage.BREAKOUT] and timer<.72:
		blackout=maxf(blackout,.46+.35*sin(timer*44.))
	for item in _arc:
		var active:bool=g.pos.distance_squared_to(item[0].position)<625. and sin(g.age*3.+item[2])>.44
		item[0].emitting=active
		item[1].light_energy=5.1*absf(sin(g.age*57.)) if active else .0

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	for fan in _blades:
		if player.distance_squared_to(fan.position)<2116.:fan.rotation.z=t*4.27
	for pair in _spools:
		if player.distance_squared_to(pair[1])<2116.:
			pair[0].position=pair[1]+pair[2]*sin(pair[3]+t*.58)*2.46
			pair[0].rotation.z=(.061+_pressure*.122)*sin(t*1.72+pair[3])
