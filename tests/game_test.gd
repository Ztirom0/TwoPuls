extends SceneTree

var errors:=0
var checks:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func key(g,code:int,down:=true):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=down
	g._input(e)

func _initialize(): call_deferred("run")
func run():
	var c=preload("res://scripts/consensus.gd").new()
	for first in [0,1]:
		for hand in [1,2]:
			for delay in [0,500,1000,1100,1101]:
				c.clear()
				check(c.press(first,hand,1,100)==0,"single")
				check(c.press(first,hand,1,110)==0,"duplicate")
				check(c.press(1-first,hand,1,100+delay)==(hand if delay<=1100 else 0),"window "+str(delay))
				c.clear()
				c.press(first,hand,0,100)
				check(c.press(1-first,3-hand,0,100+delay)==0,"different")
				if delay<=1100: check(c.state==c.Result.CONFLICT,"feedback")
	for id in [0,1]:
		c.clear()
		c.press(id,1,3,100,480)
		c.press(id,2,3,370,480)
		check(c.votes[id]==2 and c.deadline==580 and c.state==1,"replace a pending mouse choice")
		check(c.press(1-id,2,3,561)==2,"corrected mouse vote matches")
		c.clear()
		c.press(id,1,2,100)
		c.press(id,2,2,430)
		check(c.press(1-id,1,2,600)==0 and c.state==3,"replacement cancels opposite vote")
	c.clear()
	c.press(0,1,0,1)
	check(c.press(1,1,2,400)==0 and c.state==c.Result.MOVED,"focus")
	c.clear()
	c.press(0,2,0,1)
	c.update(1102)
	check(c.state==c.Result.TIMEOUT,"timeout")
	for ms in [480,750,1100]:
		for t in range(ms-8,ms+9):
			c.clear()
			c.press(0,1,1,0,ms)
			check(c.press(1,1,1,t,ms)==(1 if t<=ms else 0),"window %d, lag %d" % [ms,t])
	var g=load("res://main.tscn").instantiate()
	if not g.has_method("command"):
		printerr("Game script not loaded. Check project import errors.")
		g.free()
		quit(1)
		return
	root.add_child(g)
	await process_frame
	g.set_process(false)
	check(not g.checkpoints,"no checkpoints by default")
	g.command("shared")
	check(g.deck==0 and g.screen=="play","forest start")
	key(g,KEY_SPACE)
	key(g,KEY_ENTER)
	check(g.jumps==0 and g.pact.state==0,"no early jump")
	key(g,KEY_SHIFT)
	key(g,KEY_CTRL)
	check(not g.sliding,"no early slide")
	key(g,KEY_SHIFT,false)
	key(g,KEY_CTRL,false)
	g.pos=g.world.trail(14.)
	g._simulate(.02)
	check(g.tutorial==1,"first jump taught")
	key(g,KEY_SPACE)
	key(g,KEY_SPACE)
	check(g.jumps==0,"two jump presses from same role")
	key(g,KEY_ENTER)
	check(g.jumps>0,"joint space jump")
	g.pos=g.world.trail(27.)
	g._simulate(.02)
	check(g.tutorial==0,"jump prompt removed")
	g.pos=g.world.trail(51.)
	g._simulate(.02)
	check(g.tutorial==2,"first slide taught")
	g.pos=g.world.trail(64.)
	for j in 35:g._simulate(.03)
	check(g.tutorial==0,"slide prompt removed")
	key(g,KEY_SHIFT)
	for i in 45:g._simulate(.034)
	check(g.holds==1 and not g.sliding,"one shift never slides")
	key(g,KEY_CTRL)
	check(g.holds==3 and g.sliding,"second shift starts immediately")
	for i in 60:g._simulate(.034)
	check(g.sliding,"unlimited joint hold")
	key(g,KEY_SHIFT,false)
	check(not g.sliding and g.holds==2,"release first")
	key(g,KEY_SHIFT)
	key(g,KEY_CTRL,false)
	check(not g.sliding and g.holds==1,"release second")
	g._press(0,1)
	g._press(1,2)
	check(g.pact.state==3 and g.jumps==0 and not g.sliding,"mismatch does nothing")
	g._pause(true)
	check(g.screen=="pause" and g.pact.state==0 and g.holds==0,"pause")
	g._pause(false)
	g._launch(1)
	for i in 900:g._simulate(.033)
	check(g.safe and not g.active and g.screen=="play","safe during exploration")
	check(g.room and g.packet_size==61,"intake state sync")
	g._press(0,3)
	g._press(1,3)
	check(g.jumps==0,"quiet exploration")
	g._launch(3)
	g.pos=Vector3(-5.,0,10.)
	g.yaw=PI/2
	check(g._focus()==7,"flare position")
	g._press(0,1)
	g._press(1,1)
	check(g.flare,"flare picked up")
	g.pos=Vector3(5.,0,10.)
	g.yaw=-PI/2
	g._press(0,1)
	g._press(1,2)
	check(g.safe and not g.active,"conflict at breaker")
	g._press(0,2)
	g._press(1,2)
	check(not g.safe and g.active,"lever starts chase")
	var hp:int=g.vitality
	check(g.scare>0 and g._focus()==0,"scripted shock has no prompt")
	g._press(0,1)
	g._press(1,1)
	for i in 50:g._simulate(.017)
	check(g.vitality==hp and g.scare==0,"shock is harmless")
	g.stun=0.
	g.monster=g.pos+Vector3.BACK*3.1
	g._chase(.01)
	check(not g.flare and g.stun>0. and g.screen=="play","flare consumed")
	g.stun=0.
	g.flare=true
	g.monster=g.pos+Vector3.BACK*.73
	g._chase(.01)
	g._press(0,1)
	g._press(1,1)
	check(g.screen=="kill" and g.pact.state==0,"no defense on capture")
	g._end("dead")
	g.command("continue")
	check(g.deck==0 and g.retries==1,"full restart")
	g.command("home")
	g.command("local")
	g.command("toggle")
	g.command("shared")
	check(g.checkpoints,"opt in")
	g._launch(2)
	g.pos=g.world.trail(14.)
	g.hurdle=g.Course.HAZARDS[2][0]
	g._hold(0,true)
	g._hold(1,true)
	for j in 900:g._simulate(.033)
	check(g.safe and g.ducked and not g.active and g.screen=="play","first hatch locks safely")
	g._hold(1,false)
	g.movement=Vector2.UP
	var still:Vector3=g.pos
	g._simulate(.03)
	check(g.pos.is_equal_approx(still) and not g.sliding,"release stops tunnel")
	g.movement=Vector2.ZERO
	g.pos=g.world.trail(43.6)
	g._simulate(.016)
	check(not g.safe and g.active and g.spacing>15,"chase resumes after duct")
	g.pos=g.world.trail(76.5)
	g._simulate(.016)
	var saved_m:float=g.checkpoint_m
	g._end("dead")
	g.command("continue")
	check(g.deck==2 and saved_m>0. and absf(g.pos.z+saved_m)<.02,"checkpoint restart")
	g._launch(0)
	check(g.pos.z>75.,"quiet approach")
	for i in 480:g._simulate(.033)
	check(not g.active and g.screen=="play","no timer chase in intro")
	g.movement=Vector2.UP
	g._simulate(.033)
	var normal:float=g.walk_rate
	g.sprint_held=true
	g._simulate(.033)
	check(g.sprinting and g.stamina<1. and g.walk_rate>normal*1.2,"sprint")
	for i in 170:g._simulate(.033)
	check(g.winded and not g.sprinting,"exhaustion")
	g.sprint_held=false
	g.movement=Vector2.ZERO
	for i in 340:g._simulate(.033)
	check(not g.winded and g.stamina==1. and not g.active,"regeneration")
	g._scare(.55)
	g._press(0,1)
	g._press(1,1)
	check(g.scare>0 and g.pact.state==0,"cannot skip scare")
	for i in 40:g._simulate(.016)
	check(g.vitality==100 and g.screen=="play","scripted scare causes no damage")
	g.pos=g.world.trail(-51.)
	g._simulate(.017)
	check(g.moment==2 and g.landing==0,"bridge noise without sighting")
	g.yaw=PI
	g._simulate(.017)
	check(g.moment==2.5 and g.landing>0. and not g.active,"glance back triggers apparition")
	for j in 100:g._simulate(.017)
	check(g.landing==0 and g.vitality==100 and not g.active,"no repeated scare for looking back")
	g._launch(0)
	g.pos=g.world.trail(24.)
	g.movement=Vector2.UP
	for j in 35:g._move(.016)
	check(g.pos.z> -25. and g.stumble+g.feedback_cd>0,"log collision")
	g._press(0,3)
	g._press(1,3)
	for j in 50:
		g._simulate(.016)
	check(g.pos.z< -25.,"jump over log")
	# Simulate steering both possible entries, braking and turning back from
	# the charge, including a small human delay before the reversal.
	for trap in 2:
		for side in [-1,1]:
			g._launch(0,68. if trap==0 else 160.)
			var hunt=g.world.hunt
			hunt.trap=trap
			var start:float=hunt.FORKS[trap]
			g.movement=Vector2.UP
			g.sprint_held=true
			var reacted:=false
			var switched:=false
			var taken:=false
			var delay:=.38
			var lowest:=100.
			for frame in 1300:
				if g.screen!="play":break
				var d:float=-g.pos.z
				if d>=start+hunt.LENGTH:break
				var target_side:int=side
				var dist:=3.6
				if hunt.phase==hunt.CHARGING:
					reacted=true
					delay-=.016
					if delay<=0:dist=-3.6
				elif hunt.phase in [hunt.ROUNDING,hunt.ESCAPED]:
					switched=true
					target_side=-side
					if d>=start+15. and d<start+26.:taken=(g.pos.x-g.world.road(d))*side< -2.6
				var offset:float=target_side*hunt.split(d+dist)
				var goal:Vector3=g.world.trail(d+dist,offset)-g.pos
				g.yaw=atan2(-goal.x,-goal.z)
				g._simulate(.016)
				lowest=minf(lowest,g.spacing)
			check(reacted and switched and taken and hunt.phase==hunt.ESCAPED and g.screen=="play" and -g.pos.z>=start+hunt.LENGTH and lowest>1.05,"reversal %d / %d"%[trap,side])
	g._launch(0,68.)
	g.world.hunt.trap=0
	g.pos=g.world.trail(93.2,4.7)
	g._simulate(.016)
	check(g.monster.z<g.pos.z and g.world.hunt.phase==g.world.hunt.CHARGING,"front attack")
	for frame in 330:
		if g.screen=="play":g._simulate(.016)
	check(g.screen=="kill","front capture if players freeze")
	g._launch(0)
	g.pos=g.world.trail(9.)
	g._simulate(.016)
	var hunt=g.world.hunt
	check(hunt.starts[0]>0. and hunt.starts[1]==-1.,"first trunk triggers alone")
	hunt.draw(g.age+.9)
	var slope:float=hunt.fallen[0].rotation.z
	hunt.draw(g.age+3.)
	check(slope>.3 and slope<1. and absf(hunt.fallen[0].rotation.z-PI*.5)<.01,"fall and settle")
	g._launch(0)
	check(g.world.hunt.starts[0]==-1. and absf(g.world.hunt.fallen[0].rotation.z)<.001,"fresh trees after retry")
	for d in [-32.,-19.,-12.,4.,8.,33.,36.,52.,64.]:
		g.pos=g.world.trail(d)
		g.next_echo=0.
		g._dread(.06)
		check(g.landing==0 and g.scare==0 and g.chill==0 and g.lightning==0,"quiet gatehouse %s"%d)
	for index in [0,2,3]:
		g._launch(index)
		g.safe=false
		g.powered=10.
		for h in g.Course.HAZARDS[index]:
			var shift:float=h[0]
			g.pos=g.world.trail(shift-1.6)
			g.pos.x=g.world.road(shift)
			g.hurdle=h
			g.yaw=0.
			g.movement=Vector2.UP
			g.jumps=0.
			g.holds=0
			g.sliding=false
			for j in 12:g._move(.025)
			check(-g.pos.z<shift,"blocked %d %s"%[index,h[1]])
			g.stumble=0.
			if h[1]=="duct":
				g.pos=g.world.trail(shift-1.5)
				g.pos.x=g.world.road(shift)
				g._hold(0,true)
				g._move(.025)
				check(g.climb==0,"one player cannot climb")
				g._hold(1,true)
				for k in 32:g._move(.025)
				check(g.ducked and -g.pos.z>=shift,"duct climb")
				g.ducked=false
		await process_frame
	g._launch(5)
	g.movement=Vector2.UP
	g.sprint_held=true
	for i in 990:
		if g.screen!="play":break
		g._simulate(1./60.)
	check(g.screen=="kill","sprinting straight into a dead end lets the hunter catch up")
	for route in 4:
		var driver:=preload("res://tests/manhunt_driver.gd").new()
		driver.bypass_a=bool(route&1)
		driver.bypass_b=bool(route&2)
		g._launch(5)
		var delta:float=1./[30.,45.,60.,90.][route]
		for frame in int(135./delta):
			driver.tick(g,delta)
			g._simulate(delta)
			if g.curtain>0 or g.screen!="play":break
		check(g.curtain>0 and g.checkpoint_m==1. and g.screen=="play","crane route %d"%route)
	g._launch(5,1.)
	check(g.safe and not g.active,"closed fire door at crane checkpoint")
	g._launch(6)
	g.movement=Vector2.UP
	for frame in 190:g._simulate(.02)
	check(g.pos.z> -3.52 and g.curtain==0 and g.safe,"lift is shut before restoring pressure")
	g._launch(6,1.)
	g.pos=Vector3(0.,0.,-33.)
	g.monster=Vector3(0.,0.,-39.)
	g.yaw=0.
	g.pitch=0.
	g.movement=Vector2.ZERO
	for frame in 60:g._simulate(1./60.)
	check(g.stun>0 and absf(g.monster.z+39.)<.01,"flashlight holds the creature")
	g.yaw=PI
	for frame in 42:g._simulate(1./60.)
	check(g.stun==0 and g.monster.z> -38.,"pursuit resumes in darkness")
	g.pos=Vector3(1.,0.,-38.)
	g.monster=Vector3(5.,0.,-38.)
	g.yaw=-PI/2
	g._simulate(.02)
	check(g.stun==0,"no light through archive walls")
	g.yaw=PI
	for frame in 136:g._simulate(1./60.)
	check(g.screen=="play" and g.stun>0 and g.monster.z> -34.,"the creature stops on entering the beam around the corner")
	g.pitch=1.24
	for frame in 240:
		if g.screen!="play":break
		g._simulate(1./60.)
	check(g.screen=="kill","the hunter finds its way around solid shelves")
	g._launch(0)
	g._scare(.47)
	for i in 42:g._simulate(.02)
	g._scare(.47)
	check(g.scare==0,"no stacked hauntings")
	for level in 3:
		g.difficulty=level
		check(g.window_ms(3)==[450,230,140][level],"jump timing")
		for delay in [g.window_ms(3),g.window_ms(3)+1]:
			c.clear()
			c.press(0,3,8,50,g.window_ms(3))
			check(c.press(1,3,8,50+delay,g.window_ms(3))==(3 if delay<=g.window_ms(3) else 0),"jump boundary %d"%delay)
		check(g.window_ms(1)==[1500,1100,700][level],"action timing")
	g.difficulty=1
	g._launch(7)
	var boat=g.world
	g.sprint_held=true
	g.movement=Vector2.UP
	for i in 45:g._simulate(.02)
	check(not g.sprinting and g.stamina==1. and g.pos.z>.4,"movement alone cannot propel the boat")
	g._press(0,2)
	g._press(1,1)
	check(boat.speed==0. and boat.spin==0.,"each seat has its own oar")
	g._press(0,1)
	check(boat.speed>.9 and boat.spin< -1.5,"port alone starts the turn")
	var speed:float=boat.speed
	g._press(0,1)
	check(boat.speed==speed,"a blade cannot pull again before recovery")
	g._press(1,2)
	check(boat.speed>1.8 and is_zero_approx(boat.spin),"matched strokes cancel torque")
	g.yaw=1.2
	g.movement=Vector2.RIGHT
	for i in 32:g._simulate(.02)
	check(boat.heading< -.54 and g.yaw==1.2,"rudder and lookout can turn opposite ways")
	for seat in 2:
		g._launch(7)
		var origin:Vector3=g.pos
		var distance:=0.
		var turn:=0.
		for i in 360:
			if i%40==0:g._press(seat,seat+1)
			var before:Vector3=g.pos
			var angle:float=boat.heading
			g._simulate(.02)
			distance+=before.distance_to(g.pos)
			turn+=angle_difference(angle,boat.heading)
		check(turn*(2*seat-1)>TAU and distance>7. and origin.distance_to(g.pos)<3.,"one-sided rowing circles %d"%seat)
	g._launch(7)
	g.pos=Vector3(-16.,0.,-42.)
	boat.speed=3.9
	g._hold(0,true)
	for i in 44:g._simulate(.02)
	check(g.pos.z> -43.17,"one player cannot clear the overhead pipe")
	g._hold(1,true)
	boat.speed=3.9
	for i in 51:g._simulate(.02)
	check(g.pos.z< -45.,"low passage clears with both players")
	check(g.eye_height>.86 and g.eye_height+boat.keel<1.04,"seated camera stays beneath the pipe")
	g._launch(7)
	g.pos=Vector3(14.5,0.,-98.2)
	for frame in 110:g._simulate(.02)
	check(boat.phase==boat.Phase.MOOR and g._focus()==0,"lookout must find the pull ring")
	g.yaw=-.839
	g.pitch=-.119
	check(g._focus()==130,"ring within reach")
	g._press(0,2)
	g._press(1,1)
	check(boat.phase==boat.Phase.MOOR,"conflicting votes cannot open the lock")
	g._press(0,2)
	g._press(1,2)
	for frame in 210:g._simulate(.02)
	check(g.pos.y>.9 and g.pos.y<2.1 and boat.phase==boat.Phase.FLOOD,"lock rises in sync with the skiff")
	var hp_before:int=g.vitality
	for run in 4:
		g._launch(7,1. if run==2 else 0.)
		g.vitality=100
		g.difficulty=2 if run==2 else 1
		var pilot:=preload("res://tests/pump_driver.gd").new()
		pilot.east=run==1
		pilot.reckless=run==3
		var dt:float=1./[30,60,120,60][run]
		for i in int(135./dt):
			pilot.tick(g,dt)
			g._simulate(dt)
			if g.curtain>0 or g.screen!="play":break
		check(g.curtain>0 and g.checkpoint_m==1. and g.screen=="play" and is_equal_approx(g.pos.y,boat.LIFT),"sluice route %d"%run)
		check(g.vitality<80 if pilot.reckless else g.vitality==100,"sound detection %d"%run)
	g._launch(7,1.)
	g.pos=Vector3(-16.,boat.LIFT,-147.1)
	for i in 510:
		if g.screen!="play":break
		g._simulate(1./60.)
	check(g.screen=="kill","the wake catches a stationary skiff")
	g.vitality=hp_before
	g.difficulty=1
	g._launch(8)
	var cold=g.world
	check(g.safe and g.runner==0 and cold.release<0.,"cold store entry")
	g.pos=Vector3(-1.1,0.,-47.6)
	g.yaw=0.
	check(g._focus()==140,"manual brake within reach")
	g._press(0,2)
	g._press(1,1)
	check(cold.release<0.,"conflict cannot release the brake")
	g._press(0,2)
	g._press(1,2)
	check(cold.release==0. and not cold._clear(Vector3(4.,0.,-52.),true,0.),"brake starts motor before opening")
	for i in 180:g._simulate(.02)
	check(cold._clear(Vector3(4.,0.,-52.),true,0.),"moving rack clears the aisle")
	g._launch(8)
	g.pos=Vector3(-7.,0.,-.5)
	g.yaw=0.
	g.movement=Vector2.UP
	for i in 190:g._simulate(.02)
	g.yaw=-PI/2
	cold.cycle=cold.CUT
	g._hold(0,true)
	for i in 23:g._simulate(.02)
	check(g.active,"single crouch fails during a power cut")
	g._hold(1,true)
	for i in 75:g._simulate(.02)
	check(not g.active and g.screen=="play","quiet footsteps lose the pursuer")
	g._hold(1,false)
	for i in 156:
		g._simulate(.02)
		if g.screen!="play":break
	check(g.screen=="kill","uninterrupted noise attracts a fatal attack")
	for hz in [30,60,120]:
		g._launch(8)
		var way:=preload("res://tests/cold_driver.gd").new()
		for i in 120*hz:
			way.tick(g,1./hz)
			g._simulate(1./hz)
			if g.curtain>0. or g.screen!="play":break
		check(g.curtain>0. and g.screen=="play" and g.checkpoint_m==121.,"cold route %d Hz"%hz)
	g._launch(8,121.)
	check(g.safe and cold.seal==1. and g.runner==0 and not cold.pursuit,"warm refuge checkpoint")
	g.pos=Vector3(0.,0.,-133.)
	for i in 240:
		g._simulate(.02)
		if g.screen!="play":break
	check(g.screen=="kill" and cold.pursuit,"stillness cannot stop a full pursuit")
	g._launch(12)
	var w=g.world
	g.pos=Vector3(w.platforms[0][3].position.x,0,-w.platforms[0][1]+.3)
	g.movement=Vector2.UP
	var initial:int=g.vitality
	for i in 70:g._simulate(.016)
	check(g.vitality==initial-27 and g.falling,"short fall hurts")
	g.movement=Vector2.ZERO
	for i in 90:g._simulate(.016)
	check(g.screen=="play" and not g.falling,"short fall recovered")
	w.platform=1
	g.pos=Vector3(w.platforms[1][3].position.x,0,-w.platforms[1][1]+.3)
	g.movement=Vector2.UP
	for i in 100:
		if g.screen=="play":g._simulate(.016)
	check(g.vitality==0 and g.screen=="dead" and g.fall_death,"long fall is lethal")
	g.command("continue")
	check(g.vitality==100 and g.deck==12,"fall restart")
	g._launch(4)
	g.pos=g.world.trail(7.)
	g.pitch=-.21
	g._press(1,2)
	g._press(0,2)
	check(g.armed and g.window_ms()==480,"pickup and new window")
	g._press(1,1)
	g._press(0,2)
	check(g.loaded and g.health==3,"no shot on disagreement")
	g.yaw=PI
	g._press(0,1)
	g._press(1,1)
	check(not g.loaded and g.health==3,"aim matters")
	g._launch(0)
	g.mode="host"
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(70,50)
	g._input(motion)
	check(g.yaw==0 and g.pitch==0,"host mouse ignored")
	g.mode="guest"
	g._input(motion)
	check(g.yaw!=0 and g.pitch!=0,"guest camera")
	g.mode="local"
	g._launch(1)
	g.mode="host"
	var angle_before:float=g.yaw
	g._input(motion)
	check(g.yaw!=angle_before and g.runner==1,"the host looks at the next station")
	angle_before=g.yaw
	g._packet(["look",g.round_id,95,0.,0.])
	check(g.yaw==angle_before,"the runner cannot steer the camera")
	g._packet(["move",g.round_id,55,0.,-1.,1])
	g._packet(["move",g.round_id,54,.9,0.,0])
	g._packet(["move",g.round_id-1,57,.9,0.,0])
	check(g.movement==Vector2.UP and g.sprint_held,"stale input ignored")
	g._expire_movement(.35)
	check(g.movement==Vector2.ZERO and not g.sprint_held,"lost movement expires")
	g.mode="local"
	g._launch(0)
	g.mode="local"
	g.pos=g.world.trail(60.)
	g.layout="pads"
	g.pads=[5,8]
	g.pact.clear()
	var button:=InputEventJoypadButton.new()
	button.button_index=JOY_BUTTON_LEFT_SHOULDER
	button.device=5
	button.pressed=true
	g._input(button)
	check(g.pact.votes==[1,0],"pad 1")
	button.device=8
	g._input(button)
	check(g.pact.state==g.pact.Result.MATCH,"pad 2")
	print(checks," checks / ", errors," errors")
	quit(1 if errors else 0)
