extends "res://scripts/pump_hall.gd"

# A pilot turns the hull and the lookout turns their head relative to it.
# All timing, currents, collisions, noise and pursuit run only on the host.
enum Phase { INTAKE, MOOR, FLOOD, RELEASE, PURSUIT }
const BELL:=Vector3(15.16,1.155,-102.69)
const CROSSINGS:=[-14.,-41.,-71.]
const RED_START:=1.4
const RED_END:=4.85
const BOW:=1.16
const SIDE:=.79
const TOP:=3.95
const STROKE:=.76
var heading:=0.
var desired_heading:=0.
var fin_side:=1.
var rudder:=0.
var speed:=0.
var last_hand:=0
var stroke:=0.
var phase:=Phase.INTAKE
var clock:=0.
var crossing:=0
var warning:=0.
var caught:=false
var impact:=0.
var buoy:=0.
var wake:=0.
var fin:=Vector3.ZERO
var bell:Node3D
var red_alert:=false
var trail_points:Array[Vector3]=[]
var lead:=0.
var obstruction:=0.
var keel:=0.
var tilt:=0.

func _ready():
	super._ready()
	bell=group(self,BELL,-.84)
	shape(bell,"t","brass",Vector3(0,5.,0),Vector3(.034,9.76,.034))
	shape(bell,"ring","brass",Vector3.ZERO,Vector3(.38,.48,.38),Vector3(PI/2,0,0))
	shape(bell,"t","aqua",Vector3(0,.35,0),Vector3(.075,.24,.075))
	shape(bell,"b","green",Vector3(0,.82,0),Vector3(.68,.24,.09))
	label(Vector3(0,.82,.06),"FLUTEN",.098,SALT,bell)

func begin(g,spawn:float):
	var skip:=spawn>0.
	phase=Phase.RELEASE if skip else Phase.INTAKE
	clock=0.
	heading=0.
	desired_heading=0.
	fin_side=1.
	rudder=0.
	speed=0.
	last_hand=0
	stroke=0.
	crossing=0
	warning=0.
	red_alert=false
	caught=false
	impact=0.
	buoy=1. if skip else 0.
	wake=0.
	fin=Vector3.ZERO
	obstruction=0.
	lead=0.
	keel=0.
	tilt=0.
	trail_points.clear()
	g.pos=Vector3(14.5,LIFT,-102.) if skip else Vector3(0,0.,.44)
	g.yaw=0.
	g.pitch=-.095
	g.eye_height=1.26
	g.steps=0.
	g.safe=true
	g.active=false
	g.threat=0.
	g.monster=g.pos+Vector3.BACK*14.
	g.desired_pos=g.pos
	g.desired_monster=g.monster
	g.story_time=0.
	display(g)

func state()->Array:
	return [phase,clock,heading,rudder,speed,last_hand,stroke,warning,int(caught),impact,buoy,wake,fin.x,fin.z,keel,tilt]

func read_state(p:Array):
	phase=int(p[0])
	clock=p[1]
	desired_heading=p[2]
	rudder=p[3]
	speed=p[4]
	last_hand=int(p[5])
	stroke=p[6]
	warning=p[7]
	caught=bool(p[8])
	impact=p[9]
	buoy=p[10]
	wake=p[11]
	fin=Vector3(p[12],0.,p[13])
	keel=p[14]
	tilt=p[15]
	red_alert=warning>=RED_START and warning<RED_END

func target(g)->int:
	if phase==Phase.MOOR:
		if clock>1. and g.pos.distance_to(BELL)<1.86 and g._looking(BELL,.36):return 130
		return 0
	if phase==Phase.FLOOD or stroke>.32:return 0
	return 10

func hand(_g)->int:return 2

func prompt(_g)->String:return "Schleuse fluten"

func act(g,key:int):
	if phase==Phase.MOOR:
		if key!=2:
			g._event(1)
			return
		phase=Phase.FLOOD
		clock=0.
		g._event(64)
		return
	if phase==Phase.FLOOD or stroke>.32:return
	var alternate:=key!=last_hand
	stroke=STROKE
	last_hand=key
	speed=minf(TOP,speed+1.66) if alternate else maxf(.53,speed-.67)
	rudder=clampf(rudder+(1. if key==2 else -1.)*(.06 if alternate else .38),-1.6,1.6)
	g._event(61 if key==1 else 62)
	if red_alert and not caught:
		caught=true
		warning=minf(warning,RED_END-1.12)
		impact=1.03
		g._event(63)

func _depth(pos:Vector3)->float:
	if pos.z>INLET:return 0.
	if pos.z<OUTLET:return LIFT
	return LIFT*buoy

func _clearance(p:Vector3)->bool:
	for a in PIPES:
		if absf(p.x-a[0])<a[2]*.5+.25 and absf(p.z-a[1])<.84:return false
	return true

func _fits(p:Vector3)->bool:
	if p.x< -22.69 or p.x>22.69 or p.z>6.36:return false
	if p.z> -3.49 and p.z<=6.36 and absf(p.x)>1.35:return false
	if p.z<INLET+.8 and p.z>OUTLET-.8:
		if p.x<10.35 or p.x>18.65:return false
	if phase>=Phase.RELEASE and p.z>INLET-1.9:return false
	for a in WALLS:
		if absf(p.x-a[0])<a[2]*.5+SIDE and absf(p.z-a[1])<a[3]*.5+SIDE:return false
	return true

func _can_move(p:Vector3,low:bool)->bool:
	var v:=Vector3.FORWARD.rotated(Vector3.UP,heading)
	return _fits(p) and _fits(p+v*BOW) and _fits(p-v*.62) and (low or _clearance(p))

func _steer(g,dt:float):
	var before:=heading
	rudder=move_toward(rudder,-g.movement.x*1.63,dt*6.66)
	heading=wrapf(heading+rudder*dt,-PI,PI)
	if not _can_move(g.pos,true):heading=before
	var braking:bool=g.movement.y>.21
	if braking:
		speed=move_toward(speed,-1.34,dt*3.15)
	else:
		speed=move_toward(speed,0.,dt*(.49 if speed>0 else 2.8))
	var current:=Vector3.ZERO
	if g.pos.z< -9. and g.pos.z> -82.:
		current=Vector3(.44*sin(g.pos.z*.19+g.age*.21),0,-.238)
	elif g.pos.z< -119. and g.pos.z> -214.:
		current=Vector3(.43*sin(g.pos.z*.17),0,-.36)
	var v:=Vector3.FORWARD.rotated(Vector3.UP,heading)*speed*(1.09 if g.movement.y< -.3 else 1.)
	var delta:Vector3=(v+current)*dt
	var trapped:=not _clearance(g.pos)
	if trapped and not g.sliding:
		g.ducked=true
		return
	var blocked:=false
	for a in [0,2]:
		var next:Vector3=g.pos
		next[a]+=delta[a]
		if _can_move(next,g.sliding or trapped):
			g.pos=next
		elif absf(delta[a])>dt*1.52:blocked=true
	if blocked and obstruction<=0:
		obstruction=1.25
		g._event(66)
		speed*=.33
	g.ducked=g.sliding or not _clearance(g.pos)

func _lurker(g,dt:float):
	if warning<=0.:
		if crossing>=CROSSINGS.size() or g.pos.z>CROSSINGS[crossing]:return
		crossing+=1
		fin_side=1. if g.pos.x<=0. else -1.
		warning=.001
		caught=false
		g._event(67)
	warning+=dt
	var sweep:=lerpf(6.,-5.,smoothstep(.0,RED_END+.3,warning))
	fin=g.pos+Vector3(fin_side*sweep,0,-3.9).rotated(Vector3.UP,heading)
	var lit_now:=warning>=RED_START and warning<RED_END
	if lit_now and not red_alert:g._event(63)
	red_alert=lit_now
	wake=smoothstep(.03,1.,warning)*(1.-smoothstep(RED_END,RED_END+.84,warning))
	g.threat=.31*wake
	if impact>0:
		impact-=dt
		fin=fin.lerp(g.pos,smoothstep(.0,1.,1.-impact))
		g.threat=.61
		if impact<=0.:
			g._event(68)
			g.monster=g.pos-Vector3.FORWARD.rotated(Vector3.UP,heading)
			speed*=.31
			g._damage([17,26,38][g.difficulty])
			if g.screen!="play":return
	if warning>RED_END+.85:
		warning=0.
		red_alert=false
		caught=false
		wake=0.
		g.threat=0.

func _dock(g):
	phase=Phase.MOOR
	clock=0.
	g.safe=true
	g.threat=0.
	g.pact.clear()
	red_alert=false
	caught=false
	impact=0.
	warning=0.
	wake=0.
	speed=0.
	rudder=0.
	g._event(66)

func _flood(g,dt:float):
	heading=rotate_toward(heading,0.,dt*1.94)
	g.pos=g.pos.move_toward(Vector3(14.5,LIFT*buoy,-102.1),dt*2.85)
	if phase==Phase.MOOR:
		if clock>=1.54 and clock-dt<1.54:g._event(69)
		return
	if clock>=4.67 and clock-dt<4.67:g._event(70)
	if clock>=1.12 and clock-dt<1.12:g._event(65)
	buoy=smoothstep(.84,7.92,clock)
	if clock>=7.96 and clock-dt<7.96:g._event(64)
	if clock>=10.1:
		phase=Phase.RELEASE
		clock=0.
		if g.checkpoints:
			g.checkpoint_m=1.
			g._event(23)

func _hunt(g,dt:float):
	if not g.active:
		phase=Phase.PURSUIT
		clock=0.
		g.active=true
		g.safe=false
		g._event(63)
		# Enter from the same channel as the crew, then follow their actual
		# wake. A corner cannot pull the pursuer through solid machinery.
		lead=14.5
		trail_points.clear()
		trail_points.append(g.pos)
		g.monster=Vector3(g.pos.x,LIFT,g.pos.z+lead)
		g.spacing=lead
	if trail_points.is_empty():trail_points.append(g.pos)
	var mark:Vector3=trail_points.back()
	var travelled:float=g.pos.distance_to(mark)
	if travelled>.19:
		lead+=travelled
		trail_points.append(g.pos)
	var chase:float=[2.45,3.04,3.51][g.difficulty]+clampf((lead-14.5)*.51,0.,2.55)
	var step:=minf(chase*dt,lead)
	lead-=step
	# At emergence the head is still under water.
	var level:=LIFT-1.63+.24*sin(g.age*4.)+.24*smoothstep(.0,1.9,clock)
	var at:=Vector3(g.monster.x,LIFT,g.monster.z)
	while step>0. and not trail_points.is_empty():
		var length:=at.distance_to(trail_points.front())
		at=at.move_toward(trail_points.front(),step)
		step-=length
		if step>=0.:trail_points.pop_front()
	g.monster=Vector3(at.x,level,at.z)
	g.steps=0.
	g.spacing=lead
	g.threat=clampf(.23+1.-lead/15.,.26,1.)
	wake=1.
	fin=at
	if lead<=1.37 or (clock>2. and g.pos.distance_to(at)<1.07):
		g.monster.y=LIFT
		if g.mode=="host":g._snapshot(true)
		g._end("kill")

func advance(g,dt:float):
	clock+=dt
	obstruction=maxf(0.,obstruction-dt)
	stroke=maxf(0.,stroke-dt)
	if phase in [Phase.MOOR,Phase.FLOOD]:
		g.ducked=false
		_flood(g,dt)
	else:_steer(g,dt)
	g.pos.y=_depth(g.pos)
	g.eye_height=move_toward(g.eye_height,.895 if g.ducked else 1.26,dt*4.6)
	keel=.03*sin(g.age*2.87)+.024*sin(g.age*1.79)+.035*sin(stroke*4.13)
	tilt=.023*sin(g.age*1.72)-rudder*speed*.006+(1 if last_hand==1 else -1)*.031*sin(stroke*4.13)
	g.walk_rate=0.
	if phase==Phase.INTAKE:
		_lurker(g,dt)
		if g.screen=="play" and g.pos.z< -98.:_dock(g)
	elif phase==Phase.PURSUIT or (phase==Phase.RELEASE and g.pos.z< -147.):
		_hunt(g,dt)
		if g.screen=="play" and g.pos.z< -222.:
			g.vitality=mini(100,g.vitality+15)
			g.curtain=.001
			g._event(11)

func display(g):
	craft.position=g.pos+Vector3.UP*keel
	craft.rotation=Vector3(.014*sin(g.age*1.83),heading,tilt)
	for i in 2:
		var s:=float(2*i-1)
		var u:=1.-stroke/STROKE if last_hand==i+1 else 1.
		var pull:=sin(u*PI)
		paddles[i].rotation=Vector3(.0,s*(.16+.44*sin(TAU*u)), -s*(.23+.324*pull))
		var glove=g.actors.hands[i]
		var grip:Transform3D=paddles[i].global_transform
		grip.origin=grip*Vector3(-.442*s,0.,0.)
		elbows[i].position.z=clampf(craft.to_local(grip.origin).z+.56,-.27,.086)
		if i==1 and phase==Phase.FLOOD and clock<.97:
			var reach:=smoothstep(.0,.32,clock)*(1.-smoothstep(.61,.97,clock))
			var tug:=smoothstep(.29,.54,clock)
			var hook:=Transform3D(Basis.from_euler(Vector3(.29,-.73,-.31)),BELL-Vector3.UP*(.122+.212*tug))
			grip=grip.interpolate_with(hook,reach)
			elbows[i].position=elbows[i].position.lerp(Vector3(.369,.831,-.16),reach)
		else:
			elbows[i].position.x=.269*s
			elbows[i].position.y=.652
		glove.grip_oar(grip,elbows[i].global_position)
	water.position.y=buoy*LIFT
	airlock[0].position.y=8.4*(1. if phase==Phase.INTAKE else 1.-smoothstep(.0,.98,clock) if phase==Phase.MOOR else 0.)
	airlock[1].position.y=8.34*(1. if phase>=Phase.RELEASE else smoothstep(7.98,10.,clock) if phase==Phase.FLOOD else 0.)
	bell.visible=phase<=Phase.FLOOD and buoy<.3
	bell.position.y=BELL.y+(-.212*smoothstep(.29,.54,clock)+1.4*smoothstep(.65,1.57,clock) if phase==Phase.FLOOD else 0.)
	var reveal:=clock if phase==Phase.FLOOD else 0.
	watcher.visible=reveal>2.6 and reveal<7.1
	watcher.position.y=2.61+smoothstep(2.6,4.6,reveal)*.56-smoothstep(5.47,6.51,reveal)*2.71
	mask.rotation.z=.38-.68*smoothstep(4.54,4.89,reveal)
	window_glow.light_energy=1.6+.58*sin(22.*reveal) if watcher.visible else .2
	beacon.visible=phase==Phase.FLOOD
	beacon.rotation.y=g.age*4.6
	gate_lamp.material_override=paint.aqua if phase>=Phase.RELEASE else paint.alarm
	ghost.visible=phase==Phase.INTAKE and wake>.02
	ghost.position=fin-Vector3.UP*(.46-wake*.334)
	ghost.rotation.y=heading+PI*.5
	foam_light.position=fin+Vector3.UP*.62
	foam_light.light_energy=2.14*wake
	var light_level:=.56+.44*sin(g.age*12.)
	var lit_now:=1. if red_alert else (.44*light_level if warning>0. and warning<RED_START else 0.)
	alarm_lamp.light_energy=(2.+1.72*light_level)*lit_now
	for lens in red_lenses:lens.material_override=paint.alarm if lit_now>.19 else paint.rubber
	port_lamp.material_override=paint.alarm if red_alert else paint.aqua if last_hand!=1 else paint.rubber
	starboard_lamp.material_override=paint.alarm if red_alert else paint.aqua if last_hand!=2 else paint.rubber
	gauge.rotation.z=lerpf(1.1,-1.1,clampf(speed/TOP,0.,1.))
	basin.set_shader_parameter("time_s",g.age)
	basin.set_shader_parameter("hull",Vector2(g.pos.x,g.pos.z))
	basin.set_shader_parameter("source",Vector2(fin.x,fin.z))
	basin.set_shader_parameter("heading",Vector2(-sin(heading),-cos(heading)))
	basin.set_shader_parameter("stride",maxf(0.,speed/TOP))
	basin.set_shader_parameter("wake",wake)
	basin.set_shader_parameter("flood",sin(PI*buoy))
	basin.set_shader_parameter("alarm",lit_now)

func overlay(ui,g):
	if g.age<4.2 and phase==Phase.INTAKE:
		var keys:="A / D   Steuern     ·     L / R   Paddeln"
		if g.mode=="local":
			var helm:="Stick" if g.layout in ["pad","pads"] else "A / D"
			keys=helm+"   Steuern     ·     "+g.local_key(1)+"  /  "+g.local_key(2)+"   Paddeln"
		ui._prompt(keys,111)
