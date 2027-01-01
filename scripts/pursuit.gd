extends RefCounted

# Each fork is a pair of trails around a solid wooded island. Progress is
# measured along the road, not by the direction of the shared camera.
const FORKS:=[78.,168.]
const LENGTH:=44.
const JOIN:=3.6
const TREES:=[25.,139.,226.]
const FALL:=1.52
enum { BEHIND, CHARGING, ROUNDING, ESCAPED }
var phase:=BEHIND
var trap:=0
var blocked_side:=0
var lane:=1
var starts:=[-1.,-1.,-1.]
var fallen:=[]
var splinters:=[]
var signals:=[]

static func split(d:float)->float:
	for start in FORKS:
		var s:float=d-start
		if s>=0. and s<=LENGTH:
			return 4.7*smoothstep(0.,12.,minf(s,LENGTH-s))
	return 0.

static func in_fork(d:float)->bool:
	return split(d)>0.

func begin(spawn:float):
	phase=BEHIND
	trap=1 if spawn>FORKS[0] else randi_range(0,1)
	blocked_side=0
	lane=1
	for i in TREES.size():
		starts[i]=-10. if spawn>TREES[i] else -1.
	draw(0.)

func state()->Array:
	return [phase,trap,blocked_side,lane,starts[0],starts[1],starts[2]]

func read_state(p:Array):
	phase=int(p[0])
	trap=clampi(int(p[1]),0,1)
	blocked_side=int(p[2])
	lane=int(p[3])
	for i in TREES.size():starts[i]=float(p[4+i])

func constrain(w,p:Vector3,x:float,d:float)->Vector3:
	var road:float=w.road(d)
	var center:=split(d)
	var half_width:=lerpf(2.71,1.96,smoothstep(0.,4.7,center))
	var inner:=maxf(0.,center-half_width)
	var offset:=clampf(x-road,-center-half_width,center+half_width)
	var prev:float=p.x-w.road(-p.z)
	if inner>0.:
		# A player who runs into the tip of the divider must actually steer.
		if absf(offset)<inner and absf(prev)<.33 and split(-p.z)<=2.47:
			return w.trail(-p.z,x-w.road(-p.z))
		var side:=signf(prev) if split(-p.z)>2.47 else signf(offset)
		if side==0.:side=1.
		offset=side*maxf(inner,offset*side)
	return w.trail(d,offset)

func trees_step(g,d:float,dt:float):
	for i in TREES.size():
		if starts[i]==-1. and d>=TREES[i]-16.8:
			starts[i]=g.age
			g._event(50+i)
		if starts[i]<0.:continue
		var clock:float=g.age-starts[i]
		if clock>=FALL-.34 and clock-dt<FALL-.34:
			g._event(53+i)
		if clock>=FALL and clock-dt<FALL:
			g._event(56)

# The hunter runs back down the chosen trail and must take the same bend
# as the player. A longitudinal gap alone would kill through the island.
func intercept(g,d:float,dt:float)->bool:
	var start:float=FORKS[trap]
	var rel:=d-start
	var off:float=g.pos.x-g.world.road(d)
	if split(d)>2.7:lane=1 if off>0. else -1
	if phase==BEHIND and rel>=15. and rel<27.:
		phase=CHARGING
		blocked_side=lane
		g.monster=g.world.trail(d+13.8,blocked_side*split(d+13.8))
		g.stun=[1.17,.85,.58][g.difficulty]
		g._event(49)
		if g.mode=="host":g._snapshot(true)
	if phase not in [CHARGING,ROUNDING]:return false
	var junction:=start+JOIN
	var md:float=-g.monster.z
	# At the nose of the island the two shoulders already overlap. Accept
	# a cut across the tip even if the player did not run back to its center.
	var crossed:bool=rel<6.2 and off*blocked_side<-.1
	if (d<=junction or crossed) and phase==CHARGING:
		phase=ROUNDING
		g._event(57)
	var charging:bool=phase==CHARGING
	var front_speed:float=[3.78,4.52,5.1][g.difficulty]
	g.steps=0. if g.stun>0 else front_speed
	md-=g.steps*dt
	g.monster=g.world.trail(md,split(md)*blocked_side)
	var same_path:bool=charging or (d>junction and off*blocked_side>0. and split(d)>1.65 and rel<33.)
	g.spacing=md-d if same_path or d<junction else md-junction+d-junction
	g.threat=clampf(1.-g.spacing/22.,.52,1.)
	if g.spacing<=1.05 or g.monster.distance_to(g.pos)<1.02:
		g._end("kill")
	elif not charging and md<=junction and d>junction and off*blocked_side<0.:
		phase=ESCAPED
		lane=-blocked_side
		g.next_sting=maxf(d+randf_range(24.,36.),start+LENGTH+2.)
		g.stun=.38
	return true

func build(w):
	for index in FORKS.size():
		var start:float=FORKS[index]
		for j in 17:
			var d:=start+7.6+1.79*j
			var pos:Vector3=w.trail(d)
			var extent:=maxf(.43,split(d)-2.15)
			w.root=Transform3D(Basis.IDENTITY,pos)
			w.batch("s","rock",Vector3(0,-.17,0),Vector3(extent*1.86,1.93+.37*sin(j*3.1),3.12),Vector3(.1,.18,.07))
			if j%2==0:
				w.batch("fir","pine",Vector3(0,7.53,0),Vector3.ONE,Vector3(.05*sin(j),j,.033))
				w.batch("bough","needle",Vector3(0,-.24,0),Vector3.ONE,Vector3(.05*sin(j),j,.033))
			for side in [-1,1]:
				var verge:float=side*extent*.83
				w.batch("fern","foliage",Vector3(verge,.01,.47),Vector3.ONE*1.16,Vector3(0,j,0))
				if index==0 and j>1 and j<15:
					w.pipe(Vector3(verge,.44,0),.145,2.25,"pine")
					for y in [.49,.93]:
						w.box(Vector3(verge,y,0),Vector3(.12,.12,2.02),"pine")
				elif index==1 and j%2==0:
					w.pipe(Vector3(verge,1.3,0),.182,3.8,"rust")
					for y in [.6,1.8,2.7]:
						w.pipe(Vector3(verge,y,0),.054,3.69,"steel",2)
		for side in [-1,1]:
			for j in 9:
				var d:=start+5.4+j*4.12
				w.root=Transform3D(Basis.IDENTITY,w.trail(d,side*(split(d)+1.93)))
				w.pipe(Vector3(0,.58,0),.12,1.27,"pine")
				w.pipe(Vector3(0,1.09,0),.135,.19,"dim")
				if j in [1,4,7]:
					w.box(Vector3(0,1.32,0),Vector3(.27,.31,.26),"steel")
					w.box(Vector3(0,1.33,.145),Vector3(.18,.18,.06),"dim")
					w.light(Vector3(-side*.65,1.59,0),Color("ffc67a") if index==0 else Color("83c8de"),2.6,6.3)
					if j==4:
						var signal_lamp=w.light(Vector3(-side*1.84,2.36,-4.6),Color("ff2112"),0.,10.,w)
						signal_lamp.position=w.trail(start+26.,4.66*side)+Vector3.UP*2.7
						signals.append([index,side,signal_lamp])
			# White paint on the inside of the fork is visible on the return trip.
			for j in [7.6,35.9]:
				var d:float=start+j
				w.root=Transform3D(Basis.IDENTITY,w.trail(d,side*(split(d)-1.63)))
				w.box(Vector3(0,.72,0),Vector3(.14,1.65,.16),"pine")
				w.box(Vector3(0,1.34,0),Vector3(.18,.21,.19),"dim")
				w.light(Vector3(side*.31,1.4,0),Color("ffa870"),1.9,5.2)
		w.root=Transform3D.IDENTITY
	for i in TREES.size():_build_tree(w,i)

func _build_tree(w,index:int):
	var d:float=TREES[index]
	var side:=1. if index%2==0 else -1.
	var pivot:Node3D=w.group(w,w.trail(d)+Vector3(side*3.49,.34,0))
	fallen.append(pivot)
	var trunk:=CylinderMesh.new()
	trunk.bottom_radius=.385
	trunk.top_radius=.119
	trunk.height=11.4
	trunk.radial_segments=18
	var bark=w.shape(pivot,"t","pine",Vector3.UP*5.7,Vector3.ONE)
	bark.mesh=trunk
	w.shape(pivot,"t","brass",Vector3.DOWN*.016,Vector3(.66,.035,.66))
	w.shape(w,"t","pine",pivot.position-Vector3.UP*.24,Vector3(.86,.43,.86))
	for j in 10:
		var phi:=float(j)*2.399
		w.shape(pivot,"t","pine",Vector3(.32*cos(phi),.17,.32*sin(phi)),Vector3(.088,.88+.32*sin(phi),.09),Vector3(.14,0,.07))
	for j in 16:
		var rot:=float(j)*2.39
		var branch:=Vector3(.94*cos(rot),.47,.94*sin(rot))
		var twig=w.shape(pivot,"t","pine",Vector3.UP*(7.54+j*.224)+branch*.58,Vector3(.082,1.51,.082))
		twig.quaternion=Quaternion(Vector3.UP,branch.normalized())
	w.shape(pivot,"bough","needle",Vector3.UP*6.86,Vector3(.8,.33,.8))
	for y in [1.73,5.21]:
		var radius:float=.789-y*.0464
		for stripe in [-.12,.12]:
			w.shape(pivot,"t","dim",Vector3.UP*(y+stripe),Vector3(radius,.083,radius))
	var burst:Node3D=w.group(w,w.trail(d))
	for j in 31:
		w.shape(burst,"b","pine" if j%3 else "brass",Vector3.ZERO,Vector3(.04,.04,.19))
	splinters.append(burst)

func draw(age:float):
	for item in signals:
		var lit:bool=phase in [CHARGING,ROUNDING] and item[0]==trap and item[1]==blocked_side
		item[2].light_energy=8.7+sin(age*31.) if lit else 0.
	for i in fallen.size():
		var delta:float=age-starts[i] if starts[i]!=-1. else 0.
		var impact:=delta-FALL
		var s:=1. if i%2==0 else -1.
		var angle:=pow(clampf(delta/FALL,0.,1.),2.)*PI*.5
		if impact>0:angle-=.089*absf(sin(impact*14.))*exp(-impact*4.)
		fallen[i].rotation.z=s*angle
		var burst:Node3D=splinters[i]
		burst.visible=impact>=0 and impact<1.38
		if not burst.visible:continue
		for j in burst.get_child_count():
			var chip:Node3D=burst.get_child(j)
			var life:=maxf(.0,impact-fmod(j*.092,.145))
			var h:=.27+(2.2+fmod(j*.891,4.1))*life-6.64*life*life
			chip.position=Vector3(sin(j*2.39)*(2.97+life),h,cos(j*1.87)*life*3.3)
			chip.rotation=Vector3(life*12.,float(j)+life*4.6,j*life)
