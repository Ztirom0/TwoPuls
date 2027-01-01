extends SceneTree
var g
var clock:=0.
var delay:=0.
var run_id:=0
func _initialize():call_deferred("go")
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.mode="local"
	g.run_seed=408
	for d in 8:
		g._launch(d)
		var stage_start:float=clock
		delay=0
		var clicks:=0
		while g.screen=="play" and clock-stage_start<155.:
			var dt:=1./60.
			g._navigation()
			var dest:int=g.tracked
			if dest<0:break
			var path=g.world.nav.get_id_path(g.world.cell(g.pos),g.world.CELLS[dest])
			var end:Vector3=g.world.targets[dest]
			var next:Vector3=g.world.at(path[1]) if path.size()>1 else end
			if path.size()>1 and not g.world.clear_line(g.pos,next):
				next=g.world.at(path[0])
			g.yaw=atan2(g.pos.x-next.x,g.pos.z-next.z)
			g.movement=Vector2.UP
			var vote:=0
			if g.grapple>0: vote=g.counter
			elif g._focus()==dest:
				vote=g.need(dest)
				g.movement=Vector2.ZERO
			elif g.threat>.55 and g.cool<=0:
				var previous=g.yaw
				g.yaw=atan2(g.pos.x-g.monster.x,g.pos.z-g.monster.z)
				if g._seeing() and g._focus()<0:vote=1
				else:g.yaw=previous
			elif g.threat>.64 and g.boost_cd<=0 and g._focus()<0:
				vote=2
			delay-=dt
			if vote>0:
				g.movement=Vector2.ZERO
				if delay<=0.:
					g._press(0,vote)
					g._press(1,vote)
					delay=.79
					clicks+=1
			if g.screen!="play":break
			g._simulate(dt)
			clock+=dt
		print("BEHAVIOR ",d," ",g.screen," ",g.progress," ",int(clock-stage_start),"s ",clicks," actions ",g.pos," enemy ",g.monster)
		await process_frame
	quit()

