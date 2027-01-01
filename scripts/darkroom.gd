extends "res://scripts/station.gd"

# The same space is crossed twice. The return is played facing the pursuer.
const WHEEL=Vector3(0,1.3,-63.32)
const CALL=Vector3(1.86,1.4,-3.76)
const SCARLET=Color("ff2211")
const MILK=Color("ffe2aa")
const CYAN=Color("7cdef3")
const RADIUS=.36
var walls:Array[AABB]=[]
var expanded:Array[AABB]=[]
var nav:=AStarGrid2D.new()
var route:=PackedVector3Array()
var plan_time:=0.
var index:=0
var valve:Node3D
var needle:MeshInstance3D
var shutters:Array[Node3D]=[]
var cold_lamps:Array[OmniLight3D]=[]
var strips:Array[MeshInstance3D]=[]
var reflected:OmniLight3D
var iris:MeshInstance3D
var pressure:=0.
var current:=false
var latched:=false
var flick:=0.
var sign_panel:Label3D
var sign_board:MeshInstance3D

func _ready():
	rng.seed=6186
	_environment()
	_materials()
	env.ambient_light_color=Color("657586")
	env.ambient_light_energy=.103
	env.fog_light_color=Color("412021")
	env.fog_density=.024
	env.volumetric_fog_density=.034
	var ring:=TorusMesh.new()
	ring.outer_radius=.5
	ring.inner_radius=.425
	ring.rings=32
	ring.ring_segments=7
	units["ring"]=ring
	for a in [["wine","501713"],["teal","314949"],["paper","c2ab7b"],["file","665349"],["moss","545243"],["oxide","874333"]]:
		var m:=paint.wall.duplicate() as ShaderMaterial
		m.set_shader_parameter("paint",Color(a[1]))
		paint[a[0]]=m
	for a in [["ruby",SCARLET,6.],["plate",CYAN,1.4],["ink",Color("0c151d"),.18]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=a[1]
		m.emission_enabled=true
		m.emission=a[1]
		m.emission_energy_multiplier=a[2]
		paint[a[0]]=m
	_room()
	_lift()
	_pump()
	_flush()
	_map()

func _solid(x:float,z:float,w:float,l:float):
	var a:=AABB(Vector3(x-w*.5,-1,z-l*.5),Vector3(w,6.,l))
	walls.append(a)
	expanded.append(a.grow(RADIUS))

func _wall(x:float,z:float,w:float,l:float):
	_solid(x,z,w,l)
	box(Vector3(x,1.94,z),Vector3(w,3.88,l),"wall")
	box(Vector3(x,.66,z),Vector3(w+.02,1.32,l+.02),"teal")
	box(Vector3(x,1.32,z),Vector3(w+.05,.065,l+.05),"rust")
	box(Vector3(x,.12,z),Vector3(w+.08,.24,l+.08),"rubber")

func _room():
	box(Vector3(0,-.12,-34),Vector3(25,.24,77),"floor")
	box(Vector3(0,3.99,-34),Vector3(25,.24,77),"steel")
	for s in [-1,1]:
		_wall(s*12.26,-34,.48,77)
		for y in [2.91,3.23,3.53]:
			pipe(Vector3(s*11.74,y,-34),.18,76.,"steel" if y<3.48 else "rust",2)
		for z in range(-70,5,4):
			box(Vector3(11.9*s,1.94,z),Vector3(.32,3.88,.41),"teal")
			box(Vector3(11.71*s,3.23,z),Vector3(.48,.97,.113),"rust")
	_wall(0,4.2,25,.4)
	_wall(0,-72.2,25,.4)
	for z in range(-70,5,5):
		box(Vector3(0,3.74,z),Vector3(24,.34,.22),"steel")
		for x in [-8.,8.]:
			pipe(Vector3(x,3.46,z),.082,5.1,"rust",2)
	for z in [-6.,-27.,-50.,-69.]:
		for s in [-1,1]:
			var p:=Vector3(9.9*s,3.12,z)
			pipe(p+Vector3.UP*.33,.064,.78,"steel")
			pipe(p,.48,.12,"rubber")
			pipe(p+Vector3.DOWN*.18,.24,.31,"ruby")
			pipe(p+Vector3.DOWN*.36,.29,.075,"steel")
			var bulb:=light(p+Vector3.DOWN*.5,SCARLET,3.7,10.)
			if z== -50.:flickers.append([bulb,3.7,rng.randf()*3.])
	# Stacks run both ways. Offset cross aisles allow a second route through every bay.
	for cell in [[-6.,-16.,1.4,11.],[0.,-15.,1.4,7.],[6.,-16.,1.4,11.],
			[-6.3,-25.,10.8,1.6],[5.3,-29.,10.9,1.6],
			[-8.,-39.,1.4,10.],[-3.,-37.,1.4,9.],[3.,-40.,1.4,12.],[8.,-39.,1.4,10.],
			[5.,-49.,10.,1.4],[-6.,-53.,10.,1.4],
			[-6.,-60.,1.4,7.],[6.,-60.,1.4,7.]]:
		_shelf(cell[0],cell[1],cell[2],cell[3])
	for a in [[3.,-14.],[-3.,-21.],[2.,-26.],[-3.,-30.],[0.,-38.],[-2.,-48.],[2.,-54.],[0.,-60.]]:
		_emergency(Vector3(a[0],3.16,a[1]))
	for s in [-1,1]:
		_lightbox(Vector3(11.74*s,1.64,-15.),-s*PI/2,s==1)
		_lightbox(Vector3(11.74*s,1.64,-59.),-s*PI/2,true)
		_films(Vector3(9.42*s,3.28,-33.))
		_films(Vector3(9.42*s,3.28,-47.))
	_films(Vector3(0,3.34,-10.))
	_films(Vector3(0,3.34,-56.))
	for a in [[0.,-11.42],[3.,-33.9],[6.,-56.38]]:
		var hanger:=Vector3(a[0],3.045,a[1]+.19)
		box(hanger,Vector3(2.48,.46,.046),"rubber")
		for s in [-1,1]:pipe(hanger+Vector3(s*.97,.48,0),.032,.78,"steel")
		label(hanger+Vector3.BACK*.03,"DRUCKRAUM   ↑",.197,MILK)
		label(hanger+Vector3.FORWARD*.03,"AUFZUG   ↑",.21,SAFE).rotation.y=PI
	# A last note left by a technician in the pump room.
	box(Vector3(0,1.58,-64.),Vector3(4.3,3.16,.5),"teal")
	_solid(0,-64.,4.3,.5)
	label(Vector3(0,2.77,-63.72),"DRUCKRAUM",.27,MILK)
	label(Vector3(0,2.28,-63.72),"IM LICHT HÄLT ES STILL",.163,Color("ffe5ce"),null,true).rotation.z=.04

func _emergency(p:Vector3):
	for s in [-1,1]:pipe(p+Vector3(.9*s,.35,0),.026,.71,"steel")
	box(p,Vector3(2.15,.18,.28),"steel")
	box(p+Vector3.DOWN*.1,Vector3(1.82,.05,.1),"ruby")
	strips.append(shape(self,"b","safe",p+Vector3.DOWN*.145,Vector3(1.83,.038,.15)))
	light(p+Vector3.DOWN*.4,SCARLET,2.2,7.)
	cold_lamps.append(light(p+Vector3.DOWN*.36,SAFE,0.,7.5,self))

func _shelf(x:float,z:float,w:float,l:float):
	_solid(x,z,w,l)
	var long_side:=maxf(w,l)
	var thick:=minf(w,l)
	var n:=ceili(long_side/1.82)
	var span:=long_side/n
	root=Transform3D(Basis(Vector3.UP,PI/2 if l>w else 0.),Vector3(x,0,z))
	box(Vector3(0,1.46,0),Vector3(long_side,2.92,thick-.17),"teal")
	for j in n+1:
		var u:float=-long_side*.5+j*span
		for s in [-1.,1.]:
			box(Vector3(u,1.44,s*thick*.48),Vector3(.072,2.88,.055),"rust")
		if j==n:continue
		for k in 6:
			var y:=.17+k*.436
			box(Vector3(u+span*.5,y,0),Vector3(span,.044,thick),"steel")
			for s in [-1.,1.]:
				var count:=rng.randi_range(2,5)
				var width:=span/count
				for f in count:
					var v:=Vector3(u+(f+.5)*width,y+.21,s*(thick*.5-rng.randf_range(.048,.116)))
					var mat:String=["file","moss","rubber","oxide","file","cloth"][rng.randi()%6]
					box(v,Vector3(width-.034,rng.randf_range(.31,.38),.175),mat)
					if rng.randf()<.65:
						box(v+Vector3(0,.034,s*.09),Vector3(.16,.065,.01),"paper")
					box(v+Vector3(0,-.057,s*.096),Vector3(.11,.031,.023),"dark")
	for s in [-1.,1.]:
		box(Vector3(s*long_side*.5,1.44,0),Vector3(.135,2.87,thick),"steel")
		box(Vector3(s*(long_side*.5+.072),2.,0),Vector3(.02,.71,.83),"rubber")
		var nrm:=root
		root=root*Transform3D(Basis(Vector3.UP,PI*.5*s),Vector3(s*(long_side*.5+.09),2.,0))
		label(Vector3.ZERO,"%02d"%rng.randi_range(12,86),.44,Color("d4ba91"))
		root=nrm
	root=Transform3D.IDENTITY

func _lightbox(p:Vector3,angle:float,infected:bool):
	root=Transform3D(Basis(Vector3.UP,angle),p)
	box(Vector3.ZERO,Vector3(3.2,1.74,.22),"steel")
	box(Vector3(0,0,.12),Vector3(3.,1.5,.04),"plate")
	for j in 3:
		var v:=Vector3(j-1,0,.17)
		box(v,Vector3(.91,1.32,.018),"ink")
		box(v+Vector3(-.25,.56,.022),Vector3(.2,.045,.02),"plate")
		casting("film","plate",v+Vector3.BACK*.024,Vector3.ONE*.92,Vector3(0,0,.047*(j-1)))
		if infected and j>0:
			for k in 12*j:
				var vec:=Vector3(.19,.0,.04)
				for h in 4:
					var d:=Vector3(rng.randf_range(-.13,.052),rng.randf_range(-.143,.14),.0)
					box(v+vec+d*.5,Vector3(d.length(),.035-.006*h,.01),"ink",Vector3(0,0,atan2(d.y,d.x)))
					vec+=d
	light(Vector3(0,.16,.51),CYAN,1.1,4.)
	root=Transform3D.IDENTITY

func _films(p:Vector3):
	pipe(p,.026,4.5,"steel",1)
	for i in 12:
		var anchor:=p+Vector3((i-5.5)*.355,0,rng.randf_range(-.1,.1))
		var h:=rng.randf_range(.39,.85)
		var clip:=group(self,anchor,rng.randf_range(-.42,.42))
		shape(clip,"b","rubber",Vector3(0,-h*.5,0),Vector3(.3,h,.012))
		for s in [-1,1]:
			shape(clip,"b","file",Vector3(s*.121,-h*.5,0),Vector3(.017,h,.017))
		shape(clip,"b","brass",Vector3(0,-.04,0),Vector3(.07,.1,.049))
		hanging.append(clip)

func _lift():
	# Cabin opens towards the reception room. The rear wall forces a real
	# choice of return aisle even when both players know the building.
	_wall(0,-8.7,6.,.4)
	for s in [-1,1]:
		_wall(2.83*s,-6.27,.34,4.7)
		_wall(2.15*s,-4.,1.7,.34)
		pipe(Vector3(s*2.52,1.26,-6.1),.072,4.1,"brass",2)
		var d:=group(self,Vector3(.66*s,0,-4.))
		shape(d,"b","steel",Vector3(0,1.47,0),Vector3(1.31,2.94,.18))
		for j in 9:shape(d,"b","teal",Vector3((j-4)*.141,1.5,.093),Vector3(.07,2.92,.025))
		shape(d,"b","rubber",Vector3(-.6*s,1.5,.103),Vector3(.076,2.94,.057))
		shutters.append(d)
		box(Vector3(2.95*s,1.64,-6.),Vector3(.18,1.2,1.9),"rubber")
		root=Transform3D(Basis(Vector3.UP,s*PI/2),Vector3(3.055*s,1.62,-6.))
		label(Vector3.ZERO,"AUFZUG",.34,SAFE)
		root=Transform3D.IDENTITY
	box(Vector3(0,3.38,-4.),Vector3(3.12,.98,.46),"rubber")
	label(Vector3(0,3.32,-3.74),"LASTENAUFZUG",.33,MILK)
	sign_board=shape(self,"b","paper",Vector3(0,1.58,-3.82),Vector3(2.49,.94,.05))
	sign_panel=label(Vector3(0,1.64,-3.78),"Kein Druck\nVentil im Druckraum öffnen",.107,Color("221712"),null,true)
	box(CALL,Vector3(.29,.64,.15),"steel")
	pipe(CALL+Vector3.BACK*.086,.181,.052,"brass",2)
	iris=sculpt(self,"vessel",CALL+Vector3.BACK*.121,"ruby",Vector3(.129,.058,.129),Vector3(PI/2,0,0))
	label(Vector3(0,1.64,-8.47),"LÜFTUNG    − 3",.39,CYAN)
	pipe(Vector3(0,3.,-6.),.1,2.54,"cold",1)
	light(Vector3(0,2.72,-6.),CYAN,2.5,5.)
	light(Vector3(0,2.48,-2.62),MILK,1.28,5.)
	for s in [-1,1]:
		_emergency(Vector3(s*5,3.23,-4))
		root=Transform3D(Basis.IDENTITY,Vector3(s*6.,2.52,-5.1))
		box(Vector3.ZERO,Vector3(3.8,.67,.06),"rubber")
		label(Vector3(0,0,.042),"DRUCKRAUM   ↑",.26,MILK)
		for x in [-1.6,1.6]:pipe(Vector3(x,.83,0),.035,1.56,"steel")
		root=Transform3D.IDENTITY
	label(Vector3(0,1.97,-8.94),"AUFZUG    ↔",.43,SAFE).rotation.y=PI

func _pump():
	for s in [-1,1]:
		var x:float=s*1.57
		pipe(Vector3(x,1.72,-63.57),.22,3.44,"rust")
		for y in [.21,1.42,2.73]:pipe(Vector3(x,y,-63.57),.36,.1,"steel")
		for j in 4:
			var u:float=s*(3.25+j*2.28)
			_solid(u,-70.,1.6,1.6)
			casting("vessel","teal",Vector3(u,1.66,-70.),Vector3(1.56,3.37,1.56))
			for y in [.21,1.3,2.45,3.19]:pipe(Vector3(u,y,-70.),1.59,.089,"rust")
			pipe(Vector3(u,3.45,-70.),.38,.8,"steel")
	pipe(Vector3(0,1.3,-63.57),.22,3.1,"rust",1)
	pipe(WHEEL+Vector3.FORWARD*.19,.19,.54,"steel",2)
	valve=group(self,WHEEL)
	sculpt(valve,"wheel",Vector3.ZERO,"selvage",Vector3.ONE*.932)
	pipe(WHEEL+Vector3(.961,.277,-.176),.061,.554,"brass")
	var center:=WHEEL+Vector3(.961,.577,-.176)
	pipe(center,.481,.141,"steel",2)
	pipe(center+Vector3.BACK*.067,.412,.035,"paper",2)
	for j in 13:
		var a:float=(float(j)-6.)*.384
		box(center+Vector3(.164*sin(a),.164*cos(a),.09),Vector3(.013,.039,.01),"wine" if j>=9 else "dark",Vector3(0,0,-a))
	needle=shape(self,"b","wine",center+Vector3.BACK*.104,Vector3(.019,.163,.012))
	pipe(center+Vector3.BACK*.106,.048,.019,"brass",2)
	label(Vector3(0,.52,-63.71),"AUFZUG   /   8 bar",.138,MILK)
	light(Vector3(.72,2.95,-62.36),MILK,2.32,6.)
	reflected=light(Vector3.ZERO,CYAN,0.,2.1,self)

func _map():
	nav.region=Rect2i(-24,-144,49,153)
	nav.cell_size=Vector2(.5,.5)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for b in expanded:
		var low:=Vector2i(ceili(b.position.x*2.),ceili(b.position.z*2.))
		var high:=Vector2i(floori(b.end.x*2.),floori(b.end.z*2.))
		nav.fill_solid_region(Rect2i(low,high-low+Vector2i.ONE).intersection(nav.region))

func _free(p:Vector3)->bool:
	if p.z< -3.51 and p.z> -4.4 and absf(p.x)<1.76 and pressure<.94:return false
	for b in expanded:
		if b.has_point(p):return false
	return true

func _clear(a:Vector3,b:Vector3,wide:=false)->bool:
	for rect in (expanded if wide else walls):
		if rect.intersects_segment(a,b)!=null:return false
	return true

func _node(p:Vector3)->Vector2i:
	var cell:=Vector2i((Vector2(p.x,p.z)*2.).round())
	if not nav.is_point_solid(cell):return cell
	var best:=INF
	var found:=cell
	for y in range(cell.y-2,cell.y+3):
		for x in range(cell.x-2,cell.x+3):
			var c:=Vector2i(x,y)
			if not nav.is_in_boundsv(c) or nav.is_point_solid(c):continue
			var d:=p.distance_squared_to(Vector3(x*.5,0,y*.5))
			if d<best:
				best=d
				found=c
	return found

func _follow(g,dt:float):
	plan_time-=dt
	if plan_time<=0:
		plan_time=.16
		route.clear()
		index=0
		if not _clear(g.monster,g.pos,true):
			for v in nav.get_point_path(_node(g.monster),_node(g.pos)):
				route.append(Vector3(v.x,0,v.y))
			# Cut straight across visible parts of the path, never across shelves.
			while index+1<route.size() and _clear(g.monster,route[index+1],true):index+=1
		route.append(g.pos)
	while index<route.size()-1 and g.monster.distance_to(route[index])<.08:index+=1
	g.monster=g.monster.move_toward(route[index],dt*g.steps)

func begin(g,spawn:float):
	g.pos=Vector3(0.,0.,.57)
	g.yaw=0.
	g.pitch=.035
	current=spawn>0.
	pressure=1. if current else 0.
	g.safe=not current
	g.active=current
	g.monster=Vector3(0.,0.,-68.2)
	if current:g.pos=Vector3(0.,0.,-61.5)
	g.threat=0.
	g.steps=0.
	g.spacing=g.monster.distance_to(g.pos)
	g.desired_pos=g.pos
	g.desired_monster=g.monster
	latched=false
	flick=0.
	plan_time=0.
	route.clear()

func target(g)->int:
	if current:return 0
	if g.pos.z>WHEEL.z and g.pos.distance_to(WHEEL)<3.05 and g._looking(WHEEL,.69):return 120
	if g.pos.z>CALL.z and g.pos.distance_to(CALL)<2.78 and g._looking(CALL,.46):return 121
	return 0

func prompt(g)->String:
	return "Speiseventil öffnen" if target(g)==120 else "Kein Druck"

func hand(g)->int:return 2 if target(g)==120 else 0

func act(g,key:int):
	if target(g)!=120 or key!=2:return
	current=true
	g.safe=false
	g.active=true
	g._event(30)
	if g.checkpoints:g.checkpoint_m=1.

func advance(g,dt:float):
	var old:Vector3=g.pos
	var m:Vector2=g.movement.limit_length()
	var speed:=1.52 if g.sliding else (3.85 if g.sprinting else 2.37)
	g.ducked=g.sliding
	g.eye_height=move_toward(g.eye_height,.81 if g.ducked else 1.57,dt*4.)
	var v:=Vector3(m.x,0,m.y).rotated(Vector3.UP,g.yaw)*dt*speed
	var p:Vector3=g.pos+Vector3.RIGHT*v.x
	if _free(p):g.pos=p
	p=g.pos+Vector3.BACK*v.z
	if _free(p):g.pos=p
	g.walk_rate=g.pos.distance_to(old)/maxf(.001,dt)
	g._stride(dt)
	if not current:return
	pressure=minf(1.,pressure+dt*.36)
	if g.pos.z< -4.14 and g.pos.z> -8. and absf(g.pos.x)<1.18:
		g.active=false
		g.safe=true
		g._event(11)
		g.curtain=.001
		return
	g.spacing=g.pos.distance_to(g.monster)
	var gaze:Vector3=g.monster+Vector3.UP*1.44-g.pos-Vector3.UP*g.eye_height
	var visible:bool=g.spacing<16.4 and _clear(g.pos,g.monster)
	var lit:bool=visible and g._aim().dot(gaze.normalized())>.93
	g.stun=.29 if lit else maxf(0.,g.stun-dt)
	if lit and not latched:
		if flick<=0.:g._event(35)
		flick=2.5
	latched=lit
	flick=maxf(0.,flick-dt)
	g.threat=clampf(1.-g.spacing/16.,.03,1.)*(.44 if g.stun>0 else 1.)
	g.steps=0. if g.stun>0 or pressure<.58 else [3.81,4.55,5.04][g.difficulty]
	if g.steps>0:
		_follow(g,dt)
	else:plan_time=0.
	if g.spacing<1.01 and visible:g._end("kill")

func state()->Array:return [int(current),pressure,int(latched)]

func read_state(p:Array):
	current=bool(p[0])
	pressure=p[1]
	latched=bool(p[2])

func display(g):
	valve.rotation.z=-pressure*TAU
	var angle:=lerpf(1.94,-1.28,pressure)
	needle.rotation.z=angle
	needle.position=WHEEL+Vector3(.961-.071*sin(angle),.577+.071*cos(angle),-.072)
	for i in 2:shutters[i].position.x=(2*i-1)*(.66+pressure*1.28)
	iris.material_override=paint.safe if current else paint.ruby
	sign_board.visible=pressure<.03
	sign_panel.visible=pressure<.03
	for i in strips.size():
		var lamp:OmniLight3D=cold_lamps[i]
		var power:=smoothstep(.15,.83,pressure)
		strips[i].visible=power>.3
		lamp.light_energy=power*(2.45+.32*sin(g.age*3.-lamp.position.z*.67))
	reflected.position=g.monster+Vector3.UP*1.89+g.monster.direction_to(g.pos)*.6
	reflected.light_energy=1.24 if latched else 0.

func overlay(_ui,_g):pass
