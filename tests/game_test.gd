extends SceneTree

var errors:=0
var checks:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func _initialize(): call_deferred("run")
func run():
	var c=preload("res://scripts/consensus.gd").new()
	for first in [0,1]:
		for hand in [1,2]:
			for delay in [0,500,1000,1100,1101]:
				c.clear()
				check(c.press(first,hand,1,100)==0,"single")
				check(c.press(first,3-hand,1,110)==0,"duplicate")
				check(c.press(1-first,hand,1,100+delay)==(hand if delay<=1100 else 0),"window "+str(delay))
				c.clear()
				c.press(first,hand,0,100)
				check(c.press(1-first,3-hand,0,100+delay)==0,"different")
				if delay<=1100: check(c.state==c.Result.CONFLICT,"feedback")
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
	root.add_child(g)
	await process_frame
	g.set_process(false)
	check(not g.checkpoints,"no checkpoints by default")
	g.command("shared")
	check(g.deck==0 and g.screen=="play","forest start")
	g._press(0,1)
	g._press(1,2)
	check(g.pact.state==3 and g.jumps==0 and g.slide_time==0,"mismatch does nothing")
	g._press(0,1)
	g._press(1,1)
	check(g.jumps>0,"jump agreed")
	g._pause(true)
	check(g.screen=="pause" and g.pact.state==0,"pause")
	g._pause(false)
	g._launch(1)
	for i in 900:g._simulate(.033)
	check(g.safe and not g.active and g.screen=="play","safe during exploration")
	g.pos=Vector3(5.,0,10.)
	g.yaw=-PI/2
	check(g._focus()==7,"flare position")
	g._press(0,1)
	g._press(1,1)
	check(g.flare,"flare picked up")
	g.pos=Vector3(-5.,0,10.)
	g.yaw=PI/2
	g._press(0,1)
	g._press(1,2)
	check(g.safe and not g.active,"conflict at breaker")
	g._press(0,1)
	g._press(1,1)
	check(not g.safe and g.active,"lever starts chase")
	g.stun=0.
	g.monster=g.pos+Vector3.BACK*.73
	g._chase(.01)
	check(not g.flare and g.stun>0. and g.screen=="play","flare consumed")
	g.stun=0.
	g.monster=g.pos+Vector3.BACK*.73
	g._chase(.01)
	check(g.screen=="kill","caught")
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
	g._press(0,2)
	g._press(1,2)
	for j in 900:g._simulate(.033)
	check(g.safe and g.ducked and not g.active and g.screen=="play","first hatch locks safely")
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
	g.pos=g.world.trail(71.1)
	g._simulate(.016)
	check(g.panic>0 and g.window_ms()==750,"ambush")
	g._press(0,1)
	g._press(1,2)
	check(g.panic>0,"conflict during ambush")
	g._press(1,g.reaction)
	g._press(0,g.reaction)
	check(g.panic==0 and g.stun>1,"deflected ambush")
	g.pos=g.world.trail(125.1)
	for i in 140:g._simulate(.016)
	check(g.panic==0 and g.stumble>0,"late reaction")
	g._launch(0)
	g.pos=g.world.trail(24.)
	g.movement=Vector2.UP
	for j in 35:g._move(.016)
	check(g.pos.z> -25. and g.stumble+g.feedback_cd>0,"log collision")
	g._press(0,1)
	g._press(1,1)
	for j in 50:
		g._simulate(.016)
	check(g.pos.z< -25.,"jump over log")
	for index in 4:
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
			g.slide_time=0.
			for j in 12:g._move(.025)
			check(-g.pos.z<shift,"blocked %d %s"%[index,h[1]])
			g.stumble=0.
			if h[1]=="duct":
				g.pos=g.world.trail(shift-1.5)
				g.pos.x=g.world.road(shift)
				check(g._focus()==6,"duct alignment")
				g._action(2,6)
				for k in 32:g._move(.025)
				check(g.ducked and -g.pos.z>=shift,"duct climb")
				g.ducked=false
		await process_frame
	g._launch(1,92.)
	var x:float=g.pos.x
	g._move(.05)
	check(g.pos.x<x-.1,"conveyor pulls left")
	g.movement=Vector2.RIGHT
	g._move(.05)
	check(g.pos.x>x,"countersteer on conveyor")
	g._jump()
	g.movement=Vector2.ZERO
	x=g.pos.x
	g._move(.05)
	check(is_equal_approx(g.pos.x,x),"airborne over conveyor")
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
