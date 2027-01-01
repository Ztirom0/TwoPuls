extends "res://scripts/scenery.gd"

var gate:=0
var speed:=0.
var resource:=0.
var last_hand:=0
var choice:=0
var impact:=0.
var pulse:=0.
var noise:=0.
var cue:=0
var platform:=0
var air_time:=0.
var lost:=false
var gap_index:=-1
var gone:=0.
var marker:=-1
var cart_shift:=0.
var alarm:=0.
var running:=0.
var sky_flash:=0.
var hunting:=false
var stalk_distance:=0.

func state()->Array:
	return [gate,speed,resource,last_hand,choice,impact,pulse,noise,cue,platform,cart_shift,alarm,running,sky_flash]

func read_state(p:Array):
	gate=clampi(int(p[0]),0,gates.size())
	speed=p[1]
	resource=p[2]
	last_hand=int(p[3])
	choice=int(p[4])
	impact=p[5]
	pulse=p[6]
	noise=p[7]
	cue=int(p[8])
	platform=clampi(int(p[9]),0,maxi(0,platforms.size()-1))
	cart_shift=p[10]
	alarm=p[11]
	running=p[12]
	sky_flash=p[13]

func begin(g,spawn:float):
	g.safe=false
	g.active=false
	gate=0
	platform=0
	speed=0.
	resource=100. if kind==Trip.DIVE else 0.
	noise=0.
	alarm=0.
	pulse=0.
	cue=0
	last_hand=0
	choice=0
	marker=-1
	impact=0.
	air_time=0.
	gone=0.
	hunting=false
	stalk_distance=0.
	if bottle:bottle.visible=false
	lost=false
	gap_index=-1
	running=0.
	sky_flash=0.
	cart_shift=0.
	g.pos=trail(spawn)
	while gate<gates.size() and gates[gate][0]<spawn+1.:gate+=1
	if kind==Trip.BRIDGE:
		while platform<platforms.size()-1 and platforms[platform][1]<spawn:platform+=1
		g.pos.x=platforms[platform][3].position.x
	if spawn>0.:
		while cue<4 and [.19,.4,.64,.85][cue]*length_m<spawn:cue+=1
	g.desired_pos=g.pos

func can_jump()->bool:
	return kind not in [Trip.BOAT,Trip.DIVE,Trip.TRAIN]

func target(g)->int:
	if kind==Trip.BOAT:return 10
	if kind==Trip.COLD:return 11
	if gate>=gates.size():return 0
	var h:Array=gates[gate]
	var dist:float=h[0]+g.pos.z
	if h[1]=="rail" and dist<22.:return 12+gate
	if h[1]=="bait" and dist<17.:return 12+gate
	return 0

func act(g,hand:int):
	if kind==Trip.BOAT:
		if pulse>.36:return
		if last_hand!=hand:
			speed=minf(pace,speed+1.86)
			last_hand=hand
			resource=minf(100.,resource+25.)
		else:
			speed=maxf(.63,speed-.62)
		cart_shift+=.95 if hand==1 else -.95
		pulse=.62
		g._event(35)
	elif kind==Trip.COLD:
		if hand==1 and resource>6.:
			resource=0.
			pulse=.74
			g._event(36)
	elif gate<gates.size():
		var h:Array=gates[gate]
		if h[1]=="rail":
			choice=hand
			g._event(33)
		elif h[1]=="bait" and hand==1:
			var point:=trail(h[0],3.16*h[2])+Vector3.UP*1.12
			if choice==1:return
			if g._looking(point,1.52):
				choice=1
				if hunting:stalk_distance+=6.
				g._event(37)
			else:
				noise+=27.
				g._event(38)

func _hit(g,amount:int):
	if impact>0 or g.vitality<=0:return
	impact=1.35
	g._damage(amount)
	if g.vitality>0:g._event(32)

func _pass(g,d:float):
	var h:Array=gates[gate]
	var signum:int=h[2]
	var x:float=g.pos.x-road(h[0])
	var correct:=true
	match h[1]:
		"low","sub":correct=g.sliding
		"beam":correct=g.jumps>0. and g.jumps<.81
		"glass":
			if x*signum<.55 and g.jumps<=0:
				noise+=52.
				g._event(38)
				correct=false
		"block":correct=x*signum>.48
		"rail":
			correct=choice==(1 if signum<0 else 2)
			cart_shift=signum*1.57 if correct else signum*-1.57
		"brake":correct=speed<pace*.57
		"bait":correct=choice==1
		"listen":correct=g.sliding and g.movement.length()<.24
	if not correct and h[1]!="glass":
		_hit(g,17 if h[1]!="bait" else 24)
		speed*=.43
		g.stumble=.51
	if h[1]=="block" and not correct:g.pos.x=road(d)+signum*.96
	if h[1]=="low" or h[1]=="sub":air_time=.42
	if h[1]=="beam":air_time=.22
	if h[1]=="bait":
		if not correct:
			g.active=true
			g.scare=.54
			g._event(31)
		else:alarm=0.
	if correct and h[1] in ["rail","brake"]:g._event(34)
	choice=0
	marker=-1
	gate+=1

func _ambience(g,d:float,dt:float):
	if cue<4 and d>[.19,.4,.64,.85][cue]*length_m:
		cue+=1
		if (deck+cue)%4==0:
			sky_flash=1.08
			g._event(30)
		elif (deck+cue)%4==2:
			running=3.82
			g._event(39)
		elif kind!=Trip.BRIDGE and cue==3:
			g.scare=.67
			g._event(31)
		else:g._event(29)
	if g.checkpoints and d-g.checkpoint_m>length_m*.29 and not g.falling and not g.jumps>0:
		var mark:=maxf(0.,d-3.)
		if kind==Trip.BRIDGE:mark=platforms[platform][0]+2.
		if mark>g.checkpoint_m:
			g.checkpoint_m=mark
			g._event(23)
	if kind==Trip.STORE:
		noise=clampf(noise+dt*((3.05 if second else 2.75) if not g.sliding and g.walk_rate>1. else -14.),0.,110.)
		if noise>=100.:
			noise=0.
			alarm=3.8
			g._event(39)
		if alarm>.1 and g.sliding and g.walk_rate<.25:
			alarm=maxf(.0,alarm-2.8*dt)
		if alarm>0 and alarm<.12 and not g.sliding:
			_hit(g,23)
			alarm=0.
	var pursuit:bool=(kind==Trip.COLD and d>length_m*.68 and d<length_m*.9) or (kind==Trip.YARD and second and d>length_m*.37 and d<length_m*.68)
	if pursuit and not hunting:
		hunting=true
		stalk_distance=16.
		g.scare=.59
		g._event(31)
	if pursuit and g.scare<=0:
		var md:float=-g.monster.z if g.active and g.spacing>0 and -g.monster.z<d else d-stalk_distance
		if stalk_distance>g.spacing+3.:md=d-stalk_distance
		md+=dt*(pace*[.64,.77,.85][g.difficulty]+maxf(0.,stalk_distance-14.)*.34)
		stalk_distance=d-md
		g.spacing=stalk_distance
		g.steps=pace
		g.active=true
		g.monster=trail(md)
		g.threat=clampf(1.-g.spacing/17.,0.,1.)
		if g.spacing<1.3:
			_hit(g,28)
			stalk_distance=16.
			g.monster=trail(d-16.)
			g.scare=.51
			g._event(31)
		return
	if pursuit:
		g.active=true
		g.spacing=16.
		g.monster=trail(d-16.)
		return
	var glimpse:bool=running>0 or alarm>0 or g.scare>0
	g.active=glimpse
	g.threat=clampf(maxf(alarm*.23,noise*.007),0.,1.)
	if glimpse:
		var ahead:float=7.6 if alarm<=0. else 2.+alarm*3.1
		var cross:float=clampf(2.-running,-1.7,1.7)*2.65
		g.monster=trail(d+ahead,cross)
		g.spacing=ahead
		g.steps=2.2
	else:g.steps=0.

func _bridge(g,dir:Vector3,dt:float):
	var h:Array=platforms[platform]
	if h[4] and g.jumps<=0 and not g.falling:
		g.pos.x+=1.08*(sin(h[0]+g.age*1.18)-sin(h[0]+(g.age-dt)*1.18))
	if g.falling:
		g.fall_speed+=16.5*dt
		g.pos.y-=g.fall_speed*dt
		var shallow:=gap_index>=0 and gap_index%3==0
		if shallow and g.pos.y<=-3.68:
			g.pos.y=-3.68
			if not lost:
				lost=true
				g._damage(27,true)
				g._event(32)
			gone+=dt
			if gone>.86 and g.vitality>0:
				g.falling=false
				g.fall_speed=0.
				g.pos=Vector3(h[3].position.x,0,-h[1]+3.4)
				g._event(41)
		elif g.pos.y<=-10.:
			g._damage(100,true)
		return
	var next:Vector3=g.pos+dir*pace*dt
	next.z=clampf(next.z,-length_m+1.,2.)
	var travel:float=-next.z
	var next_id:=platform
	if platform+1<platforms.size() and travel>=platforms[platform+1][0]-.13:next_id+=1
	if platform>0 and travel<platforms[platform-1][1]+.13:next_id-=1
	var plank:Array=platforms[next_id]
	var offset:float=next.x-plank[3].position.x
	var on_deck:bool=absf(offset)<plank[2]+.14 and travel>=plank[0]-.13 and travel<=plank[1]+.13
	g.pos=next
	if on_deck:platform=next_id
	if not on_deck and g.jumps<=0:
		g.falling=true
		g.fall_speed=0.
		lost=false
		gone=0.
		gap_index=platform if travel>h[1] and absf(offset)<h[2] else -1
		g._event(40)

func move_loads(time:float):
	for h in platforms:
		if h[4]:h[3].position.x=road((h[0]+h[1])*.5)+1.08*sin(h[0]+time*1.18)

func advance(g,dt:float):
	g._update_slide()
	var old:Vector3=g.pos
	var dir:=Basis(Vector3.UP,g.yaw)*Vector3(g.movement.x,0,g.movement.y)
	var prev:float=-g.pos.z
	impact=maxf(0.,impact-dt)
	pulse=maxf(0.,pulse-dt)
	air_time=maxf(0.,air_time-dt)
	alarm=maxf(0.,alarm-dt)
	running=maxf(0.,running-dt)
	sky_flash=maxf(0.,sky_flash-dt)
	g.jumps=maxf(0.,g.jumps-dt)
	var u:float=1.-g.jumps/g.Course.DURATION
	var air:float=4.*g.Course.HEIGHT*u*(1.-u)
	var height:float=.67 if g.sliding else 1.57+air
	var rate:=pace*(.62 if g.sliding else 1.)
	if g.stumble>0:rate*=.31
	if kind==Trip.BRIDGE:
		move_loads(g.age)
		_bridge(g,dir,dt)
	else:
		var dx:float=dir.x*rate*dt
		var dz:float=-dir.z*rate*dt
		if kind==Trip.TRAIN:
			speed=move_toward(speed,pace*maxf(0.,-g.movement.y),dt*pace*(1.74 if g.movement.y>0 else .58))
			cart_shift=move_toward(cart_shift,0.,dt*1.54)
			dz=speed*dt
		elif kind==Trip.BOAT:
			speed=maxf(0.,speed-dt*.42)
			resource=maxf(0.,resource-dt*7.)
			cart_shift=move_toward(cart_shift,0.,dt*1.52)
			var flow:float=(1.61 if second else .96)*sin(prev*.17+g.age*.21)
			dx=(dir.x*3.45+flow+cart_shift)*dt
			dz=dt*clampf(speed*(1.+clampf(-dir.z,-1.,1.)*.24),0.,pace)
			height+=.034*sin(g.age*2.83)
		elif kind==Trip.DIVE:
			height=.04 if g.sliding else .98
			var pocket:=prev<8. or prev>length_m-10.
			for i in range(maxi(0,gate-1),mini(gate+1,gates.size())):
				if gates[i][1]=="air" and absf(gates[i][0]-prev)<3.74:pocket=true
			if not pocket:height=minf(height,.32)
			resource=clampf(resource+dt*(64. if pocket and not g.sliding else -4.25),0.,100.)
			if resource==0:_hit(g,9)
			dz=-dir.z*pace*dt
			dx=dt*(dir.x*pace+(.47 if second else .22)*sin(prev*.2))
		elif kind==Trip.COLD:
			resource=minf(100.,resource+dt*(6.85 if second else 5.2))
			if resource>=100.:_hit(g,6)
		var d:=clampf(prev+dz,0.,length_m-1.)
		var x:float=clampf(g.pos.x+dx,road(d)-3.4,road(d)+3.4)
		if kind==Trip.TRAIN:x=road(d)+cart_shift
		g.pos=Vector3(x,0.,-d)
		if gate<gates.size():
			var h:Array=gates[gate]
			var dist:float=h[0]-d
			if dist<pace*2.96 and marker!=gate:
				marker=gate
				if h[1]=="listen":
					alarm=3.7
					g._event(39)
				if h[1]=="bait":running=3.66
			if dist<=.48:
				if h[1]=="listen" and alarm>0:
					g.pos.z=-h[0]+.51
				elif h[1]=="listen":
					gate+=1
					marker=-1
				elif h[1]=="block" and kind not in [Trip.BOAT,Trip.DIVE] and (x-road(h[0]))*h[2]<.54:
					g.pos.z=-h[0]+.55
				elif h[1] in ["low","sub","beam"] and kind not in [Trip.TRAIN,Trip.BOAT] and ((h[1]=="beam" and air<.37) or (h[1]!="beam" and not g.sliding)):
					g.pos.z=-h[0]+.53
				else:_pass(g,d)
	if air_time>0 and gate>0:
		match gates[gate-1][1]:
			"low":height=.67
			"sub":height=.04
			"beam":height=maxf(height,1.96)
	if g.screen!="play":return
	g.walk_rate=old.distance_to(g.pos)/maxf(.001,dt) if kind not in [Trip.TRAIN,Trip.BOAT,Trip.DIVE] else 0.
	g.strider+=g.walk_rate*dt*1.82
	g.eye_height=lerpf(g.eye_height,height,1.-exp(-dt*20.))
	_ambience(g,-g.pos.z,dt)
	if -g.pos.z>=length_m-1.6 and not g.falling and g.screen=="play":
		g.vitality=mini(100,g.vitality+15)
		g.curtain=.001
		g._event(11)

func throw_bottle(g):
	if kind!=Trip.YARD or gate>=gates.size():return
	var h:Array=gates[gate]
	bottle_from=g.pos+Vector3.UP*1.52+g._aim()*.68
	bottle_to=trail(h[0],3.16*h[2])+Vector3.UP*1.12
	bottle_clock=g.age
	bottle.visible=true

func display(g):
	if kind==Trip.BRIDGE:move_loads(g.age)
	if kind==Trip.YARD and bottle.visible:
		var u:float=clampf((g.age-bottle_clock)/.54,0.,1.)
		bottle.position=bottle_from.lerp(bottle_to,u)+Vector3.UP*4.6*u*(1.-u)
		bottle.rotation.x=u*9.3
		if u>=1.:
			bottle.visible=false
			g.sound("knock",-4.,1.43,bottle_to)
	if kind==Trip.BOAT:
		for i in 2:
			var k:float=.62-pulse if i==last_hand-1 else .62
			var stroke:=sin(k/.62*PI)
			oars[i].rotation=Vector3(-.69+1.23*stroke,0,(.88-.22*stroke)*(-1 if i==0 else 1))
	if kind==Trip.BOAT and pulse>0:
		var hand=g.actors.hands[last_hand-1]
		hand.position.y-=.11*sin(pulse/.62*PI)
	if kind==Trip.COLD and pulse>0:
		var hand=g.actors.hands[0]
		hand.position+=Vector3(.32,.23,.04)*sin(pulse/.74*PI)
	if kind==Trip.DIVE:
		var underwater:bool=g.eye_height<.71
		env.fog_density=.087 if underwater else .035
		env.fog_light_color=Color("166477") if underwater else Color("273e47")
	if kind==Trip.TRAIN and g.ambient.playing:g.ambient.pitch_scale=.64+.5*speed/pace
	if sky_flash>0:g.lamp.light_energy=.24 if sky_flash<.92 else 7.8

func overlay(ui,g):
	var text:=""
	var value:=-1.
	var c:Color=ui.ICE
	var warn:=""
	var hint:=""
	if g.active and hunting and g.threat>0.:
		ui.txt(45,161,"ABSTAND   %02d M"%roundi(g.spacing),17,ui.ORANGE,true)
	match kind:
		Trip.BRIDGE:
			if g.falling:text="STURZ"
		Trip.COLD:
			text="EIS"
			value=resource
		Trip.DIVE:
			text="LUFT"
			value=resource
			if value<24:c=ui.ORANGE
		Trip.BOAT:
			text="FAHRT   %.1f m/s"%speed
			value=speed/pace*100.
			if g.age<9. or speed<.6:hint="PADDEL   /   LINKS UND RECHTS ABWECHSELN"
		Trip.STORE:
			text="LÄRM"
			value=noise
			if alarm>0:warn="ER LAUSCHT"
		Trip.TRAIN:
			text="BAHN   %d km/h"%roundi(speed*3.6)
			value=100.*speed/pace
		Trip.YARD:
			text="FLASCHE   /   BEREIT"
	if gate<gates.size() and gates[gate][0]+g.pos.z<pace*3.4:
		var h:Array=gates[gate]
		match h[1]:
			"rail":hint="WEICHE   /   "+["OFFEN","LINKS","RECHTS"][choice]
			"brake":hint="KURVE   /   UNTER 13 km/h"
			"bait":hint="FASS ANVISIEREN   /   LINKS WERFEN" if choice==0 else ""
	if text!="":ui.txt(45,123,text,17,c,true)
	if value>=0:
		ui.rect(45,133,173,4,ui.DARK)
		ui.rect(45,133,1.73*value,4,c)
	if g.story_time<=0 and g.scare<=0 and (hint!="" or warn!=""):
		ui.rect(470,502,500,40,ui.DARK)
		ui.txt(720,530,warn if warn!="" else hint,21,ui.ORANGE if warn!="" else ui.PAPER,true,1)
