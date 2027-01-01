extends SceneTree
# Move, turn and vote at 60 simulation steps per second. No stage skips,
# health resets, position edits or invulnerability.
var g
var timer:=0.
var previous:=-1
var next_click:=0.
var travel:=0.
var last:=0.
var votes:=0
var drivers:={
	1:preload("res://tests/intake_driver.gd").new(),
	5:preload("res://tests/manhunt_driver.gd").new(),
	6:preload("res://tests/darkroom_driver.gd").new(),
	7:preload("res://tests/pump_driver.gd").new(),
	8:preload("res://tests/cold_driver.gd").new()
}

func _initialize():call_deferred("go")

func aim(point:Vector3):
	var v:Vector3=point-g.pos-Vector3.UP*g.eye_height
	g.yaw=atan2(-v.x,-v.z)
	g.pitch=atan2(v.y,Vector2(v.x,v.z).length())

func act(vote:int,interval:=.29):
	if not vote or timer<next_click:return
	g._press(0,vote)
	g._press(1,vote)
	next_click=timer+interval
	votes+=1

func hold(on:bool):
	g._hold(0,on)
	g._hold(1,on)

func expedition():
	var w=g.world
	var d:float=-g.pos.z
	var t=g.Trip
	var distance:=3.7
	var goal:Vector3=w.trail(d+distance)
	var crouch:=false
	g.movement=Vector2.UP
	if w.kind==t.BRIDGE:
		var h:Array=w.platforms[w.platform]
		var ahead:float=h[1]-d
		goal=Vector3(h[3].position.x,0,-d-2.)
		if w.platform+1<w.platforms.size() and ahead<1.78:
			var n:Array=w.platforms[w.platform+1]
			goal=Vector3(n[3].position.x,0,-n[0]-1.6)
			if ahead<=.62 and ahead>=-.04 and g.jumps<=0:act(3)
	elif w.kind==t.BOAT:
		act(2 if w.last_hand==1 else 1,1.19)
	elif w.kind==t.COLD and w.resource>58.:act(1)
	if w.kind==t.STORE and w.noise>38.:crouch=true
	if w.gate<w.gates.size():
		var h:Array=w.gates[w.gate]
		var near:float=h[0]-d
		match h[1]:
			"glass","block":
				if near<10.:goal=w.trail(h[0],h[2]*2.05)+Vector3.FORWARD*.93
			"low","sub":
				if near<3.6:crouch=true
			"beam":
				if near<1.9 and g.jumps<=0:act(3)
			"rail":
				if near<16. and w.choice==0:act(1 if h[2]<0 else 2)
			"brake":
				if near<5.2 and w.speed>w.pace*.45:g.movement=Vector2.DOWN
				elif near<5.2:g.movement=Vector2.UP*.42
			"bait":
				if near<13. and w.choice==0:
					aim(w.trail(h[0],3.16*h[2])+Vector3.UP*1.12)
					act(1)
			"listen":
				if w.alarm>.1:
					crouch=true
					g.movement=Vector2.ZERO
	aim(goal+Vector3.UP*1.39)
	hold(crouch)

func classic():
	g.hurdle=g.Course.upcoming(g.deck,-g.pos.z)
	var d:float=-g.pos.z
	g.movement=Vector2.UP
	aim(g.goal())
	if g.deck==0:
		var hunt=g.world.hunt
		for i in hunt.FORKS.size():
			var start:float=hunt.FORKS[i]
			if d<start-5. or d>=start+hunt.LENGTH:continue
			var turn:bool=i==hunt.trap and hunt.phase==hunt.CHARGING
			var side:=1 if i==0 else -1
			if i==hunt.trap and hunt.phase!=hunt.BEHIND and not turn:side=-hunt.blocked_side
			var target:=d+(-3.9 if turn else 3.9)
			var off:float=side*hunt.split(target)
			if turn and d<start+6.:off=-side*.81
			aim(g.world.trail(target,off)+Vector3.UP*1.46)
	var h:Array=g.hurdle
	var crouch:bool=g.ducked or g.climb>0
	if not h.is_empty() and h[1] in ["duck","duct"] and h[0]-d<3.7:crouch=true
	if g.deck<4:
		for hh in g.Course.HAZARDS[g.deck]:
			if hh[1]=="duck" and absf(hh[0]-d)<1.17:crouch=true
	hold(crouch)
	if g.safe:
		if g._focus() in [1,3]:
			g.movement=Vector2.ZERO
			act(1 if g.deck==1 else 2)
	elif g.armed:
		g.movement=Vector2.ZERO
		if g.health>0 and g.recoil<=0 and g.pump<=0:act(1 if g.loaded else 2)
	elif g._focus()==2:act(2)
	elif not h.is_empty() and h[1]=="jump" and h[0]-d<2.99 and g.jumps<=0:act(3)

func go():
	g=load("res://main.tscn").instantiate()
	if not g.has_method("command"):
		printerr("Game script not loaded. Check project import errors.")
		g.free()
		quit(1)
		return
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.command("shared")
	while timer<3300 and g.screen=="play":
		if previous!=g.deck:
			previous=g.deck
			print("Entering ",g.level_title()," at ",roundi(timer),"s  HP ",g.vitality)
			next_click=timer+.65
			last=timer
			travel=-g.pos.z
			await process_frame
		if -g.pos.z>travel+1.:
			travel=-g.pos.z
			last=timer
		if timer-last>(260. if g.room else 15.):break
		if g.room:
			drivers[g.deck].tick(g,1./60.)
		else:
			g.sprint_held=g.deck<4 or (g.expedition and g.world.kind in [g.Trip.YARD,g.Trip.COLD])
			if g.expedition:expedition()
			else:classic()
		g._simulate(1./60.)
		timer+=1./60.
	print("Result ",g.screen," ",roundi(timer),"s, matches ",g.matches," position ",g.pos," jumps ",g.jumps," hp ",g.vitality," hold ",g.holds," climb ",g.climb," next ",g.hurdle)
	if g.expedition:print("platform ",g.world.platform,"  gate ",g.world.gate," resource ",g.world.resource)
	quit(0 if g.screen=="won" and g.health==0 and timer>=1800 else 1)
