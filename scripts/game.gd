extends Node3D
const Station=preload("res://scripts/station.gd")
const Link=preload("res://scripts/link.gd")
const Overlay=preload("res://scripts/hud.gd")
const Actors=preload("res://scripts/actors.gd")
const Consensus=preload("res://scripts/consensus.gd")
const JOBS=["Schaltet die drei Relais ein.","Bringt alle Ventile auf 5 bar.","Merkt euch die drei Impulsfolgen.","Öffnet die Sperren A, B und C.","Sagt euch die Signale an.","Schaltet im grünen Zeitfenster.","Benutzt die entgegengesetzte Hand.","Brecht die letzte Versiegelung."]
const INTRO=[
	"Der Aufzug steht. Legt die drei Relais um und kehrt zurück.",
	"Links senkt den Druck. Rechts erhöht ihn. Ziel sind genau 5 bar.",
	"Merkt euch die Folge vor dem ersten Klick. Euer Blick hält ihn auf.",
	"Er kennt jetzt euren Puls. Öffnet die Sperren in Reihenfolge.",
	"Online seht ihr abwechselnd, welche Hand ihr beide drücken müsst.",
	"Das Pumpenlicht pulsiert. Euer zweiter Klick muss ins grüne Fenster.",
	"Alle Signale sind gespiegelt. Zeigt die Tafel links, drückt beide rechts.",
	"A, dann B, dann C. Sagt euch jedes Signal an. Macht keinen Fehler."
]
const LOGS=[
	"07:14 Uhr. Die zweite Schicht hat nur einen Schutzanzug angefordert.",
	"Auf dem Band hört man zwei Stimmen. Auf der Kamera ist nur eine Person.",
	"Sie klopfen in der Leitung. Erst links, dann rechts. Dann überall.",
	"Der Arzt sagt, er kann uns trennen. Dafür müssen wir weiter nach unten.",
	"In Kammer drei blinzelt jemand, wenn wir das Licht abschalten.",
	"Ich habe den anderen Körper gesehen. Er vermisst uns.",
	"Beim Aufstieg alle Aufzeichnungen abgleichen. Nur so erkennt er uns.",
	"Der Aufzug weigert sich, nach oben zu fahren. Noch vier Etagen.",
	"Die Akte führt uns als Geschwister. Wir sind uns nie begegnet.",
	"Sämtliche Pförtner sind fort. Nur der Mann im Spiegel ist geblieben.",
	"Das Wasser steigt in den Rohren. Der letzte Ausgang liegt darunter.",
	"Die Luft reicht für einen. Schade, dass wir beide atmen.",
	"Kein Spiegelbild. Er übt nur, sich genauso zu bewegen wie wir.",
	"Er reagiert auf Stille. Redet weiter. Egal, was ihr sagt.",
	"Der Treiber für die linke Hand sendet schon lange drei Signale.",
	"Die Kopplung endet an der Oberfläche. Nehmt beide gleichzeitig Luft."
]
const SOUNDS={
	"breath":preload("res://assets/breath.wav"),
	"tunnel":preload("res://assets/tunnel.wav"),"shriek":preload("res://assets/shriek.wav"),
	"beat":preload("res://assets/beat.wav"),"click":preload("res://assets/click.wav"),
	"fault":preload("res://assets/fault.wav"),"blast":preload("res://assets/blast.wav"),
	"switch":preload("res://assets/switch.wav"),"step":preload("res://assets/step.wav"),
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
var screen:="main"
var mode:=""
var layout:="shared"
var code:=""
var keyboards:=[]
var pads:=[]
var back:="main"
var preferences:=[1.,.72,1.,0.,1.]
var deck:=0
var tapes:=0
var run_seed:=0
var round_id:=0
var elapsed:=0.
var t:=0.
var age:=0.
var yaw:=0.
var pitch:=0.
var pos:=Vector3.ZERO
var desired_pos:=Vector3.ZERO

var movement:=Vector2.ZERO
var strider:=0.
var footstep:=0.
var focus:=-1
var guide:=""
var bearing:=0.
var progress:=[0,0,0]
var sequences:=[]
var cool:=0.
var boost:=0.
var boost_cd:=0.
var flash_time:=0.
var monster:=Vector3.ZERO
var desired_monster:=Vector3.ZERO
var awake:=false
var stun:=0.
var threat:=0.
var steps:=0.
var scare_time:=0.
var kill_time:=0.
var beat_time:=0.
var noise_time:=0.
var story_time:=0.
var story_title:=""
var story_line:=""
var notice_time:=0.
var notice:=""
var sync_time:=0.
var seq:=0
var last_seq:=-1
var guide_time:=0.
var last_input:=0
var sent_ready:=true
var breath_time:=0.
var outage:=0.
var apparition:=0.
var shade:=Vector3.ZERO
var walk_rate:=0.
var shake:=0.
var distance:=50.
var tracked:=-1
var physical_mode:=false
var last_chance:=true
var grapple:=0.
var counter:=0
var matches:=0
var clashes:=0
var leaving:=false
var saved:Array=[]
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
	cam.far=62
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
	ambient.stream=SOUNDS.tunnel
	ambient.volume_db=-14.
	ambient.finished.connect(func():
		if is_inside_tree(): ambient.play())
	if AudioServer.get_driver_name() != "Dummy": ambient.play()
	var cfg:=ConfigFile.new()
	if cfg.load("user://settings.cfg")==OK and not automated:
		for i in 5: preferences[i]=float(cfg.get_value("game",str(i),preferences[i]))
	if not automated and cfg.load("user://checkpoint.cfg")==OK:
		var data=cfg.get_value("campaign","stage",[])
		if data is Array and data.size()==4 and data[0] is int and data[0] in range(1,8) and data[1] is int and data[2] is int and data[3] is float:
			saved=data
	_build(0)
	_change("main")

func _build(index:int):
	if world:
		for h in actors.hands: h.free()
		world.free()
	deck=index
	world=Station.new()
	world.deck=deck
	add_child(world)
	actors=Actors.new()
	actors.make(world,cam)
	_apply_settings()
	ambient.pitch_scale=[1.,.79,1.21,.66,.9,.71,.83,.62][deck]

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

func _change(to:String):
	screen=to
	net.accepting=to in ["main","join","lobby"]
	if not automated:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if to in ["play","kill"] else Input.MOUSE_MODE_VISIBLE
	if to!="play":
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
		"checkpoint":
			if saved.is_empty(): return
			if screen=="lobby" and net.connected and net.hosting: mode="host"
			elif mode!="local": return
			run_seed=saved[1]
			tapes=saved[2]
			elapsed=saved[3]
			_launch(saved[0])
		"fresh": _new_run()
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
			else: _launch(deck+1 if screen=="next" else deck)
		"resume": _pause(false)
		"leave","home":
			net.leave()
			mode=""
			layout="shared"
			if deck!=0: _build(0)
			_change("main")
		"exit": _shutdown()

func _on_link():
	if screen not in ["play","kill","pause","dead","won","next"] and net.accepting:
		_change("lobby")

func _on_drop(reason:String):
	command("home")
	hud.tip(reason)

func _local_ready():
	if saved.is_empty(): _new_run()
	else: _change("checkpoint")

func _save_stage(index:int):
	if index<1 or automated: return
	saved=[index,run_seed,tapes,elapsed]
	var cfg:=ConfigFile.new()
	cfg.set_value("campaign","stage",saved)
	if cfg.save("user://checkpoint.cfg")!=OK:
		_notice("SPIELSTAND NICHT GESPEICHERT")

func _new_run():
	run_seed=randi_range(1,999999)
	tapes=0
	elapsed=0.
	_launch(0)

func _launch(index:int):
	round_id+=1
	sent_ready=mode!="host"
	if mode=="host":
		net.send(["start",round_id,index,run_seed,tapes,elapsed])
	_start(index)
	_save_stage(index)

func _start(index:int):
	if deck!=index: _build(index)
	var rng:=RandomNumberGenerator.new()
	rng.seed=run_seed+deck*217
	last_chance=true
	grapple=0.
	counter=0
	matches=0
	clashes=0
	progress=[0,0,0]
	sequences=[]
	for i in 3:
		var sequence:=[]
		for j in [2+i,3,3+i%2,4,5,3+i,4+i,6][deck]:
			sequence.append(rng.randi_range(1,2))
		if i==0 and deck==0: sequence=[1,2]
		if deck==1: progress[i]=[2,8,1][i]
		sequences.append(sequence)
	yaw=0.
	pitch=0.
	outage=0.
	breath_time=0.
	apparition=0.
	pos=Vector3.ZERO
	desired_pos=pos
	monster=world.at(world.CELLS[1])
	desired_monster=monster
	movement=Vector2.ZERO
	age=0.
	strider=0.
	footstep=0.
	cool=0.
	boost_cd=0.
	boost=0.
	threat=0.
	flash_time=0.
	awake=false
	stun=0.
	steps=0.
	scare_time=0.
	kill_time=0.
	beat_time=0.
	noise_time=7.
	notice_time=0.
	focus=-1
	tracked=-1
	last_seq=-1
	seq=0
	guide_time=0.
	shake=0.
	distance=50.
	pact.clear()
	_story(level_title(),INTRO[deck],5.5)
	_change("play")
	_panels()
	_navigation()
	sound("switch",-12,.72)

func level_title() -> String:
	return "%02d   /   %s"%[deck+7,world.PLACES[deck]]

func mission() -> String:
	return "Zurück zum Aufzug." if completed()==3 else JOBS[deck]

func found_count() -> int:
	var n:=0
	for i in 16: n+=(tapes>>i)&1
	return n

func done(i:int) -> bool:
	if deck==1: return progress[i]==5
	return sequences.size()==3 and progress[i]>=sequences[i].size()

func completed() -> int:
	var n:=0
	for i in 3:
		if done(i): n+=1
	return n

func need(i:int) -> int:
	if i==3: return 2 if completed()==3 else 3
	if i>=4: return 1
	if done(i): return 0
	if deck in [3,7] and i>completed(): return 3
	if deck==1: return 1 if progress[i]>5 else 2
	return sequences[i][progress[i]] if sequences.size()==3 else 0

func hint() -> String:
	if focus<0: return ""
	if focus>=4: return "BAND %02d   /   BEIDE LINKS"%(deck*2+focus-3)
	var n:=need(focus)
	if focus==3: return "AUFZUG   /   BEIDE RECHTS" if n==2 else "AUFZUG   /   %d VON 3"%completed()
	var prefix:String=world.JOBS[deck]+" "+world.MARKS[focus]+"   /   "
	if n==0: return prefix+"AKTIV"
	if n==3: return prefix+"GESPERRT"
	if deck==1: return prefix+str(progress[focus])+" BAR"
	if deck in [4,7]:
		if not my_clue(): return prefix+"PARTNER FRAGEN"
		return prefix+("BEIDE LINKS" if n==1 else "BEIDE RECHTS")
	if deck==6: return prefix+("SIGNAL RECHTS" if n==1 else "SIGNAL LINKS")
	if deck==2: return prefix+"IMPULS %d/%d"%[progress[focus]+1,sequences[focus].size()]
	return prefix+("BEIDE LINKS" if n==1 else "BEIDE RECHTS")

func my_clue() -> bool:
	return mode=="local" or (progress[focus]+focus)%2==(0 if mode=="host" else 1)

func in_phase() -> bool:
	return fmod(age,4.4)<2.7

func detail() -> String:
	if focus<0 or focus>=3 or done(focus): return ""
	if need(focus)==3: return "ZUERST "+world.MARKS[completed()]
	if deck==1: return "L   −1    ZIEL 5    +1   R"
	if deck in [4,7]:
		return "SCHRITT %d/%d  ·  "%[progress[focus]+1,sequences[focus].size()]+("ANSAGEN!" if my_clue() else "ZUHÖREN!")
	if deck==6: return "GESPIEGELT   L = R  /  R = L"
	if deck==5: return "JETZT SCHALTEN" if in_phase() else "WARTEN …"
	if deck==2 and progress[focus]>0: return "FOLGE AUS DEM GEDÄCHTNIS"
	var s:=""
	for j in sequences[focus].size():
		s+=("L" if sequences[focus][j]==1 else "R") if j>=progress[focus] else "·"
		s+="   "
	return s.strip_edges()

func _panels():
	for i in 4:
		var n:=need(i)
		var indicator:int=n
		if i<3 and n in [1,2]:
			if deck in [2,4,7]: indicator=3
			if deck==6: indicator=3-n
		world.set_panel(i,indicator)
		if deck in [4,7] and i<3 and n in [1,2]: world.panels[i].tag.text="FUNK"
		if deck==2 and i<3 and n!=0: world.panels[i].tag.text="IMPULS"
		if deck==1 and i<3: world.panels[i].tag.text=str(progress[i])+" BAR"

func local_key(hand:int) -> String:
	return ({"pad":["LB + L","RB + R"],"pads":["LB","RB"],"twins":["Q","E"],"shared":["Q + L","E + R"]}[layout])[hand-1]

func _story(title:String,line:String,duration:=6.):
	story_title=title
	story_line=line
	story_time=duration

func _notice(label:String):
	notice=label
	notice_time=1.65


func _input(e:InputEvent):
	if not is_node_ready() or leaving: return
	var key:bool=e is InputEventKey and e.pressed and not e.echo
	var joy:bool=e is InputEventJoypadButton and e.pressed
	if (key and e.keycode==KEY_ESCAPE) or (joy and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]):
		match screen:
			"play": _pause(true)
			"pause": _pause(false)
			"settings": _change(back)
			"pair","checkpoint": _change("local")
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
	# Online role 0 never rotates the camera. Role 1 has no movement inputs.
	if e is InputEventMouseMotion and (mode=="guest" or (mode=="local" and layout!="pads")):
		_look(e.relative*.00225*preferences[0])
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if mode=="local" and layout=="pads": return
		_press(0 if mode=="host" else 1,1 if e.button_index==MOUSE_BUTTON_LEFT else 2)
	if mode=="host" and joy and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_press(0,1 if e.button_index==JOY_BUTTON_LEFT_SHOULDER else 2)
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
		var device:=event>>2
		if screen=="pair":
			if (event&3)==1 and device not in keyboards:
				keyboards.append(device)
				sound("click")
				if keyboards.size()==2: _local_ready()
		elif screen=="play" and device in keyboards: _press(keyboards.find(device),event&3)

func _look(delta:Vector2):
	yaw=wrapf(yaw-delta.x,-PI,PI)
	pitch=clampf(pitch-delta.y,-1.34,1.34)

func _stick(device:int,x:int,y:int) -> Vector2:
	var s:=Vector2(Input.get_joy_axis(device,x),Input.get_joy_axis(device,y))
	return s.normalized()*clampf((s.length()-.18)/.82,0.,1.)

func _controls(dt:float):
	if automated: return
	if mode!="guest":
		movement=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
		if mode=="local" and layout in ["pad","pads"]:
			movement=_stick(pads[0],JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
		elif mode=="host" and Input.get_connected_joypads().size()>0:
			var stick:=_stick(Input.get_connected_joypads()[0],JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
			if stick.length()>.12: movement=stick
	if mode=="local" and layout=="pads":
		_look(_stick(pads[1],JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)*dt*2.7*preferences[0])
	elif mode=="local" and layout=="twins":
		_look(Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP))).limit_length()*dt*2.34*preferences[0])

func _pause(on:bool):
	if mode=="guest":
		net.send(["pause",round_id,int(on)])
		return
	if mode=="host": net.send(["paused",round_id,int(on)])
	_change("pause" if on else "play")
	if not on: _notice("WEITER")

func _focus() -> int:
	if grapple>0: return -2
	var dir:=Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
	var eye:=pos+Vector3.UP*1.52
	for i in world.targets.size():
		var d:Vector3=world.targets[i]-eye
		if d.length()>2.82 or not world.clear_line(eye,world.targets[i]): continue
		var depth:=d.dot(dir)
		if depth>.01 and (d-dir*depth).length()<(.6 if i>=4 else .89): return i
	return -1

func _press(id:int,hand:int):
	if screen!="play" or not sent_ready: return
	if mode=="guest":
		net.send(["press",round_id,hand,yaw,pitch])
		if pact.state!=Consensus.Result.WAITING: pact.press(1,hand,_focus(),Time.get_ticks_msec())
		sound("click",-16)
		return
	focus=_focus()
	var result:=pact.press(id,hand,focus,Time.get_ticks_msec())
	if pact.state==Consensus.Result.WAITING: sound("click",-15,1. if hand==1 else 1.23)
	if pact.state in [Consensus.Result.CONFLICT,Consensus.Result.MOVED]:
		clashes+=1
		_event(1)
	if result:
		matches+=1
		_event(2+result)
		_action(result)
	if mode=="host" and screen=="play": _snapshot(true)

func _action(hand:int):
	if grapple>0:
		if hand==counter:
			grapple=0.
			stun=5.1
			boost=2.2
			_event(16)
		else: _event(8)
		return
	if focus==-1:
		if hand==1:
			if cool>0: _event(12)
			else:
				cool=8.
				if awake and distance<14 and _seeing():
					stun=4.2
					_event(6)
				else: _event(5)
		elif boost_cd<=0.:
			boost=2.35
			boost_cd=12.
			_event(7)
		else: _event(12)
		return
	if focus>=4:
		if hand==1:
			var n:=deck*2+focus-4
			tapes|=1<<n
			_save_stage(deck)
			_event(20+n)
		else: _event(8)
		return
	if focus==3:
		if completed()==3 and hand==2:
			_event(9)
			if deck<7: _save_stage(deck+1)
			_end("won" if deck==7 else "next")
		else: _event(8)
		return
	if done(focus) or need(focus)==3:
		_event(8)
		return
	if deck==5 and not in_phase():
		_event(18)
		return
	if deck==1:
		progress[focus]=clampi(progress[focus]+(-1 if hand==1 else 1),0,10)
	elif hand==need(focus):
		progress[focus]+=1
	else:
		progress[focus]=0
		_event(10)
		_panels()
		return
	_event(9)
	if done(focus):
		_event(11)
		if not awake: _wake()
		elif completed()==3: stun=maxf(stun,2.)
	guide_time=0.
	_panels()

func _event(id:int):
	if mode=="host": net.send(["effect",round_id,id])
	match id:
		1: sound("fault",-12)
		3,4: actors.reach(id-2)
		5,6:
			flash_time=.38
			shake=.19
			sound("blast",-7)
			if id==6: _notice("GEBLENDET   /   LAUFT!")
		7:
			_notice("ADRENALIN")
			sound("beat",-6,.84)
		8: sound("fault",-13,.7)
		9: sound("switch",-8,randf_range(.9,1.14))
		10:
			_notice("FALSCHE HAND   /   NEUER VERSUCH")
			sound("fault",-7,.7)
		11:
			_notice("SCHALTUNG AKTIV")
			sound("blast",-14,.72)
		12: _notice("NOCH NICHT BEREIT")
		13:
			_notice("ER HÖRT EUCH")
			sound("shriek",-8,.8,monster+Vector3.UP)
		14:
			outage=2.7
			shake=.48
			sound("knock",-8,.81,pos+Basis(Vector3.UP,yaw)*Vector3(1.,1.,3.))
		16:
			_notice("BEFREIT   /   LAUFT!")
			flash_time=.31
			sound("blast",-6.)
		18:
			_notice("AUSSER TAKT   /   WARTET AUF GRÜN")
			sound("fault",-11,.73)
		17:
			pact.clear()
			shake=.58
			sound("shriek",-7,.87)
		15:
			apparition=.78
			shade=pos+Basis(Vector3.UP,yaw)*Vector3(.32,0,-6.8)
			if not world.clear_line(pos,shade): apparition=0.
			sound("knock",-15,.53,shade+Vector3.UP)
		_:
			if id>=20 and id<36:
				_story("BAND %02d   /   TRANSKRIPT"%(id-19),LOGS[id-20],7.2)
				sound("switch",-13,.75)

func _end(to:String):
	if mode=="host": net.send(["end",round_id,["kill","dead","next","won"].find(to),elapsed,tapes,matches,clashes])
	_change(to)
	if to=="kill":
		kill_time=0.
		shake=.45
		sound("shriek",-4,.91)
	elif to=="dead": sound("beat",-11,.66)

func _packet(p:Array):
	if p.size()<2: return
	if p[0]=="start" and p.size()==6 and not net.hosting and int(p[2]) in range(8) and screen in ["lobby","next","dead","won"]:
		mode="guest"
		round_id=int(p[1])
		run_seed=int(p[3])
		tapes=int(p[4])
		elapsed=p[5]
		sent_ready=true
		_start(int(p[2]))
		net.send(["ready",round_id])
		return
	if int(p[1])!=round_id: return
	if mode=="host":
		if p[0]=="ready": sent_ready=true
		if p[0]=="pause" and p.size()==3 and screen in ["play","pause"]:
			_pause(bool(p[2]))
		if screen!="play": return
		if p[0]=="look" and p.size()==5 and p[2]>last_seq:
			last_seq=int(p[2])
			yaw=wrapf(p[3],-PI,PI)
			pitch=clampf(p[4],-1.34,1.34)
		if p[0]=="press" and p.size()==5 and int(p[2]) in [1,2]:
			yaw=wrapf(p[3],-PI,PI)
			pitch=clampf(p[4],-1.34,1.34)
			_press(1,int(p[2]))
	elif mode=="guest":
		match p[0]:
			"paused":
				if p.size()==3: _change("pause" if p[2] else "play")
			"end":
				if p.size()==7 and int(p[2]) in range(4):
					matches=int(p[5])
					clashes=int(p[6])
					elapsed=p[3]
					tapes=int(p[4])
					_end(["kill","dead","next","won"][int(p[2])])
			"effect":
				if p.size()==3: _event(int(p[2]))
			"sync":
				if screen=="play" and p.size()==30 and p[2]>last_seq: _read_state(p)

func _snapshot(reliable:=false):
	seq+=1
	net.send(["sync",round_id,seq,pos.x,pos.z,monster.x,monster.z,int(awake),stun,steps,threat,progress[0],progress[1],progress[2],tapes,elapsed,cool,boost,boost_cd,pact.state,pact.votes[0],pact.votes[1],pact.remaining,strider,walk_rate,age,grapple,counter,matches,clashes],reliable)

func _read_state(p:Array):
	if not int(p[19]) in range(6) or not int(p[20]) in range(3) or not int(p[21]) in range(3): return
	last_seq=int(p[2])
	desired_pos=Vector3(p[3],0,p[4])
	desired_monster=Vector3(p[5],0,p[6])
	if not awake: monster=desired_monster
	awake=bool(p[7])
	stun=p[8]
	steps=p[9]
	threat=p[10]
	for i in 3: progress[i]=clampi(int(p[11+i]),0,10)
	tapes=int(p[14])
	elapsed=p[15]
	cool=p[16]
	boost=p[17]
	boost_cd=p[18]
	pact.state=int(p[19])
	pact.votes=[int(p[20]),int(p[21])]
	pact.remaining=p[22]
	strider=p[23]
	walk_rate=p[24]
	age=p[25]
	grapple=p[26]
	counter=clampi(int(p[27]),0,2)
	matches=int(p[28])
	clashes=int(p[29])
	_panels()


func _navigation():
	var start:Vector2i=world.cell(pos)
	var shortest:=1000
	var route:=[]
	guide=""
	for i in 4:
		if need(i) in [0,3]: continue
		var path:Array=world.nav.get_id_path(start,world.CELLS[i])
		if not path.is_empty() and path.size()<shortest:
			shortest=path.size()
			route=path
			tracked=i
	if route.is_empty(): return
	var aim:Vector3=world.targets[tracked]
	for i in range(1,route.size()):
		var pt:Vector3=world.at(route[i])
		if i>1 and not world.clear_line(pos,pt): break
		aim=pt
	var v:Vector3=aim-pos
	bearing=wrapf(atan2(v.x,-v.z)+yaw,-PI,PI)
	if focus<0:
		guide=("LIFT" if tracked==3 else world.MARKS[tracked])+"   "+str(maxi(1,roundi(pos.distance_to(world.targets[tracked]))))+" m"

func _wake():
	awake=true
	var options:=[Vector2i(1,7),Vector2i(11,7),Vector2i(6,3),Vector2i(6,9),Vector2i(3,9),Vector2i(9,9)]
	if deck>=4:
		options=[world.CELLS[0],world.CELLS[1],world.CELLS[2],world.CELLS[3],Vector2i(5,11),Vector2i(13,11),Vector2i(9,9)]
	var best:=1e6
	for c in options:
		var p:Vector3=world.at(c)
		var d:=pos.distance_to(p)
		if d<11 or not world.free_cell(c): continue
		var weight:float=absf(17.-d)+(9 if world.clear_line(p,pos) else 0)
		if weight<best:
			best=weight
			monster=p
	stun=1.6
	_event(13)

func _seeing() -> bool:
	var ray:=Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
	return (monster-pos).normalized().dot(ray)>.77 and world.clear_line(monster,pos)

func _enemy(dt:float):
	if not awake:
		if age>52 or (deck in [3,7] and age>12): _wake()
		return
	distance=monster.distance_to(pos)
	stun=maxf(0,stun-dt)
	var stopped:=deck in [2,6] and _seeing()
	var speed:float=[1.87,2.14,3.2,2.83,2.72,2.48,3.56,3.06][deck]+completed()*.22
	if distance>16: speed*=1.43
	steps=0. if stun>0 or stopped else speed
	var dest:=pos
	if not world.clear_line(monster,pos):
		var route:Array=world.nav.get_id_path(world.cell(monster),world.cell(pos))
		if route.size()>1:
			dest=world.at(route[1])
			if not world.clear_line(monster,dest):
				dest=world.at(route[0])
	var delta:Vector3=monster.direction_to(dest)*steps*dt
	var before:=monster
	monster=world.slide(monster,delta,.21)
	if monster.is_equal_approx(before) and steps>0:
		monster=monster.move_toward(world.at(world.cell(monster)),steps*dt)
	threat=clampf(1.-distance/15.5,0.,1.)
	if distance<1.07 and steps>0:
		if last_chance:
			last_chance=false
			counter=randi_range(1,2)
			grapple=2.45
			_event(17)
			if mode=="host": _snapshot(true)
		else: _end("kill")

func _simulate(dt:float):
	if age<4.2 and age+dt>=4.2 and not awake:
		_event(15)
	age+=dt
	elapsed+=dt
	pact.update(Time.get_ticks_msec())
	if grapple>0:
		grapple=maxf(0.,grapple-dt)
		if grapple<=0: _end("kill")
		return
	boost=maxf(0,boost-dt)
	boost_cd=maxf(0,boost_cd-dt)
	cool=maxf(0,cool-dt)
	var speed:=6.5 if boost>0 else (4.76 if threat>.37 else 3.38)
	var heading:=Basis(Vector3.UP,yaw)*Vector3(movement.x,0,movement.y)
	var old:=pos
	pos=world.slide(pos,heading*speed*dt)
	walk_rate=old.distance_to(pos)/maxf(dt,.00001)
	strider+=walk_rate*dt*2.19
	_enemy(dt)
	noise_time-=dt
	if noise_time<0:
		noise_time=randf_range(18.,37.)
		_event(14)

func _process(delta:float):
	if not world or leaving: return
	var dt:=minf(.065,delta)
	t+=dt
	_raw_input()
	flash_time=maxf(0,flash_time-dt)
	shake=maxf(0,shake-dt)
	if screen=="play":
		_controls(dt)
		if sent_ready and mode!="guest": _simulate(dt)
		if mode=="guest":
			pos=pos.lerp(desired_pos,1.-exp(-dt*28))
			monster=monster.lerp(desired_monster,1.-exp(-dt*23))
		if mode in ["guest","host"]:
			sync_time-=dt
			if sync_time<=0:
				sync_time=1./40.
				if mode=="guest":
					seq+=1
					net.send(["look",round_id,seq,yaw,pitch],false)
				else: _snapshot()
		focus=_focus()
		guide_time-=dt
		if guide_time<=0:
			guide_time=.075
			_navigation()
		story_time-=dt
		notice_time-=dt
		outage=maxf(0.,outage-dt)
		apparition=maxf(0.,apparition-dt)
		breath_time-=dt
		if (threat>.54 or boost>0) and breath_time<=0:
			breath_time=12.4
			sound("breath",-14.,1.04)
		beat_time-=dt
		if threat>.16 and beat_time<=0:
			sound("beat",-22+threat*18.,.85+threat*.56)
			beat_time=1.09-.64*threat
		if strider>footstep:
			footstep=strider+PI
			sound("step",-14.,randf_range(.85,1.12))
		if awake and steps>0:
			scare_time-=dt
			if scare_time<=0:
				scare_time=1.47/steps
				sound("step",-6,.44,monster+Vector3.UP*.33)
	if screen=="kill":
		kill_time+=dt
		if kill_time>1.47 and mode!="guest": _end("dead")
	_render(dt)

func _render(dt:float):
	var ingame:=screen in ["play","kill","pause","dead","next","won"] or (screen=="settings" and back=="pause")
	var killed:=screen=="kill" or screen=="dead" or (grapple>0 and ingame)
	var urgency:=threat if ingame else 0.
	var pending:=0
	var bob:=.0
	if not ingame:
		cam.position=Vector3(-.72+sin(t*.19)*.12,1.22+.022*sin(t*.71),.12)
		cam.rotation=Vector3(.048+sin(t*.14)*.007,.275+.014*sin(t*.21),-.028)
		cam.fov=65.
		lamp.visible=false
		actors.stalker.visible=true
		actors.pose(t,dt,Vector3(.89,0,-5.07),cam.position,0,false,0,0.)
	elif killed:
		var k:=clampf(kill_time*3,0.,1.) if grapple<=0 else .46+.09*sin(t*7)
		var where:=monster
		var diff:=monster.direction_to(pos)
		if diff.length()<.1: diff=Vector3.BACK
		var eyes:=where+diff*(.98-.42*k)+Vector3.UP*(1.71+.035*sin(t*16.))
		cam.position=eyes
		cam.look_at(where+Vector3.UP*1.78)
		cam.rotation.z=.048*sin(t*39.)
		cam.fov=77
		lamp.visible=false
		actors.stalker.visible=true
		actors.pose(t,dt,where,pos,.0,false,deck,k)
	elif ingame:
		bob=(minf(1,walk_rate*.3)*sin(strider)*.032+sin(t*2.3)*.008)*preferences[4]
		cam.position=pos+Vector3.UP*(1.54+bob)
		var jitter:float=shake*preferences[4]
		cam.rotation=Vector3(pitch+sin(t*66)*jitter*.042,yaw,bob*.15+cos(t*58.)*jitter*.042)
		cam.fov=lerpf(cam.fov,82. if boost>0 else 75.,minf(1.,dt*7))
		lamp.visible=true
		lamp.light_energy=(4.4+sin(t*12.5)*.11)*(1.-urgency*.46)
		if urgency>.4 and sin(t*31)+sin(t*23)>1.65: lamp.light_energy*=.12
		actors.stalker.visible=awake or apparition>0
		if apparition>0 and not awake:
			actors.pose(t,dt,shade,cam.position,.0,false,deck,0.)
		if awake: actors.pose(t,dt,monster,pos,steps,stun>0,deck,0.)
		if pact.state==Consensus.Result.WAITING: pending=maxi(pact.votes[0],pact.votes[1])
	var flash:=clampf(flash_time/.38,0.,1.)
	flashlamp.light_energy=flash*19.+(.095 if killed else (.105 if ingame else 0.))
	actors.show_hands(screen=="play" and not killed,t,dt,bob,sin(strider*.5)*walk_rate*.14,pending)
	if deck==5:
		for i in 3:
			var light=world.panels[i].bulb
			light.light_color=world.SAFE if done(i) or in_phase() else world.WARM
	world.blackout=0.
	if ingame and (outage>0 or apparition>0):
		world.blackout=.99 if (outage>0.6 or apparition>.15 or sin(t*37)>.2) else .43
	if killed: world.blackout=.94
	world.animate(t,cam.position,urgency)
	film.set_shader_parameter("danger",urgency*.6+(.39 if killed else 0.))
	film.set_shader_parameter("flash",flash*.55)
	film.set_shader_parameter("darken",.28 if screen=="dead" else .0)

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
