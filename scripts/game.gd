extends Node3D
const Trip=preload("res://scripts/itinerary.gd")
const Expedition=preload("res://scripts/expedition.gd")
const Forest=preload("res://scripts/forest.gd")
const Factory=preload("res://scripts/factory.gd")
const Course=preload("res://scripts/course.gd")
const Weapon=preload("res://scripts/weapon.gd")
const Link=preload("res://scripts/link.gd")
const Overlay=preload("res://scripts/hud.gd")
const Actors=preload("res://scripts/actors.gd")
const Consensus=preload("res://scripts/consensus.gd")
const ROOMS:={1:preload("res://scripts/intake.gd"),5:preload("res://scripts/manhunt.gd"),6:preload("res://scripts/darkroom.gd"),7:preload("res://scripts/pumpworks.gd"),8:preload("res://scripts/cold_room.gd")}
var room:=false
var expedition:=false
var packet_size:=BASE_PACKET
var next_scare:=0.
const SOUNDS={
	"icecrack":preload("res://assets/foley/icecrack.wav"),"rack":preload("res://assets/foley/rack.wav"),
	"oar":preload("res://assets/foley/oar.wav"),"wake":preload("res://assets/foley/wake.wav"),"hull":preload("res://assets/foley/hull.wav"),
	"snarl":preload("res://assets/foley/snarl.wav"),"phone":preload("res://assets/foley/phone.wav"),
	"timber":preload("res://assets/foley/timber.wav"),
	"thunder":preload("res://assets/foley/thunder.wav"),
	"loam0":preload("res://assets/foley/loam0.wav"),
	"loam1":preload("res://assets/foley/loam1.wav"),
	"loam2":preload("res://assets/foley/loam2.wav"),
	"loam3":preload("res://assets/foley/loam3.wav"),
	"grate0":preload("res://assets/foley/grate0.wav"),
	"grate1":preload("res://assets/foley/grate1.wav"),
	"grate2":preload("res://assets/foley/grate2.wav"),
	"grate3":preload("res://assets/foley/grate3.wav"),
	"floor0":preload("res://assets/foley/floor0.wav"),
	"floor1":preload("res://assets/foley/floor1.wav"),
	"floor2":preload("res://assets/foley/floor2.wav"),
	"floor3":preload("res://assets/foley/floor3.wav"),
	"hunter0":preload("res://assets/foley/hunter0.wav"),
	"hunter1":preload("res://assets/foley/hunter1.wav"),
	"hunter2":preload("res://assets/foley/hunter2.wav"),
	"hunter3":preload("res://assets/foley/hunter3.wav"),
	"sight":preload("res://assets/sight.wav"),
	"rail":preload("res://assets/rail.wav"),
	"flood":preload("res://assets/flood.wav"),
	"forest":preload("res://assets/forest.wav"),
	"breath":preload("res://assets/breath.wav"),
	"tunnel":preload("res://assets/tunnel.wav"),"shriek":preload("res://assets/shriek.wav"),
	"beat":preload("res://assets/beat.wav"),"click":preload("res://assets/click.wav"),
	"fault":preload("res://assets/fault.wav"),"blast":preload("res://assets/blast.wav"),
	"switch":preload("res://assets/switch.wav"),
	"knock":preload("res://assets/knock.wav")
}
var net:=Link.new()
var pact:=Consensus.new()
var world
var actors
var cam:=Camera3D.new()
var lamp:=SpotLight3D.new()
var flashlamp:=OmniLight3D.new()
var canvas:=CanvasLayer.new()
var film:=ShaderMaterial.new()
var hud:=Overlay.new()
var ambient:=AudioStreamPlayer.new()
var score:=preload("res://scripts/score.gd").new()
var screen:="main"
var mode:=""
# Player numbers always own their own hands. Only locomotion and view rotate.
var runner:=0
var move_timeout:=0.
var desired_look:=Vector2.ZERO
const BASE_PACKET:=53
var layout:="shared"
var code:=""
var keyboards:=[]
var pads:=[]
var back:="main"
var preferences:=[1.,.72,1.,0.,1.]
var deck:=0

var checkpoints:=false
var checkpoint_m:=0.
var retries:=0
var flare:=false
var boss_fade:=0.
var round_id:=0
var elapsed:=0.
var t:=0.
var age:=0.
var yaw:=0.
var pitch:=0.
var pos:=Vector3.ZERO
var desired_pos:=Vector3.ZERO
var monster:=Vector3.ZERO
var desired_monster:=Vector3.ZERO
var movement:=Vector2.ZERO
var strider:=0.
var footstep:=0.
var last_boot:=-1
var last_claw:=-1
var walk_rate:=0.
var jumps:=0.
const LEVELS:=["ENTSPANNT","NORMAL","ALBTRAUM"]
const WINDOWS:=[[1500,450,750],[1100,230,480],[700,140,300]]
var difficulty:=1
var holds:=0
var sliding:=false
var lessons:=0
var tutorial:=0
var vitality:=100
var hurt:=0.
var scare:=0.
var fall_speed:=0.
var falling:=false
var landing:=0.
var fall_death:=false
var moment:=0.
var climb:=0.
var climb_d:=0.
var eye_height:=1.57
var ducked:=false
var hurdle:=[]
var feedback_cd:=0.
var stumble:=0.
var flash_time:=0.
var shake:=0.
var powered:=0.
var safe:=false
var active:=false
var armed:=false
var loaded:=false
var health:=3
var recoil:=0.
var pump:=0.
var weapon:Node3D
var stun:=0.
var stamina:=1.
var sprint_held:=false
var sprinting:=false
var winded:=false
var recovery:=0.
var next_sting:=0.
var start_fade:=0.
var lightning:=0.
var chill:=0.
var later_sound:=0.
var direction:=1.
var next_echo:=0.
var curtain:=0.
var spacing:=20.
var threat:=0.
var steps:=0.
var scare_time:=0.
var kill_time:=0.
var beat_time:=0.
var breath_time:=0.
var story_time:=0.
var story_line:=""
var notice_time:=0.
var notice:=""
var sync_time:=0.
var seq:=0
var last_seq:=-1
var sent_ready:=true
var physical_mode:=false
var matches:=0
var clashes:=0
var leaving:=false
var automated:=false

func _ready():
	automated="--test" in OS.get_cmdline_user_args()
	get_tree().auto_accept_quit=false
	Engine.max_fps=120
	add_child(net)
	net.changed.connect(_on_link)
	net.dropped.connect(_on_drop)
	net.received.connect(_packet)
	add_child(cam)
	cam.fov=75.
	cam.near=.027
	cam.far=112
	var rim:=OmniLight3D.new()
	rim.light_cull_mask=2
	rim.light_color=Color("f6e1bb")
	rim.light_energy=.16
	rim.omni_range=.94
	rim.light_volumetric_fog_energy=0.
	rim.position=Vector3(0,.15,-.26)
	cam.add_child(rim)
	cam.add_child(lamp)
	lamp.light_cull_mask=1
	lamp.position=Vector3(.095,-.035,-.29)
	lamp.spot_range=17
	lamp.spot_angle=31
	lamp.spot_angle_attenuation=1.84
	lamp.light_color=Color("f1e4ce")
	lamp.light_volumetric_fog_energy=.19
	lamp.shadow_enabled=true
	lamp.shadow_bias=.06
	cam.add_child(flashlamp)
	flashlamp.position=Vector3(0,0,-.8)
	flashlamp.light_color=Color("bbe7ff")
	flashlamp.omni_range=13
	flashlamp.light_energy=0.
	add_child(canvas)
	var layer:=ColorRect.new()
	canvas.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.shader=preload("res://assets/film.gdshader")
	layer.material=film
	canvas.add_child(hud)
	add_child(ambient)
	add_child(score)
	ambient.finished.connect(func():
		if not leaving and is_inside_tree(): ambient.play())
	var cfg:=ConfigFile.new()
	if cfg.load("user://settings.cfg")==OK and not automated:
		for i in 5: preferences[i]=float(cfg.get_value("game",str(i),preferences[i]))

	_build(1,true)
	_change("main")

func _build(index:int,menu:=false):
	if world:
		for h in actors.hands: h.free()
		weapon.free()
		world.free()
	deck=index
	room=not menu and ROOMS.has(deck)
	expedition=deck>=9
	world=ROOMS[deck].new() if room else (Expedition.new() if expedition else (Forest.new() if deck==0 else Factory.new()))
	world.deck=deck
	add_child(world)
	actors=Actors.new()
	actors.make(world,cam)
	weapon=Weapon.make(world,cam,true)
	weapon.visible=false
	_apply_settings()
	ambient.stop()
	ambient.stream=SOUNDS.forest if deck==0 else SOUNDS.tunnel
	ambient.volume_db=-9 if deck==0 else -14
	ambient.pitch_scale=[1.,.86,1.14,.67,.91][deck] if deck<5 else .92
	if deck==8:ambient.volume_db=-20.
	elif deck==7:
		ambient.stream=SOUNDS.flood
		ambient.volume_db=-7.
	elif expedition:
		if world.wet:
			ambient.stream=SOUNDS.flood
			ambient.volume_db=-6.
		elif world.kind==Trip.TRAIN:ambient.stream=SOUNDS.rail
		elif world.kind==Trip.YARD:ambient.stream=SOUNDS.forest
	if AudioServer.get_driver_name()!="Dummy": ambient.play()

func setting(i:int) -> String:
	return ["%d %%"%roundi(preferences[0]*100),"%d %%"%roundi(preferences[1]*100),"HOCH" if preferences[2] else "NIEDRIG","AN" if preferences[3] else "AUS","AN" if preferences[4] else "AUS"][i]

func _apply_settings():
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,preferences[1])))
	var high:bool=preferences[2]>0
	world.env.ssao_enabled=high
	world.env.volumetric_fog_enabled=high
	world.env.ssr_enabled=high
	world.dust.visible=high
	get_viewport().msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	if DisplayServer.get_name()!="headless" and not automated:
		var fullscreen:=bool(preferences[3])
		if fullscreen!=(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func sound(key:String,db:float=-10.,speed:float=1.,source:Variant=null):
	if automated or AudioServer.get_driver_name()=="Dummy": return
	var p
	if source is Vector3:
		p=AudioStreamPlayer3D.new()
		add_child(p)
		p.position=source
		p.unit_size=4.
		p.max_distance=38
	else:
		p=AudioStreamPlayer.new()
		add_child(p)
	p.stream=SOUNDS[key]
	p.volume_db=db
	p.pitch_scale=speed
	p.finished.connect(p.queue_free)
	p.play()

func _boot(gain:=0.):
	if deck==7:return
	var surface:="floor"
	if deck==0:surface="grate" if -pos.z>=-57 and -pos.z<=-45 else "loam"
	elif deck==5 or (deck==8 and pos.z< -115.):surface="grate"
	elif expedition:
		if world.kind==Trip.BRIDGE:surface="grate"
		elif world.kind==Trip.YARD:surface="loam"
		elif world.kind in [Trip.DIVE,Trip.BOAT,Trip.TRAIN]:return
	elif deck==2 or ducked or (deck in [1,3] and not safe):surface="grate"
	last_boot=posmod(last_boot+randi_range(1,3),4)
	var volume:float=(-16. if surface=="loam" else -13.)+gain+randf_range(-1.6,.6)
	sound(surface+str(last_boot),volume,randf_range(.91,1.08))

func _claw(source:Vector3,gain:float):
	last_claw=posmod(last_claw+randi_range(1,3),4)
	sound("hunter"+str(last_claw),gain,randf_range(.75,1.),source)

func _change(to:String):
	screen=to
	net.accepting=to in ["main","join","lobby"]
	if not automated:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if to in ["play","kill"] else Input.MOUSE_MODE_VISIBLE
	if to!="play":
		sprinting=false
		sprint_held=false
		holds=0
		sliding=false
		movement=Vector2.ZERO
		pact.clear()

	if physical_mode and to not in ["pair","play"]:
		ClassDB.class_call_static("TwinKeys","stop_input")
		physical_mode=false
	if layout=="twins" and mode=="local" and to in ["pair","play"]:
		physical_mode=true
	hud.refresh()

func command(action:String,step:=1):
	sound("click",-16.,1.15)
	match action:
		"host","join":
			if not net.available:
				hud.tip("Steam starten, anmelden und Doppelpuls neu öffnen.")
				return
			if action=="host":
				_change("lobby")
				net.host()
			else:
				code=""
				_change("join")
		"paste":
			var id:=DisplayServer.clipboard_get().strip_edges()
			if id.is_valid_int() and id.length()<=19: code=id
			else: hud.tip("Die Zwischenablage enthält keine Lobby-ID.")
		"connect":
			if code.length()<12 or int(code)<=0:
				hud.tip("Gib die vollständige Lobby-ID ein.")
				return
			_change("lobby")
			net.join(int(code))
		"copy":
			DisplayServer.clipboard_set(str(net.lobby))
			hud.tip("Lobby-ID kopiert.")
		"invite": net.invite()
		"toggle","difficulty":
			if action=="toggle": checkpoints=not checkpoints
			else:difficulty=posmod(difficulty+step,LEVELS.size())
			if mode!="guest" and net.connected: net.send(["check",int(checkpoints),difficulty])
			hud.refresh()
		"begin":
			if net.hosting and net.connected:
				mode="host"
				_new_run()
		"local","help": _change(action)
		"settings":
			back=screen
			_change("settings")
		"sensitivity","volume","quality","fullscreen","sway":
			var i:=["sensitivity","volume","quality","fullscreen","sway"].find(action)
			if i==0: preferences[i]=clampf(preferences[i]+step*.1,.2,3.)
			elif i==1: preferences[i]=clampf(preferences[i]+step*.05,0.,1.)
			else: preferences[i]=1.-preferences[i]
			_apply_settings()
			var cfg:=ConfigFile.new()
			for j in 5: cfg.set_value("game",str(j),preferences[j])
			cfg.save("user://settings.cfg")
		"settings_back": _change(back)
		"shared","pad","pads","twins":
			pads=Input.get_connected_joypads()
			if (action=="pad" and pads.is_empty()) or (action=="pads" and pads.size()<2):
				hud.tip("Bitte zuerst die benötigten Controller verbinden.")
				return
			if action=="twins" and not ClassDB.class_exists("TwinKeys"):
				hud.tip("Zwei Tastaturen sind nur im Windows-Build verfügbar.")
				return
			mode="local"
			layout=action
			keyboards.clear()
			if layout=="twins": _change("pair")
			else: _local_ready()
		"continue":
			if screen=="won": _new_run()
			else:
				retries+=1
				vitality=100
				_launch(deck if checkpoints else 0,checkpoint_m if checkpoints else 0.)
		"resume": _pause(false)
		"leave","home":
			net.leave()
			mode=""
			layout="shared"
			if deck!=1 or room: _build(1,true)
			checkpoints=false
			_change("main")
		"exit": _shutdown()

func _on_link():
	if net.hosting and net.connected: net.send(["check",int(checkpoints),difficulty])
	if screen not in ["play","kill","pause","dead","won","next"] and net.accepting:
		_change("lobby")

func _on_drop(reason:String):
	command("home")
	hud.tip(reason)


func _local_ready():
	_new_run()

func _new_run():
	lessons=0
	vitality=100
	elapsed=0.
	matches=0
	clashes=0
	retries=0
	_launch(0)

func _launch(index:int,spawn:=0.):
	round_id+=1
	sent_ready=mode!="host"
	if mode=="host":
		net.send(["start",round_id,index,spawn,int(checkpoints),elapsed,matches,clashes,retries,difficulty,lessons,vitality])
	_start(index,spawn)

func _start(index:int,spawn:float):
	if deck!=index or (not room and ROOMS.has(index)):_build(index)
	runner=Trip.ORDER.find(index)%2
	move_timeout=0.
	sync_time=0.
	checkpoint_m=spawn
	flare=false
	boss_fade=0.
	pact.clear()
	actors.swing=0.
	for h in actors.hands:h.visible=false
	age=0.
	yaw=0.
	pitch=0.
	movement=Vector2.ZERO
	strider=0.
	footstep=0.
	walk_rate=0.
	jumps=0.
	holds=0
	sliding=false
	tutorial=0
	hurt=0.
	scare=0.
	fall_speed=0.
	falling=false
	fall_death=false
	landing=0.
	# A forest checkpoint lies beyond the bridge. Do not replay all prior sounds.
	moment=6. if deck==0 and spawn>33. else 0.
	climb=0.
	ducked=false
	eye_height=1.57
	shake=0.
	stumble=0.
	feedback_cd=0.
	flash_time=0.
	safe=spawn==0. and deck in [1,3,4]
	active=spawn>0. and deck<5
	powered=5. if active else 0.
	armed=false
	loaded=false
	health=3
	recoil=0.
	pump=0.
	stun=0.
	stamina=1.
	sprinting=false
	sprint_held=false
	winded=false
	recovery=0.
	next_sting=randf_range(60.,76.)+spawn
	start_fade=2.75 if deck==0 and spawn==0 else .0
	chill=0.
	lightning=0.
	later_sound=0.
	next_echo=randf_range(8.,13.)
	curtain=0.
	spacing=21.
	threat=0.
	steps=0.
	kill_time=0.
	scare_time=0.
	breath_time=0.
	beat_time=0.
	notice_time=0.
	last_seq=-1
	seq=0
	hurdle=[]
	next_scare=0.
	if room:
		pos=Vector3.ZERO
		monster=Vector3.ZERO
		world.begin(self,spawn)
	else:
		pos=world.trail(-20. if safe and deck!=4 else spawn)
		if deck==0:
			world.hunt.begin(spawn)
			if spawn==0:pos=world.trail(Forest.START)
		monster=world.trail(-pos.z-spacing)
		if expedition:world.begin(self,spawn)
	desired_pos=pos
	desired_monster=monster
	desired_look=Vector2(yaw,pitch)
	packet_size=BASE_PACKET+(world.state().size() if room else (14 if expedition else (7 if deck==0 else 0)))
	story_time=0.
	if spawn<=0 and expedition and deck<12:
		var hints:PackedStringArray=["Grünes Licht   ·   Luft","W / S   Fahrt     L / R   Weiche","L   Flasche werfen"]
		story_line=hints[deck-9]
		if story_line!="":story_time=4.6
	_change("play")
	if deck==0:sound("breath",-13,.87)
	elif not room:sound("switch",-8,.73)

func level_title()->String:
	return "%02d   /   %s"%[Trip.ORDER.find(deck)+1,Trip.title(deck)]

func local_key(hand:int) -> String:
	return ({"pad":["LB + L","RB + R"],"pads":["LB","RB"],"twins":["Q","E"],"shared":["Q + L","E + R"]}[layout])[hand-1]

func _notice(label:String):
	notice=label
	notice_time=1.65


func lesson_key(kind:int)->String:
	var jump:=kind==1
	if mode!="local":return "LEERTASTE" if jump else "SHIFT"
	match layout:
		"shared":return "LEERTASTE + ENTER" if jump else "SHIFT + STRG"
		"pads":return "A" if jump else "X"
		"pad":return "A + LEERTASTE" if jump else "X + SHIFT"
	return "LEERTASTE" if jump else "SHIFT"

func _unlocked(which:int)->bool:
	return deck!=0 or lessons&which!=0 or -pos.z>=(10. if which==1 else 48.)

func _hold(id:int,down:bool):
	if screen!="play" or id not in [0,1] or not sent_ready:return
	var bit:=1<<id
	if (holds&bit!=0)==down:return
	if down:holds|=bit
	else:holds&=~bit
	if mode=="guest":
		net.send(["hold",round_id,int(down)])
	else:
		_update_slide()
		if mode=="host":_snapshot(true)

func _update_slide():
	var was:=sliding
	sliding=holds==3 and _unlocked(2) and jumps<=0 and not armed and not falling
	if sliding and not was:_event(7)

func _input(e:InputEvent):
	if not is_node_ready() or leaving: return
	var key:bool=e is InputEventKey and e.pressed and not e.echo
	var joy:bool=e is InputEventJoypadButton and e.pressed
	if (key and e.keycode==KEY_ESCAPE) or (joy and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]):
		match screen:
			"play": _pause(true)
			"pause": _pause(false)
			"settings": _change(back)
			"pair": _change("local")
			"main","kill": pass
			_: command("leave")
		return
	if screen!="play":
		if screen=="join" and key:
			if e.ctrl_pressed and e.keycode==KEY_V: command("paste")
			elif e.keycode==KEY_BACKSPACE: code=code.left(maxi(code.length()-1,0))
			elif e.unicode>=48 and e.unicode<=57 and code.length()<19: code+=char(e.unicode)
			elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]: command("connect")
			else: hud.handle(e)
		else: hud.handle(e)
		return
	if e is InputEventKey and not e.echo and (mode!="local" or layout in ["shared","pad"]):
		var codepoint:int=e.keycode if e.keycode else e.physical_keycode
		var shared:=mode=="local" and layout=="shared"
		var user:=0 if mode=="host" or shared else 1
		if codepoint==KEY_SPACE and e.pressed:_press(user,3)
		if codepoint==KEY_SHIFT:_hold(user,e.pressed)
		if shared and codepoint==KEY_ENTER and e.pressed:_press(1,3)
		if shared and codepoint==KEY_CTRL:_hold(1,e.pressed)
	if e is InputEventJoypadButton and (mode!="local" or layout in ["pad","pads"]):
		var idx:=pads.find(e.device) if mode=="local" else int(mode=="guest")
		if idx==0 or (idx==1 and (mode=="guest" or layout=="pads")):
			if e.button_index==JOY_BUTTON_A and e.pressed:_press(idx,3)
			if e.button_index==JOY_BUTTON_X:_hold(idx,e.pressed)
	if e is InputEventMouseMotion and _mouse_looks():
		_look(e.relative*.00225*preferences[0])
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if mode=="local" and layout=="pads": return
		_press(0 if mode=="host" else 1,1 if e.button_index==MOUSE_BUTTON_LEFT else 2)
	if mode!="local" and joy and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_press(int(mode=="guest"),1 if e.button_index==JOY_BUTTON_LEFT_SHOULDER else 2)
	if mode!="local": return
	if key and layout=="shared" and e.physical_keycode in [KEY_Q,KEY_E]:
		_press(0,1 if e.physical_keycode==KEY_Q else 2)
	if joy and layout in ["pad","pads"] and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		var id:=pads.find(e.device)
		if id==0 or (id==1 and layout=="pads"):
			_press(id,1 if e.button_index==JOY_BUTTON_LEFT_SHOULDER else 2)

func _raw_input():
	if not physical_mode: return
	for count in 64:
		var event:int=ClassDB.class_call_static("TwinKeys","poll_key")
		if event==0: break
		if event<0:
			_change("local")
			hud.tip("Tastaturen nicht erkannt. Versucht den gemeinsamen Modus.")
			return
		var device:=event>>3
		var button:=event&7
		if screen=="pair":
			if button==1 and device not in keyboards:
				keyboards.append(device)
				sound("click")
				if keyboards.size()==2: _local_ready()
		elif screen=="play" and device in keyboards:
			var id:=keyboards.find(device)
			if button in [4,5]:_hold(id,button==4)
			else:_press(id,button)

func _look(delta:Vector2):
	yaw=wrapf(yaw-delta.x,-PI,PI)
	pitch=clampf(pitch-delta.y,-1.34,1.34)

func _stick(device:int,x:int,y:int) -> Vector2:
	var s:=Vector2(Input.get_joy_axis(device,x),Input.get_joy_axis(device,y))
	return s.normalized()*clampf((s.length()-.18)/.82,0.,1.)

func local_runner()->bool:
	return (mode=="host" and runner==0) or (mode=="guest" and runner==1)

func _mouse_looks()->bool:
	if mode=="local":
		if layout=="pads":return false
		return layout=="twins" or runner==0
	return not local_runner()

func role_line()->String:
	if mode!="local":
		if local_runner():return "DU STEUERST" if deck in [7,10,13,18] else "DU LÄUFST"
		return "DU SCHAUST"
	var move:="STEUERN" if deck in [7,10,13,18] else "LAUFEN"
	if layout=="pads":return "P%d  %s     ·     P%d  BLICK"%[runner+1,move,2-runner]
	if layout=="pad":
		return ("P1  "+move+"     ·     P2  MAUS") if runner==0 else ("P2  WASD     ·     P1  RECHTER STICK")
	return "P1  WASD     ·     P2  BLICK" if runner==0 else "P2  PFEILE     ·     P1  BLICK MIT WASD"

func sprint_key()->String:
	if mode!="local":return "STRG / L3"
	if layout=="pads" or (layout=="pad" and runner==0):return "L3"
	if layout=="shared":return "ALT" if runner==0 else "ENDE / NUM 0"
	return "STRG"

func _axes(right:Key,left:Key,down:Key,up:Key)->Vector2:
	return Vector2(float(Input.is_physical_key_pressed(right))-float(Input.is_physical_key_pressed(left)),float(Input.is_physical_key_pressed(down))-float(Input.is_physical_key_pressed(up))).limit_length()

func _controls(dt:float):
	if automated:return
	var local:=mode=="local"
	var analog_look:=Vector2.ZERO
	if local or local_runner():
		movement=_axes(KEY_D,KEY_A,KEY_S,KEY_W)
		sprint_held=Input.is_key_pressed(KEY_CTRL)
		if local and layout in ["twins","shared"]:
			if runner==1:
				analog_look=movement
				movement=_axes(KEY_RIGHT,KEY_LEFT,KEY_DOWN,KEY_UP)
			elif layout=="twins":analog_look=_axes(KEY_RIGHT,KEY_LEFT,KEY_DOWN,KEY_UP)
			if layout=="shared":
				sprint_held=Input.is_key_pressed(KEY_ALT) if runner==0 else (Input.is_key_pressed(KEY_END) or Input.is_key_pressed(KEY_KP_0))
		elif local and (layout=="pads" or (layout=="pad" and runner==0)):
			movement=_stick(pads[runner],JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
			sprint_held=Input.is_joy_button_pressed(pads[runner],JOY_BUTTON_LEFT_STICK)
		elif not local and Input.get_connected_joypads().size()>0:
			var pad:=Input.get_connected_joypads()[0]
			var stick:=_stick(pad,JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
			if stick.length()>.12:movement=stick
			sprint_held=sprint_held or Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_STICK)
	if local and (layout=="pads" or (layout=="pad" and runner==1)):
		analog_look=_stick(pads[1-runner],JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	elif not local and not local_runner() and Input.get_connected_joypads().size()>0:
		analog_look=_stick(Input.get_connected_joypads()[0],JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	if analog_look!=Vector2.ZERO:_look(analog_look*dt*2.52*preferences[0])

# A dropped stream of movement samples must never leave the body running.
func _expire_movement(dt:float):
	move_timeout=maxf(0.,move_timeout-dt)
	if move_timeout<=0.:
		movement=Vector2.ZERO
		sprint_held=false

func _pause(on:bool):
	if mode=="guest":
		net.send(["pause",round_id,int(on)])
		return
	if mode=="host": net.send(["paused",round_id,int(on)])
	_change("pause" if on else "play")

func window_ms(hand:=0)->int:
	return WINDOWS[difficulty][2 if armed else (1 if hand==3 else 0)]

func _aim()->Vector3:
	var facing:float=yaw+world.heading if deck==7 else yaw
	return Basis.from_euler(Vector3(pitch,facing,0))*Vector3.FORWARD

func _looking(point:Vector3,radius:float)->bool:
	var v:=point-(pos+Vector3.UP*eye_height)
	return v.dot(_aim())>0 and (v-_aim()*v.dot(_aim())).length()<=radius

func _focus()->int:
	if armed:return 4
	if room and deck==5:return 0
	if room or expedition:return world.target(self)
	if safe and deck!=2:
		if deck in [1,3] and not flare and pos.distance_to(world.targets[1])<3.35 and _looking(world.targets[1],1.08):return 7
		var obj:=goal()
		if pos.distance_to(obj)<3.35 and _looking(obj,1.14):
			return 3 if deck==4 else 1
		return 0
	if deck<4 and -pos.z>=Course.LENGTH[deck]-3.54 and absf(pos.x)<2. and _aim().z<-.44:return 2
	return 0

func goal()->Vector3:
	if room:return pos+Vector3.UP*eye_height+_aim()*2.
	if expedition:return world.trail(-pos.z+4.25)+Vector3.UP*1.35
	if deck==4: return monster+Vector3.UP*1.42 if armed else world.gun.position
	if safe and deck!=2:return world.targets[0]
	var d:=minf(-pos.z+4.25,Course.LENGTH[deck])
	var off:=0.
	if not hurdle.is_empty() and hurdle[0]+pos.z<10.:
		if hurdle[1]=="left": off=-1.87
		if hurdle[1]=="right": off=1.87
	if not is_zero_approx(off):
		return Vector3(world.road(hurdle[0])+off,1.32,-hurdle[0]-1.4)
	if not hurdle.is_empty() and hurdle[1]=="duct" and hurdle[0]+pos.z<7.:
		return world.trail(hurdle[0])+Vector3.UP*1.50
	if ducked: d=-pos.z+1.72
	return world.trail(d,off)+Vector3.UP*1.32

func _press(id:int,hand:int):
	if screen!="play" or not sent_ready or curtain>0 or health<=0:return
	var target:=_focus()
	if scare>0 or falling or health<=0:return
	# Each rower operates one physical oar. A separate packet prevents a
	# late stroke at the lock from being counted as a vote on the pull ring.
	if deck==7 and target==10 and hand!=3:
		if id not in [0,1] or hand!=id+1:return
		if mode=="guest":net.send(["oar",round_id])
		elif world.row(self,id) and mode=="host":_snapshot(true)
		return
	if hand==3:
		if deck in [1,6,7] or (expedition and not world.can_jump()):return
		if armed or not _unlocked(1) or jumps>0 or ducked or sliding or climb>0:return
		target=8
	elif target==0 and (room or expedition):return
	elif target==0 and not _unlocked(2) and pact.state!=Consensus.Result.WAITING:
		return
	if mode=="guest":
		net.send(["press",round_id,hand,yaw,pitch])
		if pact.state!=Consensus.Result.WAITING or pact.votes[1]!=0:
			pact.press(1,hand,target,Time.get_ticks_msec(),window_ms(hand))
		sound("click",-16)
		return
	var result:=pact.press(id,hand,target,Time.get_ticks_msec(),window_ms(hand))
	if pact.state==Consensus.Result.WAITING:sound("click",-14,1. if hand==1 else 1.22)
	if pact.state in [Consensus.Result.CONFLICT,Consensus.Result.MOVED]:
		clashes+=1
		_event(1)
	if result:
		matches+=1
		if not armed and hand!=3:_event(2+result)
		_action(result,target)
	if mode=="host": _snapshot(true)

func _action(hand:int,target:int):
	if target>=10 and (room or expedition):
		world.act(self,hand)
		return
	match target:
		1:
			if hand!=(1 if deck==1 else 2):
				_event(1)
				return
			safe=false
			active=true
			powered=.001
			spacing=22.
			monster=world.trail(-26.)
			stun=2.7
			_event(10)
		2:
			if hand==2:
				curtain=.001
				_event(11)
		3:
			if hand!=2:
				_event(1)
				return
			safe=false
			armed=true
			loaded=true
			active=true
			monster=Vector3(0,0,-34.)
			stun=2.4
			_event(12)
		7:
			if hand==1:
				flare=true
				_event(26)
			else:_event(1)
		4: _fire(hand)
		8:_jump()

func _jump():
	if jumps<=0 and not ducked and not sliding and climb<=0 and not falling:
		jumps=Course.DURATION
		_event(6)

func on_target()->bool:
	return armed and health>0 and boss_fade<=0 and (_looking(monster+Vector3.UP*1.42,.51) or _looking(monster+Vector3.UP*1.88,.27))

func _fire(hand:int):
	if pump>.0 or recoil>.14 or (hand==1 and boss_fade>0.):return
	if hand==2:
		if not loaded:
			loaded=true
			pump=.54
			_event(14)
		return
	if not loaded:
		_event(21)
		return
	loaded=false
	recoil=.33
	if on_target():
		health-=1
		stun=1.65
		if health>0:
			boss_fade=.89
			var flank:float=5.43 if health==2 else -5.43
			var offset:float=-10. if health==2 else 8.
			if pos.z+offset < -35. or pos.z+offset>5.:offset=-offset
			monster=Vector3(flank,0,pos.z+offset)
			_event(17)
		else:
			kill_time=0.
			steps=0.
			_event(18)
	else:_event(16)

func _event(id:int):
	if mode=="host":net.send(["effect",round_id,id])
	match id:
		1: sound("fault",-11.)
		3,4: actors.reach(id-2)
		6: _boot(-2.)
		7: _boot(-4.)
		8:
			shake=.29
			sound("switch",-8,.69)

		9:
			sound("switch",-12,.71)
		10:
			scare=.78
			shake=.57
			sound("switch",-5,.8)
			sound("snarl",-3.4,.91)
			pact.clear()
		11:
			sound("switch",-6,.72)
			shake=.21
		12:
			sound("switch",-7,.9)
			sound("shriek",-7,.77)

		14: sound("switch",-8,1.26)
		16,17,18:
			sound("blast",-4.,.82)
			flash_time=.16
			shake=.29
			if id==18:sound("shriek",-7,.62)
		20:sound("sight",-6,.81,pos+Vector3.BACK*4.)
		21:sound("click",-16,.72)
		23:
			_notice("Checkpoint")
			sound("click",-10.,.79)
		26:
			sound("click",-8)

		28:
			notice_time=0.
			sound("switch",-12,.72)

		27:
			flash_time=.31
			sound("blast",-5)

		24:
			_boot(2.)
			footstep=strider+TAU*.74
		25:
			sound("knock",-7.,.74,monster)
			shake=.32

		29:sound("sight",-9,.77,pos+Vector3(-3,1,-1))
		30:
			sound("knock",-7,.58)
			shake=.19
		31:
			shake=.51
			sound("snarl",-2.8,.96)
		32:
			sound("knock",-6,.72)
			shake=.31
		33:sound("switch",-12,1.12)
		34:sound("click",-12,.81)
		35:sound("loam2",-22.,.63)
		36:sound("breath",-16,1.45)
		37:
			if expedition:world.throw_bottle(self)

		38:sound("fault",-10,.86)
		39:sound("sight",-6,1.16,pos+Vector3(1.,1.,-3.))
		40:sound("breath",-11.,1.4)
		41:sound("switch",-14,.91)
		42:sound("sight",-4.,.96,pos+Vector3(2.,1.,-4.))
		43:
			sound("knock",-6.,.46)
			shake=.2
		44:
			direction=-direction
			_claw(pos+Vector3(3.2*direction,.5,1.7),-6.)
		45:
			chill=randf_range(.78,1.48)
			sound("breath",-12.,.74,pos+Vector3(.32,1.57,.6))
		46:
			lightning=.72
			later_sound=randf_range(.43,1.42)
		47:sound("breath",-12.,1.1)
		48:
			sound("knock",-7.,.68,pos+Vector3.BACK*2.)
			sound("breath",-12.,.81)
			lightning=.48

		49:
			lightning=.65
			shake=.38
			sound("snarl",-2.,1.09)
		50,51,52:
			if deck==0:
				sound("knock",-2.5,.57,world.trail(world.hunt.TREES[id-50])+Vector3.UP*2.)
		53,54,55:
			if deck==0:
				sound("timber",.5,1.,world.trail(world.hunt.TREES[id-53])+Vector3.UP)
		56:shake=.43
		57:sound("sight",-8.,.77)
		60:sound("phone",-4.,.97,Vector3(10,1,-20))
		61,62:
			if deck==7:
				var side:=Vector3(-1.64 if id==61 else 1.64,.18,-.64).rotated(Vector3.UP,world.heading)
				sound("oar",-4.,randf_range(.89,1.08),pos+side)
		63:sound("wake",-5.,.85)
		64:
			sound("switch",-8.,.51)
			sound("knock",-8.,.54)
		65:sound("wake",-9.,.52)
		66:sound("hull",-11.,1.24)
		67:sound("hull",-5.,.88)
		68:
			sound("hull",-1.,1.)
			sound("wake",-3.5,1.16)
		69:sound("click",-3.,.61,world.BELL if deck==7 else pos)
		70:sound("knock",-3.5,.87,Vector3(18.,4.69,-104.36))
		71:sound("icecrack",-5.,.87,pos+Vector3(1.,2.,-3.))
		72:sound("rack",-3.,1.)
		73:sound("breath",-9.,.66,pos+Vector3(.32,1.52,1.26))
		74:
			sound("icecrack",-2.,.69)
			shake=.23
		75:sound("breath",-13.,1.38)
		76:sound("knock",-4.,1.23,Vector3(-2.9,4.68,-19.5))
		77:sound("knock",-2.,.57,Vector3(0.,1.86,-129.))

func _end(to:String):
	if mode=="host":net.send(["end",round_id,["kill","dead","won"].find(to),elapsed,matches,clashes])
	_change(to)
	if to=="kill":
		if mode=="guest" and deck==7:
			monster=desired_monster
			pos=desired_pos
		kill_time=0.
		shake=.47
		sound("snarl",-1.,1.)
	elif to=="dead":sound("beat",-12,.73)

func _packet(p:Array):
	if p.size()<2:return
	if p[0]=="check" and p.size()==3 and not net.hosting and screen=="lobby":
		difficulty=clampi(int(p[2]),0,2)
		checkpoints=bool(p[1])
		return
	if p[0]=="start" and p.size()==12 and not net.hosting and int(p[2]) in Trip.ORDER and screen in ["lobby","play","pause","dead","won"]:
		if mode=="guest" and p[1]<=round_id:return
		mode="guest"
		round_id=int(p[1])
		checkpoints=bool(p[4])
		elapsed=p[5]
		matches=int(p[6])
		clashes=int(p[7])
		retries=int(p[8])
		difficulty=clampi(int(p[9]),0,2)
		lessons=int(p[10])
		vitality=int(p[11])
		sent_ready=true
		_start(int(p[2]),p[3])
		net.send(["ready",round_id])
		return
	if int(p[1])!=round_id:return
	if mode=="host":
		if p[0]=="ready":sent_ready=true
		if p[0]=="pause" and p.size()==3 and screen in ["play","pause"]:_pause(bool(p[2]))
		if screen!="play":return
		if runner==1 and sent_ready and p[0]=="move" and p.size()==6 and p[2]>last_seq:
			last_seq=int(p[2])
			movement=Vector2(clampf(p[3],-1.,1.),clampf(p[4],-1.,1.)).limit_length()
			sprint_held=p[5]==1
			move_timeout=.32
		if runner==0 and p[0]=="look" and p.size()==5 and p[2]>last_seq:
			last_seq=int(p[2])
			yaw=wrapf(p[3],-PI,PI)
			pitch=clampf(p[4],-1.34,1.34)
		if p[0]=="hold" and p.size()==3:_hold(1,bool(p[2]))
		if p[0]=="oar" and p.size()==2 and deck==7 and sent_ready and curtain<=0 and _focus()==10:
			if world.row(self,1):_snapshot(true)
		if p[0]=="press" and p.size()==5 and int(p[2]) in [1,2,3]:
			if deck==7 and _focus()==10:return
			if runner==0:
				yaw=wrapf(p[3],-PI,PI)
				pitch=clampf(p[4],-1.34,1.34)
			_press(1,int(p[2]))
	elif mode=="guest":
		match p[0]:
			"paused":
				if p.size()==3:_change("pause" if p[2] else "play")
			"end":
				if p.size()==6 and int(p[2]) in range(3):
					elapsed=p[3]
					matches=int(p[4])
					clashes=int(p[5])
					_end(["kill","dead","won"][int(p[2])])
			"effect":
				if p.size()==3:_event(int(p[2]))
			"sync":
				if screen=="play" and p.size()==packet_size and p[2]>last_seq:_read_state(p)

func _snapshot(reliable:=false):
	seq+=1
	var packet:=["sync",round_id,seq,pos.x,pos.y,pos.z,monster.x,monster.y,monster.z,int(active),stun,steps,threat,elapsed,pact.state,pact.votes[0],pact.votes[1],pact.remaining,strider,walk_rate,age,eye_height,int(safe),powered,stamina,int(sprinting),curtain,int(armed),int(loaded),health,recoil,pump,kill_time,spacing,checkpoint_m,climb,int(ducked),int(flare),boss_fade,jumps,holds,int(sliding),lessons,tutorial,vitality,hurt,scare,int(falling),int(fall_death),moment,landing,yaw,pitch]
	if deck==0:packet.append_array(world.hunt.state())
	elif room or expedition:packet.append_array(world.state())
	net.send(packet,reliable)

func _read_state(p:Array):
	if int(p[14]) not in range(6) or int(p[15]) not in range(4) or int(p[16]) not in range(4):return
	last_seq=int(p[2])
	desired_pos=Vector3(p[3],p[4],p[5])
	desired_monster=Vector3(p[6],p[7],p[8])
	if not active:monster=desired_monster
	active=bool(p[9])
	stun=p[10]
	steps=p[11]
	threat=p[12]
	elapsed=p[13]
	pact.state=int(p[14])
	pact.votes=[int(p[15]),int(p[16])]
	pact.remaining=p[17]
	strider=p[18]
	walk_rate=p[19]
	age=p[20]
	eye_height=p[21]
	safe=bool(p[22])
	powered=p[23]
	stamina=p[24]
	sprinting=bool(p[25])
	curtain=p[26]
	armed=bool(p[27])
	loaded=bool(p[28])
	health=int(p[29])
	recoil=p[30]
	pump=p[31]
	kill_time=p[32]
	spacing=p[33]
	checkpoint_m=p[34]
	climb=p[35]
	ducked=bool(p[36])
	flare=bool(p[37])
	boss_fade=p[38]
	jumps=p[39]
	holds=int(p[40])
	sliding=bool(p[41])
	lessons=int(p[42])
	tutorial=int(p[43])
	vitality=int(p[44])
	hurt=p[45]
	scare=p[46]
	falling=bool(p[47])
	fall_death=bool(p[48])
	moment=p[49]
	landing=p[50]
	if runner==1:desired_look=Vector2(wrapf(p[51],-PI,PI),clampf(p[52],-1.34,1.34))
	if deck==0:
		var old_phase:int=world.hunt.phase
		world.hunt.read_state(p.slice(BASE_PACKET))
		if old_phase!=world.hunt.phase:monster=desired_monster
	elif room or expedition:world.read_state(p.slice(BASE_PACKET))

func _tutorial():
	if deck!=0:return
	var d:float=-pos.z
	if d>=10. and d<25.5 and not lessons&1:
		lessons|=1
		tutorial=1
	elif d>=48. and d<61.6 and not lessons&2:
		lessons|=2
		tutorial=2
	if (tutorial==1 and d>=25.5) or (tutorial==2 and d>=61.6):tutorial=0

func _damage(amount:int,from_fall:=false):
	if vitality<=0:return
	vitality=maxi(0,vitality-amount)
	hurt=.52
	shake=.32
	if vitality<=0:
		fall_death=from_fall
		if mode=="host":_snapshot(true)
		_end("dead" if from_fall else "kill")

func _move(dt:float):
	_update_slide()
	if climb<=0 and sliding and not ducked and not hurdle.is_empty() and hurdle[1]=="duct" and absf(hurdle[0]+pos.z)<2.6:
		if absf(pos.x-world.road(hurdle[0]))<=1.36:
			climb=.78
			climb_d=hurdle[0]
			_event(9)
	var old:=pos
	var dir:=Basis(Vector3.UP,yaw)*Vector3(movement.x,0,movement.y)
	var rate:=5.28 if deck==0 else 5.72
	if safe or armed:rate=4.07
	if deck==0 and not active:rate=3.24
	if sprinting:rate*=1.43
	if sliding:rate=3.97
	if ducked:rate=3.68 if sliding else 0.
	var next:Vector3=pos+dir*rate*dt*(.16 if stumble>0 else 1.)
	var d:float=-next.z
	var prev:float=-pos.z
	if Course.on_belt(deck,prev) and jumps<=0:
		next.x-=dt*Course.BELT_SPEED
	if deck==4:
		next.x=clampf(next.x,-6.84,6.84)
		next.z=clampf(next.z,-36.5,6.2)
		if absf(next.x)<1.61 and absf(next.z+9.)<.85:
			if absf(pos.x)>=1.61:next.x=pos.x
			else:next.z=pos.z
		pos=next
	elif climb>0.:
		if not sliding:
			walk_rate=0.
			return
		climb=maxf(0.,climb-dt)
		var k:=1.-climb/.78
		pos=pos.lerp(world.trail(climb_d+.67),minf(1.,dt/maxf(.001,climb)))
		eye_height=1.56+sin(k*PI)*.21
		if climb<=0:
			ducked=true
			eye_height=1.68
	else:
		var min_d:float=Forest.START-1. if deck==0 else (-22. if deck in [1,3] else -5.)
		d=clampf(d,min_d,Course.LENGTH[deck]-1.77)
		if deck in [1,3] and (safe or powered<1.16):d=minf(d,-1.23)
		if deck==2 and safe:d=maxf(d,Course.HAZARDS[2][0][0]+.59)
		if deck in [1,3] and absf(d)<.83 and absf(next.x)>1.64:
			if absf(prev)>.82:d=prev
			else:next.x=pos.x
		if deck==0:
			next=world.slide(pos,next-pos)
			d=-next.z
		else:
			if d<0 and deck in [1,3]:
				for side in [-3.,3.]:
					for z in [6.,17.]:
						if absf(next.x-side)<1.41 and absf(d+z)<1.41:
							if absf(pos.x-side)>=1.41:next.x=pos.x
							else:d=prev
			var width:float=world.width(d)
			var center:float=world.road(d)
			if absf(next.x-center)>width:
				# Running straight into the outside of a bend requires steering.
				if absf(pos.x-center)>width:
					d=lerpf(prev,d,.28 if absf(dir.z)>.65 else 0.)
				next.x=clampf(next.x,world.road(d)-world.width(d),world.road(d)+world.width(d))
		var duct:=Course.duct_at(deck,prev)
		var air:=0.
		if jumps>0:
			jumps=maxf(0.,jumps-dt)
			var u:=1.-jumps/Course.DURATION
			air=4.*Course.HEIGHT*u*(1.-u)
			if jumps<=0:_event(24)
		var crouch:=sliding
		for h in Course.HAZARDS[deck]:
			var offset:float=next.x-world.road(h[0])
			if absf(d-h[0])>1.3: continue
			var passed:bool=prev>=h[0]
			var blocked:=false
			match h[1]:
				"jump": blocked=air<.49 and not passed
				"duck":
					if absf(prev-h[0])<.74 and not crouch:
						d=prev
						next.x=pos.x
						crouch=true
					blocked=not crouch
				"left": blocked=offset>-.79
				"right": blocked=offset<.79
				"duct": blocked=duct.is_empty()
			if blocked and absf(d-h[0])<.74:
				if absf(prev-h[0])<.74:
					next.x=pos.x
				else:
					d=h[0]+(.75 if passed else -.75)
					if not passed and feedback_cd<=0. and h[1]!="duct" and jumps<=0 and tutorial==0:
						stumble=.24
						feedback_cd=1.38
						_event(8)
			if h[1]=="jump" and passed and d<h[0]+.58:air=maxf(air,.45)
		# The far edge is a drop. Re-entering from the back would put the
		# camera in the sill, so backtracking stops there.
		for h in Course.HAZARDS[deck]:
			if h[1]=="duct" and prev>h[2]+.35:d=maxf(d,h[2]+.37)
		pos=world.trail(d,next.x-world.road(d))
		ducked=not Course.duct_at(deck,d).is_empty()
		var height:float=1.64 if ducked else (.66 if crouch else 1.57+air)
		eye_height=lerpf(eye_height,height,1.-exp(-dt*23))
	walk_rate=old.distance_to(pos)/maxf(dt,.00001)
	_stride(dt)

func _stride(dt:float):
	# A complete phase is one planted foot. Both hands follow the same clock
	# at half speed, so a full swing takes a left and a right step.
	var cadence:=minf(walk_rate*.86,1.39+.273*walk_rate)
	strider+=dt*TAU*minf(3.55,cadence)

func _chase(dt:float):
	var d:float=-pos.z
	# The first ventilation hatch locks behind the players. They can stop
	# in the duct as long as they want, until they drop onto the catwalk.
	if deck==2 and climb<=0:
		var first:Array=Course.HAZARDS[2][0]
		if not safe and ducked and d<=first[2]+.35:
			safe=true
			active=false
			threat=0.
			steps=0.
			pact.clear()
			_event(28)
		elif safe and not ducked:
			safe=false
			active=true
			monster=world.trail(d-18.)
			stun=.9
			_event(20)
	if safe:return
	if not active:
		if d<4. and (deck==0 or age<11.):return
		active=true
		monster=world.trail(d-19.)
		if deck!=0:_event(20)
	stun=maxf(0.,stun-dt)
	if deck==0:
		world.hunt.trees_step(self,d,dt)
		if world.hunt.intercept(self,d,dt):return
	if armed:
		spacing=monster.distance_to(pos)
		steps=0. if stun>0 else 2.54+(3-health)*.38
		var forward:=monster.direction_to(pos)
		var zig:=Vector3(-forward.z,0,forward.x)*sin(age*2.7)*clampf((spacing-2.)*.13,0,1)*.84
		monster+=(forward+zig)*steps*dt
		monster.x=clampf(monster.x,-6.7,6.7)
		monster.z=clampf(monster.z,-36.,6.5)
		spacing=monster.distance_to(pos)
	else:
		var md:float=-monster.z
		spacing=d-md
		var chase_speed:float=[4.42,4.52,3.83,4.79][deck]
		chase_speed*=[.84,1.,1.08][difficulty]
		if tutorial!=0:chase_speed*=.54
		if not Course.duct_at(deck,md).is_empty():chase_speed=2.57
		steps=0. if stun>0 else chase_speed+clampf((spacing-13.)*.39,0.,4.7)
		md+=dt*steps
		var middle:float=world.road(md)
		var off:=lerpf(0.,pos.x-middle,clampf(1.-spacing/6.,0.,1.))
		if deck==0 and Forest.Pursuit.in_fork(md):
			off=lerpf(world.hunt.lane*Forest.Pursuit.split(md),pos.x-middle,clampf(1.-spacing/5.,0.,1.))
		monster=world.trail(md,off)
		spacing=d-md
		if checkpoints and d>76. and checkpoint_m<1:
			checkpoint_m=[68.,66.,71.,65.][deck]
			_event(23)
		if deck==0 and checkpoints and d>165. and checkpoint_m<158.:
			checkpoint_m=160.
			_event(23)
		if deck!=0 and d>next_sting and d<Course.LENGTH[deck]-12.:
			next_sting=d+randf_range(36.,69.)
			if not ducked and climb<=0:
				if randf()<.47 and jumps<=0 and pact.state!=Consensus.Result.WAITING and tutorial==0:
					_scare(.47)
				else:_event(45)
		if flare and spacing>1.05 and spacing<4.2 and stun<=0:
			flare=false
			monster=world.trail(d-14.)
			stun=1.62
			_event(27)
	threat=clampf(1.-spacing/21.,0.,1.)
	if spacing<=1.05 and stun<=0:_end("kill")

func _scare(seconds:float):
	if age<next_scare or jumps>0 or falling or pact.state==Consensus.Result.WAITING:return
	next_scare=age+28.
	scare=seconds
	pact.clear()
	_event(31)

func _effort(dt:float):
	var free:=not ducked and not sliding and climb<=0 and not falling and not armed
	if deck==7 or (expedition and not world.can_jump()):free=false
	if stamina>=.31:winded=false
	sprinting=free and sprint_held and not winded and movement.length()>.18 and stumble<=0
	if sprinting:
		stamina=maxf(0.,stamina-dt/5.4)
		recovery=1.18
		if stamina<=0:
			winded=true
			sprinting=false
			_event(47)
	else:
		recovery=maxf(0.,recovery-dt)
		if recovery<=0:stamina=minf(1.,stamina+dt/8.2)

func _dread(dt:float):
	if room:return
	next_echo-=dt
	if next_echo<=0:
		next_echo=randf_range(14.,33.)
		if not safe and not armed and not falling and deck!=0:
			_event(44 if randf()<.47 else 45)
	if deck!=0:return
	var d:float=-pos.z
	if d>-33.:
		moment=6.
		landing=0.
		return
	if d>-72. and moment==0:
		moment=1.
		_event(46)
	if d>-52. and moment==1:
		moment=2.
		_event(44)
	# At the footbridge the sound comes first. The sighting needs the lookout
	# to actually turn around. The host synchronizes its origin and lifetime.
	if moment==2. and d< -34. and _aim().z>.81:
		moment=2.5
		monster=world.trail(d-5.8)
		landing=.86
		_event(48)
	landing=maxf(0.,landing-dt)


func _simulate(dt:float):
	age+=dt
	elapsed+=dt
	hurt=maxf(0.,hurt-dt)
	if scare>0.:
		scare=maxf(0.,scare-dt)
		return
	pact.update(Time.get_ticks_msec())
	if health<=0:
		kill_time+=dt
		if kill_time>=2.6:_end("won")
		return
	if curtain>0:
		curtain+=dt
		if curtain>1.1:_launch(Trip.next(deck))
		return
	boss_fade=maxf(0.,boss_fade-dt)
	recoil=maxf(0.,recoil-dt)
	pump=maxf(0.,pump-dt)
	if powered>0:powered+=dt
	feedback_cd=maxf(0.,feedback_cd-dt)
	stumble=maxf(0.,stumble-dt)
	_effort(dt)
	_dread(dt)
	if room or expedition:
		if room:_update_slide()
		world.advance(self,dt)
		return
	_move(dt)
	_tutorial()
	_chase(dt)

func _process(delta:float):
	if not world or leaving:return
	var dt:=minf(.065,delta)
	t+=dt
	_raw_input()
	flash_time=maxf(0,flash_time-dt)
	shake=maxf(0,shake-dt)
	if screen=="play":
		if health>0 and curtain<=0: _controls(dt)
		if mode=="host" and runner==1:_expire_movement(dt)
		if sent_ready and mode!="guest":_simulate(dt)
		if mode=="guest":
			if runner==1:
				yaw=lerp_angle(yaw,desired_look.x,1.-exp(-dt*36))
				pitch=lerpf(pitch,desired_look.y,1.-exp(-dt*36))
			pos=pos.lerp(desired_pos,1.-exp(-dt*29))
			monster=monster.lerp(desired_monster,1.-exp(-dt*24))
			if deck==7:world.heading=lerp_angle(world.heading,world.desired_heading,1.-exp(-dt*29))
		hurdle=Course.upcoming(deck,-pos.z) if deck<5 and not room else []
		if mode in ["guest","host"]:
			sync_time-=dt
			if sync_time<=0:
				sync_time=1./40.
				if mode=="guest":
					seq+=1
					if runner==1:net.send(["move",round_id,seq,movement.x,movement.y,int(sprint_held)],false)
					else:net.send(["look",round_id,seq,yaw,pitch],false)
				else:_snapshot()
		story_time-=dt
		notice_time-=dt
		breath_time-=dt
		if (threat>.44 or stamina<.48) and breath_time<=0:
			breath_time=13.
			sound("breath",-16.,1.05)
		beat_time-=dt
		if threat>.16 and beat_time<=0 and health>0:
			sound("beat",-22+threat*18.,.85+threat*.56)
			beat_time=1.09-.64*threat
		if strider>footstep:
			footstep=(floorf(strider/TAU)+1.)*TAU
			if jumps<=0 and not falling and scare<=0 and climb<=0:
				_boot(-8. if sliding else (2.9 if sprinting else 0.))
		if active and steps>0 and scare<=0:
			scare_time-=dt
			if scare_time<=0:
				scare_time=randf_range(1.76,2.32)/steps
				_claw(monster+Vector3.UP*.33,-6.+threat*3.)
		lightning=maxf(0.,lightning-dt)
		chill=maxf(0.,chill-dt)
		start_fade=maxf(0.,start_fade-dt)
		if later_sound>0:
			later_sound-=dt
			if later_sound<=0:sound("thunder",-9.5,.87)
	if screen=="kill":
		kill_time+=dt
		if kill_time>1.47 and mode!="guest": _end("dead")
	if AudioServer.get_driver_name()!="Dummy":
		var chase:=screen=="play" and active and not safe and health>0 and curtain<=0.
		if deck==8:chase=chase and world.pursuit
		if expedition:chase=chase and world.pursuing(-pos.z)
		var stress:=threat
		if deck==0 and world.hunt.phase==world.hunt.CHARGING:stress=1.
		score.mix_chase(chase,screen=="pause" or (screen=="settings" and back=="pause"),stress,scare>0. or screen=="kill",dt)
	_render(dt)

func _render(dt:float):
	var ingame:=screen in ["play","kill","pause","dead","next","won"] or (screen=="settings" and back=="pause")
	var killed:=screen=="kill" or screen=="dead"
	var urgency:=threat if ingame else 0.
	var pending:=0
	var bob:=.0
	if not ingame:
		cam.position=Vector3(-.77+sin(t*.19)*.12,1.36+.022*sin(t*.71),-1.42)
		cam.rotation=Vector3(.048+sin(t*.14)*.007,.275+.014*sin(t*.21),-.028)
		cam.fov=65.
		lamp.visible=false
		actors.stalker.visible=true
		actors.pose(t,dt,Vector3(.73,0,-6.47),cam.position,0,false,0,0.)
	elif killed:
		var k:=smoothstep(.055,.245,kill_time)
		var recoil_back:=smoothstep(.27,.53,kill_time)-smoothstep(.67,.815,kill_time)
		var where:=monster
		var diff:=Vector3(pos.x-where.x,0.,pos.z-where.z).normalized()
		if diff.length()<.1:diff=Vector3.BACK
		var shake_scale:float=preferences[4] if screen!="dead" else 0.
		var dist:=1.12-.524*k+.17*recoil_back
		cam.position=where+diff*dist+Vector3.UP*(1.75+.024*sin(t*16.)*shake_scale)
		cam.look_at(where+Vector3.UP*1.818)
		cam.rotation.z=(.038*sin(t*39.)-.098*k+.17*recoil_back)*shake_scale
		cam.fov=78.-6.*k
		lamp.visible=false
		actors.stalker.visible=true
		actors.stalker.basis=Basis.IDENTITY
		actors.pose(t,dt,where,where+diff,.0,false,deck,k)
	else:
		var sway:=minf(1.,walk_rate*.26) if jumps<=0. and not falling else 0.
		bob=(-sway*cos(strider)*(.032 if sprinting else .022)+sin(t*2.3)*.008)*preferences[4]
		cam.position=pos+Vector3.UP*(eye_height+bob)
		var kick:=recoil/.33
		var jitter:float=shake*preferences[4]
		cam.rotation=Vector3(pitch+sin(t*66)*jitter*.042+kick*.063,yaw,sway*sin(strider*.5)*(.012 if sprinting else .006)*preferences[4]+cos(t*58.)*jitter*.042)
		if deck==7:
			cam.rotation.y+=world.heading
			cam.rotation.z+=preferences[4]*world.tilt
			cam.position.y+=preferences[4]*world.keel
		cam.fov=lerpf(cam.fov,69. if armed else (83. if sprinting else 75.),minf(1.,dt*7))
		lamp.visible=true
		lamp.spot_range=23 if deck==0 else 17
		lamp.light_energy=(4.4+sin(t*12.5)*.11)*(1.-urgency*.33)
		actors.stalker.visible=(active or scare>0 or (deck==0 and landing>0)) and boss_fade<=0
		if actors.stalker.visible:
			actors.stalker.basis=Basis.IDENTITY
			actors.pose(t,dt,monster,pos,steps,stun>0,deck,0.)
			if health<=0:
				var fall:=smoothstep(.05,1.2,kill_time)
				actors.stalker.position.y+=.16*fall
				actors.stalker.rotate_object_local(Vector3.RIGHT,fall*PI*.49)
				actors.aura.light_energy*=1.-fall
			elif scare>0:
				var p:float=scare
				var face:=cam.position+_aim()*(.64+p*1.23)-Vector3.UP*1.76
				actors.pose(t,0.,face,pos,2.,false,deck,.83)
			elif deck==0 and landing>0 and moment==2.5:
				var rush:=smoothstep(.17,.8,.86-landing)
				var behind:=monster.lerp(pos,.83*rush)
				actors.pose(t,dt,behind,pos,5.6,false,deck,.52*rush)
			elif not room and deck<4 and not Course.duct_at(deck,-monster.z).is_empty():
				actors.stalker.position.y=1.05
				actors.stalker.scale.y=.54
			else:actors.stalker.scale=Vector3.ONE
		if pact.state==Consensus.Result.WAITING:pending=maxi(pact.votes[0],pact.votes[1])
	var flash:=clampf(flash_time/.16,0.,1.)
	flashlamp.light_energy=flash*17.+(.072 if killed else (.104 if ingame else 0.))
	var playing:=screen=="play"
	var stride:=1.4 if sprinting and walk_rate>.2 else minf(walk_rate*.155,.86)
	if sliding or ducked or jumps>0. or falling:stride*=.24
	actors.show_hands(playing,t,dt,bob,cos(strider*.5)*stride,pending)
	weapon.visible=playing and armed
	if weapon.visible:
		var cycle:=sin(pump/.54*PI)
		weapon.position=Vector3(.145,-.143+bob-.057*cycle,-.32+recoil*.29)
		weapon.rotation=Vector3(.046+recoil*.67-cycle*.28,.115,-.04-.18*cycle)
		actors.hands[0].position=Vector3(.074,-.218,-.51+cycle*.125)
		actors.hands[0].rotation=Vector3(.42,-.22,-1.98)
		actors.hands[1].position=Vector3(.17,-.232,-.235+recoil*.09)
		actors.hands[1].rotation=Vector3(.75,.11,1.74)
	if deck==2 and world.hatch:world.hatch.visible=safe or -pos.z>Course.HAZARDS[2][0][2]
	if deck==4:world.gun.visible=not armed
	elif not room and world.sliding:world.sliding.position.y=4.3*smoothstep(0.,1.,curtain)
	if not room and deck in [1,3]:
		world.set_power(powered)
		world.flare_box.visible=not flare and powered==0.
	world.blackout=.92 if killed or boss_fade>.1 or (powered>.01 and powered<.6) else 0.
	if (room or expedition) and playing:world.display(self)
	if deck==8:world.mix_audio(self,playing)
	if chill>0:
		lamp.light_energy*=.035 if chill>.34 else smoothstep(0.,.34,.34-chill)
		world.blackout=maxf(world.blackout,.88)
	if deck==0:
		world.hunt.draw(age)
		var bolt:=smoothstep(.0,.68,lightning)
		world.moon.light_energy=.59+bolt*5.8+(.48 if landing>.82 else 0.)
		world.env.fog_light_energy=.325+.67*bolt
		if start_fade>0:lamp.light_energy*=1.-smoothstep(.0,1.27,start_fade)
	world.animate(t,cam.position,urgency)
	var frost:float=world.resource*.01 if ingame and (deck==8 or (expedition and world.kind==Trip.COLD)) else 0.
	film.set_shader_parameter("frost",frost)
	film.set_shader_parameter("submerge",1. if expedition and world.kind==Trip.DIVE and eye_height<.71 and ingame else 0.)
	film.set_shader_parameter("danger",urgency*.6+hurt+(.39 if killed else 0.))
	film.set_shader_parameter("flash",flash*.55)
	var darkness:=maxf(smoothstep(.6,2.6,start_fade),smoothstep(.44,1.,curtain)) if ingame else .0
	if screen=="kill":darkness=smoothstep(.89,1.08,kill_time)
	elif screen=="dead":darkness=.83
	film.set_shader_parameter("darken",darkness)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_shutdown()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen=="play" and not automated:
		_pause(true)

func _shutdown():
	if leaving: return
	leaving=true
	net.leave()
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			child.stream=null
	await get_tree().create_timer(.12).timeout
	get_tree().quit()
