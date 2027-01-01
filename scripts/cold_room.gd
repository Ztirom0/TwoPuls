extends "res://scripts/cold_hall.gd"

enum Phase { ENTRY, STORE, LOCK, RUN }
const CUT:=9.6
const PERIOD:=14.4
const REFUGE:=121.
const MOTOR=preload("res://assets/foley/compressor.wav")
var phase:=Phase.ENTRY
var cycle:=0.
var release:=-1.
var resource:=0.
var wipe:=0.
var seal:=0.
var fall:=0.
var pursuit:=false
var warned:=false
var alert:=0.
var hidden:=0.
var trail_points:Array[Vector3]=[]
var lead:=0.
var compressor:=AudioStreamPlayer.new()

func _ready():
	super._ready()
	add_child(compressor)
	compressor.stream=MOTOR
	compressor.volume_db=-9.

func begin(g,spawn:float):
	var skip:=spawn>=REFUGE
	phase=Phase.LOCK if skip else Phase.ENTRY
	cycle=0.
	rail_time=12. if skip else 0.
	release=4. if skip else -1.
	resource=0.
	wipe=0.
	seal=1. if skip else 0.
	fall=0.
	pursuit=false
	warned=skip
	alert=0.
	hidden=0.
	trail_points.clear()
	lead=0.
	g.pos=Vector3(0,0,-REFUGE) if skip else Vector3(0,0,1.7)
	g.yaw=0. if skip else .34
	g.pitch=-.042
	g.steps=0.
	g.active=false
	g.safe=true
	g.threat=0.
	g.monster=g.pos+Vector3.BACK*14.
	g.desired_pos=g.pos
	g.desired_monster=g.monster
	g.story_time=0.
	compressor.stop()
	display(g)

func state()->Array:
	return [phase,cycle,release,resource,wipe,seal,fall,int(pursuit),alert,rail_time]

func read_state(p:Array):
	phase=int(p[0])
	cycle=p[1]
	release=p[2]
	resource=p[3]
	wipe=p[4]
	seal=p[5]
	fall=p[6]
	pursuit=bool(p[7])
	alert=p[8]
	rail_time=p[9]

func target(g)->int:
	if release<0. and g.pos.z> -50.2 and g.pos.distance_to(BRAKE)<3.35 and g._looking(BRAKE,.74):return 140
	if resource>10. and wipe<=0.:return 11
	return 0

func prompt(_g)->String:return "Bremse lösen"
func hand(_g)->int:return 2

func act(g,key:int):
	if target(g)==140:
		if key!=2:
			g._event(1)
			return
		release=0.
		g._event(72)
	elif key==1 and resource>10. and wipe<=0.:
		wipe=.81
		g._event(75)

func _clear(p:Vector3,low:bool,height:float)->bool:
	if absf(p.x)>13.34 or p.z>3.41 or p.z< -236.:return false
	if phase>=Phase.LOCK and p.z> -106.:return false
	if seal>0. and p.z> -115.8:return false
	if phase==Phase.RUN and fall<1.37 and p.z> -130.:return false
	if release<3.2 and absf(p.z+52.)<1.81:return false
	for rect in solids:
		if rect.grow(.33).has_point(Vector2(p.x,p.z)):return false
	for bar in BARS:
		if absf(p.z+bar[0])<.51:
			if bar[3]==1 and height<.68:return false
			if bar[3]==0 and not low:return false
	return true

func _walk(g,dt:float):
	var old:Vector3=g.pos
	g.jumps=maxf(0.,g.jumps-dt)
	var u:float=1.-g.jumps/g.Course.DURATION
	var air:float=4.*g.Course.HEIGHT*u*(1.-u)
	var rushing:=phase==Phase.RUN
	var rate:=5.42 if rushing else 3.06
	if g.sprinting:rate=7.51 if rushing else 5.61
	if g.sliding:rate=4.64 if rushing else 1.77
	var delta:=Vector3(g.movement.x,0.,g.movement.y).rotated(Vector3.UP,g.yaw).limit_length()*rate*dt
	# Split long frames so a diagonal cannot slip through a rack corner.
	var parts:=maxi(1,ceili(delta.length()/.16))
	for i in parts:
		var nx:Vector3=g.pos+Vector3.RIGHT*delta.x/parts
		if _clear(nx,g.sliding,air):g.pos=nx
		var nz:Vector3=g.pos+Vector3.BACK*delta.z/parts
		if _clear(nz,g.sliding,air):g.pos=nz
		elif absf(delta.z)>.001:
			# A dropped slide or a short jump must leave room for another try.
			for bar in BARS:
				if absf(g.pos.z+bar[0])<.51:
					g.pos.z=-bar[0]+.54*signf(g.pos.z+bar[0]+.001)
	g.eye_height=lerpf(g.eye_height,.68 if g.sliding else 1.57+air,1.-exp(-dt*23.))
	g.walk_rate=minf(rate,g.pos.distance_to(old)/maxf(.001,dt))
	g._stride(dt)

# Both movement and the pursuer follow the same bends. Keep the unconsumed
# part of the track in metres, so the gap does not depend on frame rate.
func _trail(g,dt:float):
	if trail_points.is_empty():
		trail_points.append(g.pos)
		g.monster=g.pos
	var length:float=trail_points.back().distance_to(g.pos)
	if length>.115:
		lead+=length
		trail_points.append(g.pos)
	var gap:=12.5 if phase>=Phase.LOCK else 9.7
	var speed:=0.
	if g.active:
		var base:float=[3.78,4.18,4.7][g.difficulty]
		speed=clampf(base+(lead-5.)*.17,base,8.35) if pursuit else 8.67
		if not pursuit and hidden>0.:speed=3.12
	var consume:=speed*dt if g.active else maxf(0.,lead-gap)
	while consume>0. and trail_points.size()>1:
		var seg:float=g.monster.distance_to(trail_points[1])
		var step:=minf(seg,consume)
		g.monster=g.monster.move_toward(trail_points[1],step)
		lead=maxf(0.,lead-step)
		consume-=step
		if seg>step+.00001:break
		trail_points.pop_front()
	g.steps=speed
	g.spacing=lead
	g.threat=clampf(1.-lead/15.,.26,1.) if g.active else .16*alert
	if g.active and (lead<=1.05 or g.monster.distance_to(g.pos)<.89):g._end("kill")

func _listen(g,dt:float):
	var moving:bool=(g.walk_rate>.28 and not g.sliding) or g.jumps>0.
	if cycle>=CUT and moving:
		alert+=dt*(1.55 if g.sprinting else 1.)
		if not g.active and alert>.34:
			g.active=true
			g._event(73)
	else:alert=move_toward(alert,0.,dt*1.7)
	if g.active:
		hidden=0. if moving and cycle>=CUT else hidden+dt
		if hidden>1.17:
			g.active=false
			hidden=0.
			alert=0.

func advance(g,dt:float):
	_walk(g,dt)
	var d:float=-g.pos.z
	if release>=0.:release=minf(4.,release+dt)
	if wipe>0.:
		wipe=maxf(0.,wipe-dt)
		resource=maxf(0.,resource-dt*126.)
	if phase==Phase.ENTRY and d>=10.:
		phase=Phase.STORE
		g.safe=false
		g._event(71)
	if phase==Phase.STORE:
		if rail_time<4.7 and rail_time+dt>=4.7:g._event(76)
		rail_time=minf(12.,rail_time+dt)
		cycle=fposmod(cycle+dt,PERIOD)
		resource=minf(84.,resource+dt*1.56)
		if resource>45. and not warned:
			warned=true
			g._notice("L  ·  Visier wischen")
		_listen(g,dt)
		if d>=106.:
			phase=Phase.LOCK
			g.safe=true
			g.active=false
			alert=0.
	if phase==Phase.LOCK:
		resource=move_toward(resource,0.,dt*24.)
		if d>118. or seal>0.:seal=minf(1.,seal+dt*1.32)
		if d>=REFUGE and g.checkpoints and g.checkpoint_m<REFUGE:
			g.checkpoint_m=REFUGE
			g._event(23)
		if d>132.:
			phase=Phase.RUN
			g.active=true
			g.safe=false
			pursuit=true
			g._event(74)
	if pursuit:
		if fall<1.13 and fall+dt>=1.13:g._event(77)
		fall=minf(2.,fall+dt)
		if d>=233.:
			g.vitality=mini(100,g.vitality+15)
			g.safe=true
			g.active=false
			g._event(11)
			g.curtain=.001
			return
	_trail(g,dt)

func display(g):
	var slide:=smoothstep(.0,3.2,release)
	cabinet.position.x=4.5-9.*slide
	brake.rotation.x=1.63*smoothstep(0.,.39,release)
	verge.emission=AMBER if release<0. else SAFE
	ice_seal.position.y=3.71*(1.-seal*seal)
	var closed:=minf(1.,fall*2.39)
	var torn:=smoothstep(1.13,1.51,fall)
	drop.position.y=3.71*(1.-closed*closed)+3.43*torn
	drop.rotation.z=.123*torn
	shutter.position.y=3.71*smoothstep(213.,224.,-g.pos.z)
	alarm=pursuit
	motor=1.
	if phase==Phase.STORE:
		if cycle>=CUT:motor=0.
		elif cycle>CUT-1.6:motor=.52+.28*sin(cycle*14.)
	if wipe>0.:
		var k:=sin(PI*wipe/.81)
		g.actors.hands[0].position+=Vector3(.34,.24,.055)*k
		g.actors.hands[0].rotation.z-=1.1*k

func mix_audio(g,playing:bool):
	if g.automated:return
	if not playing or phase!=Phase.STORE or cycle>=CUT:
		if compressor.playing:compressor.stop()
	elif not compressor.playing or absf(compressor.get_playback_position()-cycle)>.35:
		compressor.play(minf(cycle,MOTOR.get_length()-.01))

func overlay(_ui,_g):pass
