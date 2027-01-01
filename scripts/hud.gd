extends Control
const BOLD=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const MONO=preload("res://assets/fonts/IBMPlexMono-Medium.ttf")
const C=preload("res://scripts/consensus.gd")
const ORANGE=Color("ff663a")
const PAPER=Color("eceee6")
const MUTE=Color("9fb3b4")
const GREEN=Color("80e4bf")
const ICE=Color("a7dedf")
const INK=Color("0a1114")
const DARK=Color(.017,.034,.04,.89)
var g
var choices:=[]
var selected:=0
var boxes:=[]
var origin:=Vector2.ZERO
var scale_ui:=1.
var previous:=""
var tooltip:=""
var tip_time:=0.
var gradient:GradientTexture2D
var capture:=false

func _ready():
	g=get_parent().get_parent()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	gradient=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.offsets=PackedFloat32Array([0,.31,.52,.78,1])
	gradient.gradient.colors=PackedColorArray([Color(.008,.021,.025,.99),Color(.012,.026,.031,.96),Color(.01,.025,.027,.75),Color(.007,.018,.021,.13),Color(0,0,0,.0)])
	gradient.fill_from=Vector2.ZERO
	gradient.fill_to=Vector2(1,0)

func tip(text:String):
	tooltip=text
	tip_time=2.3

func _process(dt):
	tip_time=maxf(0,tip_time-dt)
	queue_redraw()

func line(x,y,x2,y2,c,width:=1.):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,width,true)

func rect(x,y,width,height,c):
	draw_rect(Rect2(x,y,width,height),c)

func txt(x,y,text,font_size:=18,color:=PAPER,bold:=false,align:=0):
	var font=BOLD if bold else MONO
	var len_px:float=font.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var start:=Vector2(roundf(x-align*.5*len_px),roundf(y))
	draw_string(font,start+Vector2(0,2),str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0,0,0,.46))
	draw_string(font,start,str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func heartbeat(x,y,w,c:Color,amp:=16.):
	var p:=PackedVector2Array()
	for a in [Vector2(0,0),Vector2(.21,0),Vector2(.31,-.42),Vector2(.4,.91),Vector2(.52,-1),Vector2(.6,.58),Vector2(.7,-.28),Vector2(.78,0),Vector2(1,0)]:
		p.append(Vector2(x+a.x*w,y+a.y*amp))
	draw_polyline(p,c,2.,true)

func refresh():
	var id:String=g.screen
	choices.clear()
	match id:
		"main":
			choices=[["Steam-Lobby erstellen","host"],["Mit Lobby-ID beitreten","join"],["Lokaler Koop","local"],["Spielanleitung","help"],["Einstellungen","settings"],["Spiel beenden","exit"]]
		"lobby":
			if g.net.hosting and g.net.lobby:
				if g.net.connected:
					choices.append(["Flucht starten","begin"])
				choices.append(["Checkpoints   /   "+("AN" if g.checkpoints else "AUS"),"toggle"])
				choices.append(["Schwierigkeit   /   "+g.LEVELS[g.difficulty],"difficulty"])
				choices.append(["Freund einladen","invite"])
				choices.append(["Lobby-ID kopieren","copy"])
			choices.append(["Lobby verlassen","leave"])
		"local":
			choices=[["Controller  +  Maus","pad"],["Zwei Controller","pads"],["Zwei Tastaturen","twins"],["Eine Tastatur  +  Maus","shared"],["Checkpoints   /   "+("AN" if g.checkpoints else "AUS"),"toggle"],["Schwierigkeit   /   "+g.LEVELS[g.difficulty],"difficulty"],["Zurück","home"]]
		"pair": choices=[["Zurück","local"]]
		"join": choices=[["ID einfügen","paste"],["Beitreten","connect"],["Zurück","home"]]
		"settings":
			choices=[["Mausempfindlichkeit","sensitivity"],["Lautstärke","volume"],["Grafik","quality"],["Vollbild","fullscreen"],["Kamerabewegung","sway"],["Zurück","settings_back"]]
		"help": choices=[["Zurück","home"]]
		"pause": choices=[["Weiterspielen","resume"],["Einstellungen","settings"],["Zum Hauptmenü","leave"]]
		"dead","won":
			if g.mode!="guest":
				choices.append(["Ab Checkpoint" if g.checkpoints and id=="dead" else "Neue Flucht","continue"])
			choices.append(["Zum Hauptmenü","leave"])
	if previous!=id:
		selected=0
		previous=id
		tip_time=0.
	selected=clampi(selected,0,maxi(0,choices.size()-1))

func hover(pos:Vector2):
	var p:Vector2=(pos-origin)/scale_ui
	for i in boxes.size():
		if boxes[i].has_point(p): return i
	return -1

func handle(e:InputEvent):
	if choices.is_empty(): return
	var old:=selected
	var act:=false
	var adjust:=0
	if e is InputEventMouseMotion:
		var j:int=hover(e.position)
		if j!=-1: selected=j
	elif e is InputEventMouseButton and e.pressed:
		var j:int=hover(e.position)
		if j>=0 and j<choices.size():
			selected=j
			act=e.button_index==MOUSE_BUTTON_LEFT
			if e.button_index==MOUSE_BUTTON_RIGHT: adjust=-1
			if act and g.screen=="settings" and (e.position.x-origin.x)/scale_ui<423: adjust=-1
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_DOWN,KEY_S]: selected=(selected+1)%choices.size()
		if e.keycode in [KEY_UP,KEY_W]: selected=posmod(selected-1,choices.size())
		if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: act=true
		if e.keycode==KEY_LEFT: adjust=-1
		if e.keycode==KEY_RIGHT: adjust=1
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: selected=posmod(selected-1,choices.size())
			JOY_BUTTON_DPAD_DOWN: selected=(selected+1)%choices.size()
			JOY_BUTTON_DPAD_LEFT: adjust=-1
			JOY_BUTTON_DPAD_RIGHT: adjust=1
			JOY_BUTTON_A: act=true
	if old!=selected: g.sound("click",-20)
	if selected<choices.size() and (act or adjust!=0):
		g.command(choices[selected][1],adjust if adjust else 1)

func _draw():
	if not is_instance_valid(g) or not g.world: return
	scale_ui=minf(size.x/1440.,size.y/810.)
	origin=(size-Vector2(1440,810)*scale_ui)*.5
	if g.screen!="play" and g.screen!="kill":
		draw_texture_rect(gradient,Rect2(Vector2.ZERO,size),false)
		if g.screen in ["pause","dead","settings","help","next","won","local","pair"]: draw_rect(Rect2(Vector2.ZERO,size),Color(.008,.02,.025,.48))
	draw_set_transform(origin,0,Vector2.ONE*scale_ui)
	if g.screen=="play":
		_play()
		return
	if g.screen=="kill": return
	refresh()
	_menu()

func _menu():
	var small:bool=g.screen!="main"
	var x:=96
	heartbeat(x,66,61,ORANGE,13)
	txt(x+79,72,"D O P P E L P U L S" if small else "K O O P   /   2   S P I E L E R",16,MUTE)
	var top:=342
	var width:=435
	var gap:=56
	var heading:={"lobby":"STEAM-LOBBY","local":"LOKALER KOOP","help":"ZWEI IN EINEM","settings":"EINSTELLUNGEN","join":"BEITRETEN","pair":"TASTATUREN","pause":"PAUSE","dead":"PULS VERLOREN","won":"DAS WERK SCHWEIGT"}
	if small:
		txt(x-3,175,heading.get(g.screen,""),76,PAPER,true)
	match g.screen:
		"main":
			txt(x-5,226,"DOPPEL",146,PAPER,true)
			var dx:float=BOLD.get_string_size("DOPPEL",HORIZONTAL_ALIGNMENT_LEFT,-1,146).x
			txt(x-5+dx,226,"PULS",146,ORANGE,true)
			txt(x,273,"ZWEI STIMMEN. EIN KÖRPER.",19,PAPER)
			txt(1343,73,"WERK  07     /     KAMERA  03",14,MUTE,false,2)
			line(1364,54,1364,87,MUTE,2)
			line(1331,54,1364,54,MUTE,2)
			line(1364,707,1364,740,MUTE,2)
			line(1331,740,1364,740,MUTE,2)
			txt(1337,722,"0 3  :  1 7",15,MUTE,false,2)
		"lobby":
			txt(x,244,"01   KÖRPER     "+("DU" if g.net.hosting else g.net.peer_name.left(19)),21,PAPER)
			txt(x,288,"02   BLICK      "+("DU" if not g.net.hosting else (g.net.peer_name.left(19) if g.net.connected else "WARTET …")),21,ICE)
			txt(x,355,"LOBBY-ID    "+(str(g.net.lobby) if g.net.lobby else "…"),18,ORANGE)
			txt(x,386,g.net.message.left(55),16,MUTE)
			if not g.net.hosting: txt(x,425,"CHECKPOINTS   "+("AN" if g.checkpoints else "AUS"),16,GREEN)
			top=403 if choices.size()>4 else 461
			gap=52
			width=490
			_timing(748,295)
		"join":
			txt(x,252,"STEAM-LOBBY-ID  /  EINGEBEN ODER EINFÜGEN",17,MUTE)
			rect(x,276,497,62,DARK)
			txt(x+16,317,g.code+("_" if fmod(g.t,1.0)<.6 else ""),26,PAPER)
			top=380
		"local":
			txt(x,239,"Wählt eure Geräte vor dem Start.",18,MUTE)
			top=272
			width=497
			gap=54
			if selected==5:_timing(684,280)
			else:_roles(684,236)
			var desc=[
				["LINKER STICK  ·  LB/RB  ·  A/X","MAUS  ·  LINKS/RECHTS  ·  LEERTASTE/SHIFT"],
				["PAD 1   LINKER STICK  ·  LB / RB","PAD 2   RECHTER STICK  ·  LB / RB"],
				["TASTATUR 1   WASD  ·  Q / E","TASTATUR 2   PFEILE ODER MAUS  ·  Q / E"],
				["WASD  ·  Q/E  ·  LEERTASTE  ·  SHIFT","MAUS  ·  LINKS/RECHTS  ·  ENTER  ·  STRG"],
				["Ohne Checkpoints beginnt ihr nach dem Tod","wieder am verunglückten Transporter."],["",""],["",""]][selected]
			txt(684,332,desc[0],17,PAPER)
			txt(684,448,desc[1],17,PAPER)
			txt(684,553,"Verbundene Controller   "+str(Input.get_connected_joypads().size()),16,MUTE)
		"pair":
			txt(x,256,"Drückt nacheinander Q auf jeder Tastatur.",21,PAPER)
			txt(x,320,"01    "+("ZUGEORDNET" if g.keyboards.size()>0 else "WARTET …"),22,GREEN)
			txt(x,370,"02    WARTET …",22,ICE)
			top=475
		"settings":
			top=234
			width=560
			txt(x,625,"Mit ← / → ändern oder linke / rechte Hälfte anklicken.",16,MUTE)
		"help":
			_roles(x,210)
			txt(x,309,"WASD bewegt euch relativ zur Blickrichtung.",17,PAPER)
			txt(x,425,"Bewegt die Maus, um zu schauen und zu zielen.",17,PAPER)
			txt(x,505,"BEIDE  /  MAUSTASTEN",28,ORANGE,true)
			txt(x,543,"Wählt dieselbe Hand im Zeitfenster der Lobby.",17,PAPER)
			txt(x,575,"Verschiedene Klicks heben sich auf.",17,PAPER)
			txt(760,252,"AUF DER FLUCHT",31,PAPER,true)
			txt(760,309,"LEERTASTE   Gemeinsam springen",18,ICE)
			txt(760,351,"SHIFT       Beide zum Rutschen halten",18,ORANGE)
			txt(760,404,"Beide halten auch im Schacht gedrückt.",17,PAPER)
			txt(760,455,"Die Shotgun braucht präzises Timing.",17,PAPER)
			txt(760,498,"Links schießen, rechts nachladen.",17,PAPER)
			txt(760,571,"ESC    Pause für beide",17,MUTE)
			top=651
		"pause":
			txt(x,249,g.level_title(),21,ORANGE)
			txt(x,296,"Beide Spieler sind angehalten.",17,MUTE)
			top=373
			txt(733,260,"CHECKPOINTS   "+("AN" if g.checkpoints else "AUS"),22,GREEN if g.checkpoints else ORANGE)
			txt(733,314,g.lesson_key(1)+"   /   SPRINGEN",18,PAPER)
			txt(733,356,g.lesson_key(2)+"   /   RUTSCHEN UND KRIECHEN",18,PAPER)
			txt(733,421,"RECHTS   Tor öffnen oder Waffe nehmen",18,ICE)
			txt(733,523,g.LEVELS[g.difficulty],18,ICE)
			txt(733,470,"Beachtet die Handanzeige am Schalter.",17,MUTE)
		"dead","won":
			txt(x,245,g.level_title(),22,ORANGE)
			var lines:Array
			if g.screen=="won":
				lines=["Drei Treffer. Das Wesen rührt sich nicht mehr.","Im Morgenlicht steht ihr wieder auf der Straße."]
			elif g.fall_death:
				lines=["Ihr seid in die Tiefe gestürzt.","Lasst euch für den Anlauf etwas Platz."]
			elif g.deck==4:
				lines=["Zielt auf Kopf oder Brust. Nach jedem Schuss","müsst ihr beide rechts nachladen. %d ms!"%g.window_ms()]
			else:
				lines=["Er hat euch eingeholt. Sagt die Richtung an,","bevor ihr springt oder unter Rohren durchtaucht."]
			for i in lines.size(): txt(x,316+i*34,lines[i],19,PAPER)
			txt(x,424,"NEUSTARTS   %d      ZEIT   %02d:%02d" % [g.retries,int(g.elapsed/60),int(g.elapsed)%60],17,ICE)
			txt(x,462,"SYNCHRON   %d      ABBRÜCHE   %d" % [g.matches,g.clashes],16,PAPER)
			if g.mode=="guest": txt(x,497,"Wartet auf den Host …",18,MUTE)
			top=520
	_buttons(x,top,width,gap)
	if tip_time>0:
		rect(x,684,820,38,DARK)
		txt(x+11,710,tooltip,17,ORANGE)
	line(x,737,637,737,Color(.7,.82,.83,.21))
	draw_circle(Vector2(x+5,766),4,GREEN if g.net.available else ORANGE)
	txt(x+21,772,"STEAM VERBUNDEN" if g.net.available else "STEAM OFFLINE",14,MUTE)
	txt(637,772,"BUILD  0.3    /    WINDOWS",14,MUTE,false,2)

func _timing(x:int,y:int):
	txt(x,y,g.LEVELS[g.difficulty],32,ORANGE,true)
	for i in 4:
		txt(x,y+47+i*35,["Hände","Sprung","Abwehr","Shotgun"][i],18,PAPER)
		txt(x+350,y+47+i*35,str(g.WINDOWS[g.difficulty][i])+" ms",18,ICE,false,2)

func _roles(x,y):
	txt(x,y+58,"01    KÖRPER",32,ORANGE,true)
	txt(x,y+174,"02    BLICK",32,ICE,true)

func _buttons(x,top,width,gap):
	boxes.clear()
	for i in choices.size():
		var y:int=top+i*gap
		var sel:bool=i==selected
		boxes.append(Rect2(x,y,width,gap-4))
		if sel:
			rect(x,y,width,gap-4,ORANGE)
			txt(x+width-22,y+35,"›",32,INK,true,2)
		else:
			rect(x,y,width,gap-4,Color(.065,.098,.109,.7))
			rect(x,y,2,gap-4,Color(.56,.71,.73,.32))
		txt(x+21,y+34,choices[i][0].to_upper(),25,INK if sel else PAPER,true)
		if g.screen=="settings" and i<5:
			txt(x+width-55,y+33,g.setting(i),19,INK if sel else ICE,false,2)

func _play():
	var time:float=g.t
	var hand:int=g.pact.state
	var tremor:=hand==C.Result.CONFLICT
	var shake:=Vector2(sin(time*94)*9,cos(time*79)*4) if tremor else Vector2.ZERO
	var color:Color=ORANGE if tremor or hand in [C.Result.MOVED,C.Result.TIMEOUT] else (GREEN if hand==C.Result.MATCH else PAPER)
	var objective:String=["Erreicht die Fabrik.","Erreicht die Kranhalle.","Durchquert die Lüftung.","Flieht zum Werkschutz.","Tötet das Wesen."][g.deck] if g.deck<5 else g.Trip.objective(g.world.kind)
	if g.deck==1 and -g.pos.z>=g.Course.BELT_START-4 and -g.pos.z<g.Course.BELT_END:
		objective="Band zieht links! Gegensteuern."
	if g.safe and g.deck!=2:objective="Sucht "+("den Hauptschalter." if g.deck==1 else ("die Kühlpumpe." if g.deck==3 else "die Shotgun."))
	txt(44,56,g.level_title(),25,PAPER,true)
	txt(45,83,objective,16,PAPER)
	if g.deck>=5:g.world.overlay(self,g)
	elif g.safe:
		txt(45,115,"SICHERER BEREICH",18,GREEN,true)
	elif g.active and g.health>0:
		var ratio:float=clampf(g.spacing/22.,0.,1.)
		rect(45,103,175,4,Color(.11,.12,.13,.8))
		rect(45,103,175*ratio,4,ORANGE if ratio<.45 else ICE)
		txt(45,131,"ABSTAND   %02d M"%maxi(0,roundi(g.spacing)),15,PAPER)
	txt(1395,56,"KÖRPER  +  BLICK" if g.mode=="local" else ("01   KÖRPER" if g.mode=="host" else "02   BLICK"),22,ICE,true,2)
	txt(1394,84,"CHECKPOINTS   "+("AN" if g.checkpoints else "AUS"),15,MUTE,false,2)
	var hp_color:Color=GREEN if g.vitality>35 else ORANGE
	txt(1395,117,"LEBEN   %03d"%g.vitality,16,hp_color,false,2)
	rect(1245,126,150,5,DARK)
	rect(1245,126,1.5*g.vitality,5,hp_color)
	if g.flare:txt(45,161,"NOTFACKEL   /   BEREIT",15,ORANGE)
	if g.health<=0:
		txt(720,635,"DREI TREFFER   /   ZIEL ELIMINIERT",28,PAPER,true,1)
		return
	var v:Vector3=g.goal()-g.pos
	var a:=wrapf(atan2(v.x,-v.z)+g.yaw,-PI,PI)
	if (g.safe and g.deck!=2) or (g.armed and absf(a)>.77):
		var p:=Vector2(720+clampf(a*185.,-244,244),64)
		draw_polyline(PackedVector2Array([p+Vector2(-8,5).rotated(a),p+Vector2(0,-6).rotated(a),p+Vector2(8,5).rotated(a)]),GREEN if g.safe else ORANGE,3.,true)
		if g.safe and g.deck!=2:txt(p.x,p.y+27,str(ceili(v.length()))+" m",15,ICE,false,1)
	if g.armed:
		var c:=ORANGE if g.on_target() else PAPER
		for i in 4:
			var vec:=Vector2.UP.rotated(i*PI*.5)
			draw_line(Vector2(720,405)+vec*9,Vector2(720,405)+vec*19,c,2.,true)
		for j in 3:
			rect(670+35*j,94,30,6,ORANGE if j<g.health else DARK)
	else:
		draw_circle(Vector2(720,405),4,Color(0,0,0,.7))
		draw_circle(Vector2(720,405),2.3,PAPER)
	var label:=""
	var key:=0
	var urgent:=false
	var focus:int=g._focus()
	if g.scare>0:return
	if g.tutorial==1:
		label="SPRINGEN   /   BEIDE "+g.lesson_key(1)
		urgent=true
	elif g.tutorial==2:
		label="RUTSCHEN   /   BEIDE "+g.lesson_key(2)+" HALTEN"
		urgent=true
	elif g.panic>0:
		label="ABWEHREN"
		key=g.reaction
		urgent=true
	elif g.curtain>0:label="TOR ÖFFNET"
	elif g.armed:
		label="SCHIESSEN" if g.loaded else "NACHLADEN"
		key=1 if g.loaded else 2
		if g.pump>0:
			label="LÄDT …"
			key=0
		if g.boss_fade>0 and g.loaded:
			label="ER WECHSELT DIE SEITE"
			key=0
	elif focus==7:
		label="NOTFACKEL NEHMEN"
		key=1
	elif focus==1:
		label="STROM AN" if g.deck==1 else "KÜHLUNG AN"
		key=1 if g.deck==1 else 2
	elif focus==2:
		label="TOR HOCHZIEHEN"
		key=2
	elif focus==3:
		label="SHOTGUN NEHMEN"
		key=2
	elif g.safe and g.deck!=2 and v.length()<3.35:label="AUF DAS ZIEL SCHAUEN"
	if label!="":
		var tint:=ORANGE if urgent else (GREEN if g.safe else PAPER)
		var message:String=label+("    ·    BEIDE "+("LINKS" if key==1 else "RECHTS") if key>0 else "")
		var width:float=maxf(240.,BOLD.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+55)
		rect(720-width*.5,498,width,47,DARK)
		txt(720,531,message,25,tint,true,1)
		if g.panic>0:rect(720-width*.5,545,width*g.panic/g.panic_limit(),5,ORANGE)
	if g.story_time>0 and g.panic<=0:
		rect(266,146,908,91,DARK)
		rect(266,146,3,91,ORANGE)
		txt(720,178,g.story_title,22,ORANGE,true,1)
		txt(720,214,g.story_line,17,PAPER,false,1)
	if g.notice_time>0:txt(720,594,g.notice,23,ORANGE,true,1)
	var readings:=["","ZWEITER KLICK …","SYNCHRON","ABBRUCH  /  KEINE AKTION","ZU SPÄT","ZIEL VERLOREN"]
	var status:String=readings[hand]
	if hand==0 and g.armed:status="%d MS"%g.window_ms()
	if g.deck==0 and not g._unlocked(1):return
	if status!="":
		txt(720+shake.x,670+shake.y,status,22,color,true,1)
	for i in 2:
		var center:=Vector2(604+i*232,718)+shake*(1 if i==0 else -1)
		var vote:int=g.pact.votes[i]
		var accent:Color=ORANGE if tremor else (GREEN if hand==C.Result.MATCH else (ORANGE if i==0 else ICE))
		rect(center.x-84,center.y-28,168,56,DARK)
		rect(center.x-84,center.y+26,168,2,accent if vote!=0 else Color(MUTE,.52))
		var held:bool=g.holds&(1<<i)!=0 and g._unlocked(2)
		if vote==3 or (vote==0 and held):
			txt(center.x-63,center.y+8,"↑" if vote==3 else "↓",28,accent)
		else:_mouse(center+Vector2(-59,0),vote,accent)
		txt(center.x-35,center.y-4,"01 KÖRPER" if i==0 else "02 BLICK",14,MUTE)
		txt(center.x-35,center.y+18,["TIEF" if held else "—","LINKS","RECHTS","SPRUNG"][vote],21,accent if vote or held else PAPER,true)
	heartbeat(694+shake.x,718+shake.y,52,color if hand else MUTE,12. if hand else 6.)
	if hand==C.Result.WAITING:
		rect(520,754,400,4,Color(.05,.08,.08,.72))
		rect(520,754,400*g.pact.remaining,4,ORANGE)
	if g.armed:
		txt(45,751,(g.local_key(1) if g.mode=="local" else "L")+"   SCHUSS",18,PAPER,true)
		txt(1395,751,"NACHLADEN   "+(g.local_key(2) if g.mode=="local" else "R"),18,PAPER,true,2)
	if g.threat>.22:heartbeat(666,777,108,Color(ORANGE,g.threat),8+sin(time*12)*5)

func _mouse(p:Vector2,vote:int,accent:Color):
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(.012,.024,.027)
	style.set_border_width_all(2)
	style.border_color=accent if vote else MUTE
	style.set_corner_radius_all(10)
	draw_style_box(style,Rect2(p-Vector2(13,18),Vector2(26,36)))
	if vote:
		rect(p.x+(-10 if vote==1 else 1),p.y-12,9,10,accent)
	line(p.x,p.y-17,p.x,p.y-2,MUTE,1.3)
	line(p.x-12,p.y-1,p.x+12,p.y-1,MUTE,1.3)
