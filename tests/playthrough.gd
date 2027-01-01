extends SceneTree
# Drive the complete course at 60 physics steps per second using movement,
# gaze and two independent hand presses. No teleports, skips or invulnerability.
var g
var failures:=0
var timer:=0.
var previous:=-1
var next_click:=0.
var hit_count:=0
var seen:={}

func _initialize():call_deferred("go")

func aim(point:Vector3):
	var v:Vector3=point-g.pos-Vector3.UP*g.eye_height
	g.yaw=atan2(-v.x,-v.z)
	g.pitch=atan2(v.y,Vector2(v.x,v.z).length())

func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.command("shared")
	while timer<360 and g.screen=="play":
		if previous!=g.deck:
			previous=g.deck
			print("Entering ",g.level_title()," at ",roundi(timer),"s")
			next_click=timer+.65
			await process_frame
		g.hurdle=g.Course.upcoming(g.deck,-g.pos.z)
		var d:float=-g.pos.z
		var goal:Vector3=g.goal()
		var vote:=0
		g.movement=Vector2.UP
		aim(goal)
		if g.safe:
			if g._focus() in [1,3]:
				g.movement=Vector2.ZERO
				vote=1 if g.deck==1 else 2
		elif g.armed:
			g.movement=Vector2.ZERO
			if g.health>0 and g.recoil<=0 and g.pump<=0:vote=1 if g.loaded else 2
		elif g.panic>0:
			vote=g.reaction
		elif g._focus()==2:
			vote=2
		elif not g.hurdle.is_empty():
			var h:Array=g.hurdle
			var key:=str(g.deck)+"-"+str(h[0])
			var aligned:bool=h[1]!="duct" or absf(g.pos.x-g.world.road(h[0]))<1.2
			if aligned and not seen.has(key) and h[0]-d<2.78 and h[1] in ["jump","duck","duct"]:
				vote=1 if h[1]=="jump" else 2
				if timer>=next_click:seen[key]=true
		if vote and timer>=next_click:
			g._press(0,vote)
			g._press(1,vote)
			next_click=timer+.29
		if g.stumble>0:hit_count+=1
		g._simulate(1./60.)
		timer+=1./60.
		if g.screen!="play" and g.screen!="won":
			print("Stopped at ",g.deck," pos ",g.pos," next ",g.hurdle," gap ",g.spacing," time ",timer)
	print("Result ",g.screen," ",roundi(timer),"s, stumble frames ",hit_count," targets ",seen.size()," position ",g.pos)
	quit(0 if g.screen=="won" and g.health==0 else 1)
