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
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.command("shared")
	for d in 8:
		if d: g.command("continue")
		check(g.deck==d and g.screen=="play","stage "+str(d))
		print("Testing ",g.level_title())
		for x in g.world.size:
			for z in g.world.size:
				var v:=Vector2i(x,z)
				if g.world.free_cell(v):
					check(g.world.nav.get_id_path(g.world.CELLS[3],v).size()>0,"walkable "+str(v))
		for target in [4,5,0,1,2,3]:
			var dest:Vector3=g.world.targets[target]
			var v:Vector2i=g.world.cell(dest)
			g.pos=g.world.at(v)
			g.yaw=atan2(g.pos.x-dest.x,g.pos.z-dest.z)
			check(g._focus()==target,"target "+str(target))
			if target<3:
				var old:Array=g.progress.duplicate()
				g._press(0,1)
				g._press(1,2)
				check(g.progress==old and g.pact.state==c.Result.CONFLICT,"mismatch ignored")
				for k in 12:
					if g.done(target):break
					var hand:int=g.need(target)
					g._press(1,hand)
					g._press(0,hand)
				check(g.done(target),"finish panel "+str(target))
			else:
				var hand:=2 if target==3 else 1
				g._press(0,hand)
				g._press(1,hand)
		check(g.screen==("next" if d<7 else "won"),"level end")
		check(g.found_count()==2*(d+1),"records")
		await process_frame
	g.command("continue")
	check(g.deck==0 and g.found_count()==0,"restart")
	g._press(1,1)
	g._press(0,1)
	check(g.cool==8.,"flash")
	g._press(1,2)
	g._press(0,2)
	check(g.boost>2.,"escape")
	g._pause(true)
	check(g.screen=="pause" and g.pact.state==0,"pause")
	g._pause(false)
	g._wake()
	g.monster=g.pos+Vector3.FORWARD*.7
	g.stun=0
	g._enemy(.02)
	check(g.screen=="play" and g.grapple>0,"last chance")
	g._press(0,g.counter)
	g._press(1,3-g.counter)
	check(g.grapple>0,"wrong hands do not free player")
	g._press(1,g.counter)
	g._press(0,g.counter)
	check(g.grapple==0 and g.stun>0,"counter")
	g.stun=0
	g._enemy(.02)
	check(g.screen=="kill","capture")
	g._end("dead")
	g.command("continue")
	check(g.screen=="play" and g.completed()==0,"retry")
	g.command("leave")
	check(g.screen=="main","home")
	g.saved=[4,524,7,456.3]
	g.command("shared")
	check(g.screen=="checkpoint","checkpoint offered")
	g.command("checkpoint")
	check(g.deck==4 and g.run_seed==524 and g.tapes==7 and g.elapsed==456.3,"resume data")
	g.mode="host"
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(70,50)
	g._input(motion)
	check(g.yaw==0 and g.pitch==0,"host mouse ignored")
	g.mode="guest"
	g._input(motion)
	check(g.yaw!=0 and g.pitch!=0,"guest camera")
	g.focus=0
	g.progress[0]=0
	check(not g.my_clue(),"guest hidden clue")
	g.progress[0]=1
	check(g.my_clue(),"guest clue")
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
