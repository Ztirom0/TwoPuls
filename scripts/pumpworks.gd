extends "res://scripts/pump_hall.gd"

# A pilot turns the hull and the lookout turns their head relative to it.
# All timing, currents, collisions, noise and pursuit run only on the host.
enum Phase { INTAKE, MOOR, FLOOD, RELEASE, PURSUIT }
const BELL:=Vector3(15.16,1.155,-102.69)
const CROSSINGS:=[-14.,-41.,-71.]
const RED_START:=1.4
const RED_END:=4.85
const BOW:=1.58
const SIDE:=.79
const TOP:=4.68
const STROKE:=.76
var heading:=0.
var desired_heading:=0.
var fin_side:=1.
var strike_side:=1.
var rudder:=0.
var speed:=0.
var last_hand:=0
var strokes:=Vector2.ZERO
var spin:=0.
var drift:=0.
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
	for y in [.236,.473]:
		shape(bell,"t","lead",Vector3(0,y,0),Vector3(.107,.043,.107))
		shape(bell,"t","brass",Vector3(0,y+.021,0),Vector3(.094,.012,.094))
	for j in 17:
		var theta:=(j-8.)*.071
		var point:=Vector3(.168*sin(theta),-.168*cos(theta),0.)
		shape(bell,"t","strap" if j%3 else "tread",point,Vector3(.046,.014,.046),Vector3(0.,0.,PI*.5+theta))
	for j in 7:
		var point:=Vector3(.049*cos(j*TAU/7.),.354,.049*sin(j*TAU/7.))
		shape(bell,"t","steel",point,Vector3(.007,.231,.007))
	shape(bell,"b","green",Vector3(0,.82,0),Vector3(.68,.24,.09))
	label(Vector3(0,.82,.06),"FLUTEN",.098,SALT,bell)

func begin(g,spawn:float):
	var skip:=spawn>0.
	phase=Phase.RELEASE if skip else Phase.INTAKE
	clock=0.
	heading=0.
	desired_heading=0.
	fin_side=1.
	strike_side=1.
	rudder=0.
	speed=0.
	last_hand=0
	strokes=Vector2.ZERO
	spin=0.
	drift=0.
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
	return [phase,clock,heading,rudder,speed,last_hand,strokes.x,warning,int(caught),impact,buoy,wake,fin.x,fin.z,keel,tilt,strokes.y,spin,drift]

func read_state(p:Array):
	phase=int(p[0])
	clock=p[1]
	desired_heading=p[2]
	rudder=p[3]
	speed=p[4]
	last_hand=int(p[5])
	strokes=Vector2(p[6],p[16])
	spin=p[17]
	drift=p[18]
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
	if phase==Phase.FLOOD:return 0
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

# Player identity fixes the side. The two strokes can overlap, be offset,
# or be completely out of phase. A recovering blade only blocks its own seat.
func row(g,id:int)->bool:
	if id not in [0,1] or phase in [Phase.MOOR,Phase.FLOOD] or strokes[id]>0.:return false
	strokes[id]=STROKE
	last_hand=id+1
	speed=minf(TOP,speed+.96)
	# Port acceleration turns the bow to starboard (negative Godot yaw).
	spin+=-1.66 if id==0 else 1.66
	g._event(61+id)
	if red_alert and not caught:
		caught=true
		strike_side=1. if (fin-g.pos).dot(Vector3.RIGHT.rotated(Vector3.UP,heading))>=0. else -1.
		warning=minf(warning,RED_END-1.12)
		impact=1.03
		g._event(63)
	return true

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
	if p.z> -3.49 and p.z<=6.36 and absf(p.x)>4.29:return false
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
	# Resolve angular and lateral momentum in the hull's moving frame. The
	# helm changes heading but cannot cancel a one-sided stroke instantly.
	var braking:bool=g.movement.y>.21
	var trim:float=clampf(-g.movement.y,0.,1.)
	rudder=move_toward(rudder,-g.movement.x*1.56,dt*7.48)
	var drag:=4.6 if braking else 1.79
	var decay:=exp(-dt*drag)
	var turn:=rudder*dt+spin*(1.-decay)/drag
	spin*=decay
	var before:=heading
	heading=wrapf(heading+turn,-PI,PI)
	if not _can_move(g.pos,true):
		heading=before
		spin*=.65
		turn=0.
	var old_speed:=speed
	speed=speed*cos(turn)-drift*sin(turn)
	drift=(drift*cos(turn)+old_speed*sin(turn))*exp(-dt*(6.6 if braking else 3.78))
	if braking:
		speed=move_toward(speed,-1.12,dt*(5.48 if speed>0. else 1.27))
	else:
		var resistance:=.31+.12*absf(speed)+.042*speed*speed
		speed=move_toward(speed,0.,dt*(resistance if speed>0. else 1.77))
	var current:=Vector3.ZERO
	if g.pos.z< -9. and g.pos.z> -82.:
		current=Vector3(.44*sin(g.pos.z*.19+g.age*.21),0,-.238)
	elif g.pos.z< -119. and g.pos.z> -214.:
		current=Vector3(.43*sin(g.pos.z*.17),0,-.36)
	var v:=Vector3(drift,0.,-speed*(1.+trim*.082)).rotated(Vector3.UP,heading)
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
		drift*=.28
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
		# The jaws hit the gunwale, never the space inside the boat.
		var reach:=smoothstep(.0,.68,1.-impact)*(1.-smoothstep(.82,1.,1.-impact))
		var lunge:Vector3=g.pos+Vector3(2.36*strike_side,0.,-1.11).rotated(Vector3.UP,heading)
		var aim:Vector3=fin-g.pos
		aim=aim.lerp(lunge-g.pos,reach)
		fin=g.pos+aim.normalized()*maxf(2.59,aim.length())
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
	spin=0.
	drift=0.
	strokes=Vector2.ZERO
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
	strokes.x=maxf(0.,strokes.x-dt)
	strokes.y=maxf(0.,strokes.y-dt)
	if phase in [Phase.MOOR,Phase.FLOOD]:
		g.ducked=false
		_flood(g,dt)
	else:_steer(g,dt)
	g.pos.y=_depth(g.pos)
	g.eye_height=move_toward(g.eye_height,.895 if g.ducked else 1.26,dt*4.6)
	var port:=sin(PI*strokes.x/STROKE)
	var starboard:=sin(PI*strokes.y/STROKE)
	keel=.026*sin(g.age*2.87)+.019*sin(g.age*1.79)+.018*(port+starboard)
	tilt=.019*sin(g.age*1.72)-(rudder+spin)*speed*.006+.036*(port-starboard)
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
		var u:=1.-strokes[i]/STROKE
		var pull:=sin(u*PI)
		var dip:=smoothstep(.055,.277,u)*(1.-smoothstep(.635,.887,u))
		var sweep:=.077+.49*sin(TAU*u)
		paddles[i].rotation=Vector3(.0,s*sweep,-s*(.205+.306*dip+.062*pull))
		blades[i].rotation.x=-s*(.06+1.14*dip)
		var waterline:Vector3=paddles[i].global_transform*Vector3(1.48*s,0.,0.)
		splashes[i].emitting=waterline.y<g.pos.y+.09 and dip>.25
		splashes[i].position=Vector3(waterline.x,g.pos.y+.037,waterline.z)
		var glove=g.actors.hands[i]
		var grip:Transform3D=paddles[i].global_transform
		grip.origin=grip*Vector3(-.442*s,0.,0.)
		grip.basis=grip.basis.rotated(grip.basis.x,.096-.163*pull)
		elbows[i].position.z=clampf(craft.to_local(grip.origin).z+.601,-.21,.171)
		elbows[i].position.x=(.269+.062*pull)*s
		elbows[i].position.y=.659+.081*dip
		if i==1 and phase==Phase.FLOOD and clock<.97:
			var reach:=smoothstep(.0,.32,clock)*(1.-smoothstep(.61,.97,clock))
			var tug:=smoothstep(.29,.54,clock)
			var hook:=Transform3D(Basis.from_euler(Vector3(.21,-.84,-.083)),BELL-Vector3.UP*(.154+.212*tug))
			grip=grip.interpolate_with(hook,reach)
			elbows[i].position=elbows[i].position.lerp(Vector3(.369,.831,-.16),reach)

		glove.grip_oar(grip,elbows[i].global_position)
	water.position.y=buoy*LIFT
	for spray in streams:
		spray.emitting=phase==Phase.FLOOD and clock>1.12 and clock<7.7
		spray.position.y=buoy*LIFT+.05
	airlock[0].position.y=8.4*(1. if phase==Phase.INTAKE else 1.-smoothstep(.0,.98,clock) if phase==Phase.MOOR else 0.)
	airlock[1].position.y=8.34*(1. if phase>=Phase.RELEASE else smoothstep(7.98,10.,clock) if phase==Phase.FLOOD else 0.)
	bell.visible=phase<=Phase.FLOOD and buoy<.3
	bell.position.y=BELL.y+(-.212*smoothstep(.29,.54,clock)+1.4*smoothstep(.65,1.57,clock) if phase==Phase.FLOOD else 0.)
	var reveal:=clock if phase==Phase.FLOOD else 0.
	watcher.visible=reveal>2.6 and reveal<7.1
	watcher.position.y=2.61+smoothstep(2.6,4.6,reveal)*.56-smoothstep(5.47,6.51,reveal)*2.71
	mask.rotation.z=.38-.68*smoothstep(4.54,4.89,reveal)
	mask.rotation.x=.33-.52*smoothstep(3.9,5.1,reveal)
	mask.position.z=.044+.11*smoothstep(4.29,4.65,reveal)
	watcher.position.x=18.74-.051*sin(27.*reveal)*smoothstep(4.5,4.7,reveal)
	window_glow.light_energy=1.6+.58*sin(22.*reveal) if watcher.visible else .2
	beacon.visible=phase==Phase.FLOOD
	beacon.rotation.y=g.age*4.6
	gate_lamp.material_override=paint.aqua if phase>=Phase.RELEASE else paint.alarm
	ghost.visible=phase==Phase.INTAKE and wake>.02
	if ghost.visible:
		var lunge:=sin(clampf(impact,0.,1.)*PI)
		ghost.position=fin+Vector3.UP*(-.69+wake*.75+.053*sin(g.age*7.)+.57*lunge)
		var lateral:float=(fin-g.pos).dot(Vector3.RIGHT.rotated(Vector3.UP,heading))
		if g.mode=="guest" and warning<1. and absf(lateral)>.1:fin_side=signf(lateral)
		var crossing_dir:=heading-fin_side*PI*.5
		var face:Vector3=g.pos-fin
		var bite:=smoothstep(.0,.49,1.-impact)*(1.-smoothstep(.82,1.,1.-impact))
		ghost.rotation.y=lerp_angle(crossing_dir+fin_side*.32,atan2(face.x,face.z),bite)+.14*sin(g.age*5.)
		_swim(g.age,impact)
	foam_light.position=fin+Vector3.UP*.62
	foam_light.light_energy=2.14*wake
	var light_level:=.56+.44*sin(g.age*12.)
	var lit_now:=1. if red_alert else (.44*light_level if warning>0. and warning<RED_START else 0.)
	alarm_lamp.light_energy=(2.+1.72*light_level)*lit_now
	for lens in red_lenses:lens.material_override=paint.alarm if lit_now>.19 else paint.rubber
	port_lamp.material_override=paint.alarm if red_alert else paint.aqua if strokes.x<.01 else paint.rubber
	starboard_lamp.material_override=paint.alarm if red_alert else paint.aqua if strokes.y<.01 else paint.rubber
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
	if phase in [Phase.MOOR,Phase.FLOOD] or g.holds!=0 or g.pact.state!=0:return
	var intro:bool=g.age<6.2 and phase==Phase.INTAKE
	if intro:
		var helm:="WASD"
		var brake:="S"
		var controls:=["Linksklick / LB","Rechtsklick / RB"]
		if g.mode=="local":
			controls={"shared":["Q","Rechtsklick"],"twins":["Q","E"],"pad":["LB","Rechtsklick"],"pads":["LB","RB"]}[g.layout]
			if g.layout in ["shared","twins"]:
				helm="Pfeile"
				brake="↓"
			elif g.layout=="pads":
				helm="Stick"
				brake="↓"
		ui._prompt("P2     "+helm+"   Lenken     ·     "+brake+"   Bremsen",653)
		for i in 2:
			var x:=587+266*i
			ui.rect(x-125,686,250,42,Color(.005,.012,.014,.78))
			ui.txt(x,713,"P%d   %s   Rudern"%[i+1,controls[i]],19,ui.ORANGE if i==0 else ui.ICE,true,1)
	# Twin recovery strips mirror the lamps on the bow. Stay quiet in red.
	for i in 2:
		var side:=float(i*2-1)
		var x:=720.+side*14.
		var w:=123. if intro else 58.
		var color:=Color(DANGER if red_alert else GREEN,.87 if strokes[i]>.0 or red_alert else .46)
		ui.line(x,745,x+side*w,745,Color(.005,.012,.014,.86),5.)
		ui.line(x,745,x+side*w*(1.-strokes[i]/STROKE),745,color,3.)
