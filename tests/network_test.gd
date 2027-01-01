extends SceneTree
var g
var server:=false
var step:=0
var tm:=0.
var at_step:=0.
var role:=""
var called:=false
var peer_finished:=false
var peer_rowed:=false
var saw_fork:=false
var saw_conflict:=false
var observed:=-1
var saw_sprint:=false
var last_action:=-1.

func _initialize():
	server="--host" in OS.get_cmdline_user_args()
	role="host" if server else "guest"
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	if not g.has_method("command"):
		printerr("Game script not loaded. Check project import errors.")
		g.free()
		quit(1)
		return
	root.add_child(g)
	g._change("lobby")
	g.net.received.connect(func(packet):
		if packet[0]=="validated":peer_finished=true
		if packet[0]=="conflict" and packet[1]==g.round_id:saw_conflict=true
		if packet[0]=="observed" and packet[1]==g.round_id:observed=g.deck
		if packet[0]=="fork" and packet[1]==g.round_id:saw_fork=true
		if packet[0]=="rowed" and packet[1]==g.round_id:peer_rowed=true)
	g.net.loopback(server,29871)
	called=true

func advance():
	step+=1
	at_step=tm
	print(role," step ",step)

func click(hand:int):
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=hand
	g._input(e)

func key(code:int,down:=true):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=down
	g._input(e)

func _process(dt):
	if not called: return false
	tm+=dt
	if tm>38.:
		printerr("Timeout ",role," step ",step," screen ",g.screen," ",g.net.connected)
		quit(1)
		return false
	if server:
		match step:
			0:
				if g.net.connected:
					g.command("toggle")
					g.command("difficulty",-1)
					g.command("begin")
					advance()
			1:
				if g.sent_ready:
					g.sprint_held=true
					g.movement=Vector2.UP
					advance()
			2:
				if g.pos.z< -g.Forest.START-2. and g.yaw< -.08 and g.stamina<.94:
					g.movement=Vector2.ZERO
					g._launch(0,49.)
					advance()
			3:
				if g.sent_ready and tm-at_step>.35:
					click(1)
					advance()
			4:
				if saw_conflict and g.pact.state==3 and g.jumps==0 and not g.sliding:
					key(KEY_SPACE)
					advance()
			5:
				if g.jumps>0:advance()
			6:
				if g.jumps<=0 and g.holds==2 and not g.sliding and tm-at_step>1.7:
					key(KEY_SHIFT)
					advance()
			7:
				if g.holds==1 and not g.sliding:
					key(KEY_SHIFT,false)
					g._pause(true)
					advance()
			8:
				if tm-at_step>.64:
					g._pause(false)
					step=81
					at_step=tm
			81:
				if tm-at_step>.36:
					g._launch(0,68.)
					g.world.hunt.trap=0
					step=84
			84:
				if g.sent_ready:
					g.pos=g.world.trail(93.2,-4.7)
					step=85
			85:
				if saw_fork:
					g._launch(1)
					step=86
			86:
				if g.sent_ready and g.runner==1:
					if g.pos.z> -1.12:
						g.pitch=-.51
						g.yaw=0.
						return false
					if not g.sprinting and g.pos.z> -4.:return false
					g.pos=Vector3(-.86,0,-5.24)
					if g.pact.state==1 and g.pact.votes[1]==1 and g._focus()==g.world.LOG:
						click(1)
						step=89
			89:
				if observed==1 and g.world.page==g.world.LOG:
					g._launch(5,1.)
					step=87
			87:
				if observed==5:
					g._launch(6,1.)
					step=88
			88:
				if observed==6:
					g._launch(7)
					step=82
					at_step=tm
			82:
				if g.sent_ready and tm-at_step>.25 and g.world.speed==0.:
					click(2)
					click(1)
					advance()
			83:
				if peer_rowed and g.world.last_hand==2 and g.world.speed>0.:
					g.pos=Vector3(14.5,0,-98.1)
					step=90
			90:
				if g.world.phase==g.world.Phase.MOOR:
					g.yaw=-.839
					g.pitch=-.119
					if g.pact.state==1 and g.pact.votes[1]==2:click(2)
				if observed==7 and g.world.buoy>.2:
					g._launch(8)
					g.pos=Vector3(-7.,0.,-12.)
					step=92
			92:
				if observed==8:
					g._launch(4)
					step=9
			9:
				if g.sent_ready:
					g.movement=Vector2.UP
					advance()
			10:
				if g.pos.z<=-7.:
					g.movement=Vector2.ZERO
					if g.pact.state==1 and g.pact.votes[1]==2:
						click(2)
						advance()
			11:
				if g.armed and g.health==3 and g.loaded:
					click(1)
					advance()
			12:
				if g.screen=="won" and g.health==0 and peer_finished:
					print("PASS host")
					quit()
				elif g.health>0 and g.recoil<=0 and g.pump<=0 and g.boss_fade<=0 and g.pact.state!=1 and tm-last_action>.3:
					last_action=tm
					click(1 if g.loaded else 2)
	else:
		match step:
			0:
				if g.mode=="guest":
					var e=InputEventMouseMotion.new()
					e.relative=Vector2(90,20)
					g._input(e)
					advance()
			1:
				if g.sprinting and g.stamina<.99:saw_sprint=true
				if saw_sprint and g.pact.votes[0]==1 and g.pos.z< -48. and g.difficulty==0 and g.checkpoints: advance()
			2:
				if tm-at_step>.50:
					click(2)
					advance()
			3:
				if g.pact.state==3:
					g.net.send(["conflict",g.round_id])
					advance()
			4:
				if g.pact.votes[0]==3 and g.pact.state==1:advance()
			5:
				if tm-at_step>.18:
					key(KEY_SPACE)
					advance()
			6:
				if g.jumps>0:
					key(KEY_SHIFT)
					advance()
			7:
				if g.sliding and g.holds==3:
					key(KEY_SHIFT,false)
					advance()
			8:
				if g.screen=="pause":step=81
			81:
				if g.screen=="play" and g.holds==0:step=84
			84:
				if g.deck==0 and g.world.hunt.phase==g.world.hunt.CHARGING and g.world.hunt.blocked_side==-1 and g.world.hunt.trap==0 and g.monster.z<g.pos.z and g.world.hunt.starts[0]==-10.:
					g.net.send(["fork",g.round_id])
					step=86
			86:
				if g.deck==1 and g.runner==1 and g.last_seq>1 and g.pos.z> -3.:
					g.movement=Vector2.UP
					g.sprint_held=true
				if g.deck==1 and g.room and g.safe and g.last_seq>1 and g.packet_size==61 and g.pos.z< -5.21 and g.pitch< -.49:
					g.sprint_held=false
					g.movement=Vector2.ZERO
					if g._focus()==g.world.LOG:
						click(1)
						step=89
			89:
				if g.world.page==g.world.LOG and g.world.remaining>0.:
					g.net.send(["observed",g.round_id])
					step=87
			87:
				if g.deck==5 and g.room and g.last_seq>1 and g.packet_size==56:
					g.net.send(["observed",g.round_id])
					step=88
			88:
				if g.deck==6 and g.room and g.world.current and g.last_seq>1 and g.packet_size==56:
					g.net.send(["observed",g.round_id])
					step=82
			82:
				if g.deck==7 and g.difficulty==0 and g.world.strokes.x>0. and g.world.spin<0.:
					click(2)
					advance()
			83:
				if g.deck==7 and g.world.speed>0. and g.world.last_hand==2 and g.world.strokes.y>0.:
					g.net.send(["rowed",g.round_id])
					step=90
			90:
				if g.world.phase==g.world.Phase.MOOR and g.runner==1 and g.yaw< -.72 and g._focus()==130:
					click(2)
					step=91
			91:
				if g.deck==7 and g.world.phase==g.world.Phase.FLOOD and g.world.buoy>.2 and g.pos.y>.6:
					g.net.send(["observed",g.round_id])
					step=92
			92:
				if g.deck==8 and g.runner==0 and g.world.cycle>.18 and not g.safe and g.world.resource>.1:
					g.net.send(["observed",g.round_id])
					step=9
			9:
				if g.deck==4 and g.screen=="play" and g._focus()==3 and g.pos.z< -6.94:
					click(1)
					click(2)
					advance()
			10:
				if g.armed and g.window_ms()==750 and g.pact.state==1 and g.pact.votes[0]==1:
					click(1)
					last_action=tm
					advance()
			11:
				if g.screen=="won" and g.health==0:
					g.net.send(["validated",g.round_id])
					advance()
				elif g.armed and g.health>0:
					var v:Vector3=g.goal()-g.pos-Vector3.UP*g.eye_height
					g.yaw=atan2(-v.x,-v.z)
					g.pitch=atan2(v.y,Vector2(v.x,v.z).length())
					if g.pact.state==1 and g.pact.votes[0]>0 and tm-last_action>.2:
						last_action=tm
						click(g.pact.votes[0])
			12:
				if tm-at_step>.5:
					print("PASS guest")
					quit()
	return false
