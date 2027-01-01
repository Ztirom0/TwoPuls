extends RefCounted

# Steer and look separately. No writes to positions, heading or simulation state.
const WEST:=[Vector2(0,7),Vector2(-16,17),Vector2(-16,42),Vector2(-15,49),Vector2(-6,50),Vector2(-5,71),Vector2(13.9,74)]
const EAST:=[Vector2(0,7),Vector2(16,18),Vector2(18,43),Vector2(18,66),Vector2(14.5,73)]
const CHANNEL:=[Vector2(14.5,89),Vector2(14.5,102)]
const RACE:=[Vector2(14.5,120),Vector2(12,129),Vector2(-14,131),Vector2(-15,159),Vector2(-12,166),Vector2(13,169),Vector2(14,183),Vector2(12,202),Vector2(1,207),Vector2(0,226)]
var east:=false
var reckless:=false
var votes:=0
var index:=0
var delay:=.1
var entered:=false
var stagger:=.064
var starboard:=-1.
var _age:=-1.

func pull_ring(g):
	g._press(0,2)
	g._press(1,2)
	votes+=1

func tick(g,dt:float):
	if g.curtain>0 or g.screen!="play":return
	var w=g.world
	if g.age<_age:
		index=0
		delay=.1
		entered=false
		starboard=-1.
	_age=g.age
	delay-=dt
	if w.phase in [w.Phase.MOOR,w.Phase.FLOOD]:
		g.movement=Vector2.ZERO
		g._hold(0,false)
		g._hold(1,false)
		if w.phase==w.Phase.FLOOD:
			g.pitch=lerpf(g.pitch,-.03,.12)
			g.yaw=lerp_angle(g.yaw,.63*sin(w.clock*.68),.086)
			return
		var aim:Vector3=w.BELL-g.pos-Vector3.UP*g.eye_height
		g.pitch=atan2(aim.y,Vector2(aim.x,aim.z).length())
		g.yaw=atan2(-aim.x,-aim.z)-w.heading
		if w.target(g)==130:pull_ring(g)
		return
	var route:Array=(EAST if east else WEST)+CHANNEL
	if w.phase>=w.Phase.RELEASE:
		if not entered:
			entered=true
			index=0
			delay=0.
		route=RACE
	var p:=Vector2(g.pos.x,-g.pos.z)
	if index<route.size()-1 and p.distance_to(route[index])<2.1:index+=1
	var d:Vector2=route[index]-p
	var diff:=angle_difference(w.heading+w.spin*.29+w.rudder*.071,atan2(-d.x,d.y))
	g.movement=Vector2(clampf(-diff*2.7,-1.,1.),-.68).limit_length()
	if absf(diff)>1.12:g.movement.y=.68
	g.yaw=lerp_angle(g.yaw,.16*sin(g.age*.94),.19)
	g.pitch=-.11
	var low:=false
	for a in w.PIPES:
		if absf(g.pos.z-a[1])<2.65 and absf(g.pos.x-a[0])<a[2]*.5+1.:low=true
	g._hold(0,low)
	g._hold(1,low)
	var quiet:bool=not reckless and w.warning>0. and w.warning<w.RED_END
	if delay<=0. and not quiet and absf(diff)<1.02 and w.target(g)==10 and w.strokes.x<=0.:
		g._press(0,1)
		delay=.895
		starboard=stagger
	if starboard>=0.:
		starboard-=dt
		if starboard<=.0:
			g._press(1,2)
			votes+=1
			starboard=-1.
