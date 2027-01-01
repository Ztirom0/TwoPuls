extends SceneTree
var g
var server:=false
var step:=0
var tm:=0.
var at_step:=0.
var role:=""
var called:=false
var peer_finished:=false

func _initialize():
	server="--host" in OS.get_cmdline_user_args()
	role="host" if server else "guest"
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g._change("lobby")
	g.net.received.connect(func(packet):
		if packet[0]=="validated": peer_finished=true)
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

func _process(dt):
	if not called: return false
	tm+=dt
	if tm>14.:
		printerr("Timeout ",role," step ",step," screen ",g.screen," ",g.net.connected)
		quit(1)
		return false
	if server:
		match step:
			0:
				if g.net.connected:
					g.command("begin")
					advance()
			1:
				if g.sent_ready:
					g.movement=Vector2.UP
					advance()
			2:
				if g.pos.z< -1.5 and g.yaw< -.08:
					g.movement=Vector2.ZERO
					click(1)
					advance()
			3:
				if g.pact.state==3 and g.cool==0 and g.boost_cd==0:
					advance()
			4:
				if tm-at_step>.84:
					click(2)
					advance()
			5:
				if g.boost>0:
					g._pause(true)
					advance()
			6:
				if tm-at_step>.7:
					g._pause(false)
					advance()
			7:
				if tm-at_step>.5:
					g._end("next")
					advance()
			8:
				if tm-at_step>.42:
					g.command("continue")
					advance()
			9:
				if g.sent_ready and peer_finished:
					print("PASS host")
					quit()
	else:
		match step:
			0:
				if g.mode=="guest":
					var e=InputEventMouseMotion.new()
					e.relative=Vector2(90,20)
					g._input(e)
					advance()
			1:
				if g.pact.votes[0]==1 and g.pos.z< -1.: advance()
			2:
				if tm-at_step>.50:
					click(2)
					advance()
			3:
				if g.pact.state==3: advance()
			4:
				if g.pact.votes[0]==2 and g.pact.state==1: advance()
			5:
				if tm-at_step>.94:
					click(2)
					advance()
			6:
				if g.screen=="pause": advance()
			7:
				if g.screen=="play" and g.boost>0: advance()
			8:
				if g.screen=="next": advance()
			9:
				if g.deck==1 and g.screen=="play" and g.age>0.:
					g.net.send(["validated",g.round_id])
					advance()
			10:
				if tm-at_step>.5:
					print("PASS guest")
					quit()
	return false
