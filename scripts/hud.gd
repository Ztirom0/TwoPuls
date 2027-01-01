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
					if not g.saved.is_empty():
						choices.append(["Fortsetzen  /  Ebene %02d"%(7+g.saved[0]),"checkpoint"])
					choices.append(["Abstieg starten","begin"])
				choices.append(["Freund einladen","invite"])
				choices.append(["Lobby-ID kopieren","copy"])
			choices.append(["Lobby verlassen","leave"])
		"local":
			choices=[["Controller  +  Maus","pad"],["Zwei Controller","pads"],["Zwei Tastaturen","twins"],["Eine Tastatur  +  Maus","shared"],["Zurück","home"]]
		"checkpoint":
			choices=[["Fortsetzen  /  Ebene %02d"%(7+g.saved[0]),"checkpoint"],["Neuer Abstieg","fresh"],["Zurück","local"]]
		"pair": choices=[["Zurück","local"]]
		"join": choices=[["ID einfügen","paste"],["Beitreten","connect"],["Zurück","home"]]
		"settings":
			choices=[["Mausempfindlichkeit","sensitivity"],["Lautstärke","volume"],["Grafik","quality"],["Vollbild","fullscreen"],["Kamerabewegung","sway"],["Zurück","settings_back"]]
		"help": choices=[["Zurück","home"]]
		"pause": choices=[["Weiterspielen","resume"],["Einstellungen","settings"],["Zum Hauptmenü","leave"]]
		"dead","next","won":
			if g.mode!="guest":
				choices.append([{"dead":"Ebene wiederholen","next":"Weiter absteigen","won":"Noch einmal"}[id],"continue"])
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
	var heading:={"lobby":"STEAM-LOBBY","local":"LOKALER KOOP","help":"ZWEI IN EINEM","settings":"EINSTELLUNGEN","join":"BEITRETEN","pair":"TASTATUREN","checkpoint":"SPIELSTAND","pause":"PAUSE","dead":"PULS VERLOREN","next":"EBENE GESICHERT","won":"OBEN ANGEKOMMEN"}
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
			txt(1337,722,"−  8 4   M",15,MUTE,false,2)
		"lobby":
			txt(x,244,"01   KÖRPER     "+("DU" if g.net.hosting else g.net.peer_name.left(19)),21,PAPER)
			txt(x,288,"02   BLICK      "+("DU" if not g.net.hosting else (g.net.peer_name.left(19) if g.net.connected else "WARTET …")),21,ICE)
			txt(x,355,"LOBBY-ID    "+(str(g.net.lobby) if g.net.lobby else "…"),18,ORANGE)
			txt(x,389,g.net.message.left(55),16,MUTE)
			top=400 if choices.size()>4 else 461
		"join":
			txt(x,252,"STEAM-LOBBY-ID  /  EINGEBEN ODER EINFÜGEN",17,MUTE)
			rect(x,276,497,62,DARK)
			txt(x+16,317,g.code+("_" if fmod(g.t,1.0)<.6 else ""),26,PAPER)
			top=380
		"local":
			txt(x,239,"Wählt eure Geräte vor dem Start.",18,MUTE)
			top=293
			_roles(684,236)
			var desc=[
				["LINKER STICK  ·  LB / RB","MAUS  ·  LINKS / RECHTS"],
				["PAD 1   LINKER STICK  ·  LB / RB","PAD 2   RECHTER STICK  ·  LB / RB"],
				["TASTATUR 1   WASD  ·  Q / E","TASTATUR 2   PFEILE ODER MAUS  ·  Q / E"],
				["WASD  ·  Q / E","MAUS  ·  LINKS / RECHTS"],
				["",""]][selected]
			txt(684,332,desc[0],17,PAPER)
			txt(684,448,desc[1],17,PAPER)
			txt(684,553,"Verbundene Controller   "+str(Input.get_connected_joypads().size()),16,MUTE)
		"checkpoint":
			txt(x,249,g.world.PLACES[g.saved[0]],24,ICE,true)
			txt(x,298,"Gespeichert wird jeweils der Beginn einer Ebene.",17,MUTE)
			top=368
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
			txt(x,309,"WASD zum Laufen. Im Notfall rennt ihr automatisch.",17,PAPER)
			txt(x,425,"Bewegt die Maus, um zu schauen und zu zielen.",17,PAPER)
			txt(x,505,"BEIDE  /  MAUSTASTEN",28,ORANGE,true)
			txt(x,543,"Wählt dieselbe Hand innerhalb von 1,1 Sekunden.",17,PAPER)
			txt(x,575,"Verschiedene Klicks heben sich auf.",17,PAPER)
			txt(760,252,"OHNE ZIEL",31,PAPER,true)
			txt(760,309,"LINKS    Lichtblitz gegen den Verfolger",18,ICE)
			txt(760,351,"RECHTS   Adrenalinschub zur Flucht",18,ORANGE)
			txt(760,430,"AN DER SCHALTTAFEL",31,PAPER,true)
			txt(760,479,"Zielt auf den Hebel und folgt der Anzeige.",17,PAPER)
			txt(760,510,"Schaltet A, B und C frei. Zurück zum Aufzug.",17,PAPER)
			txt(760,571,"ESC    Pause und Karte",17,MUTE)
			top=651
		"pause":
			txt(x,249,g.level_title(),21,ORANGE)
			txt(x,296,"Beide Spieler sind angehalten.",17,MUTE)
			top=373
			_map()
		"dead","next","won":
			var won:bool=g.screen=="won"
			txt(x,245,g.level_title(),22,ORANGE)
			var lines:Array
			if won:
				lines=["Die Türen öffnen sich. Ihr hört zwei Herzschläge.","Zum ersten Mal schlagen sie getrennt."] if g.found_count()==16 else ["Die Türen öffnen sich. Ihr zählt drei Schatten.","Etwas ist mit euch nach oben gefahren."]
			elif g.screen=="dead":
				lines=["Wenn er nahe ist, dreht euch zu ihm um.","Blendet ihn gemeinsam mit Linksklick."] if g.deck not in [2,6] else ["Er hält still, solange ihr ihn anseht.","Weicht rückwärts zum nächsten Schalter aus."]
			else:
				lines=["Der Aufzug fährt tiefer. Nächster Halt",g.world.PLACES[g.deck+1]+"   /   "+g.JOBS[g.deck+1]]
			for i in lines.size(): txt(x,316+i*34,lines[i],19,PAPER)
			txt(x,424,"BÄNDER   %d / 16      ZEIT   %02d:%02d" % [g.found_count(),int(g.elapsed/60),int(g.elapsed)%60],17,ICE)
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
	txt(637,772,"BUILD  0.1    /    WINDOWS",14,MUTE,false,2)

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

func _map():
	var x:=809
	var y:=194
	var s:=32 if g.deck<4 else 24
	txt(x,y-27,"KARTE   /   "+g.world.PLACES[g.deck],20,PAPER)
	for row in g.world.size:
		for col in g.world.size:
			rect(x+col*s,y+row*s,s,s,Color("3c5054") if g.world.free_cell(Vector2i(col,row)) else Color("0d171a"))
	for j in 4:
		var cell:Vector2i=g.world.CELLS[j]
		txt(x+s*(cell.x+.5),y+s*(cell.y+.79),["A","B","C","↑"][j],24,GREEN if g.need(j)==0 else ORANGE,true,1)
	var p:=Vector2(x+s*(g.world.CELLS[3].x+.5+g.pos.x/4),y+s*(g.world.CELLS[3].y+.5+g.pos.z/4))
	draw_circle(p,6,PAPER)
	draw_line(p,p+Vector2.UP.rotated(-g.yaw)*15,PAPER,3)
	txt(x,y+458,"↑  AUFZUG       ●  IHR",16,MUTE)


func _play():
	var time:float=g.t
	var hand:int=g.pact.state
	var tremor:=hand==C.Result.CONFLICT
	var shake:=Vector2(sin(time*94)*9,cos(time*79)*4) if tremor else Vector2.ZERO
	var color:Color=ORANGE if hand in [C.Result.CONFLICT,C.Result.MOVED,C.Result.TIMEOUT] else (GREEN if hand==C.Result.MATCH else PAPER)
	txt(44,56,g.level_title(),24,PAPER,true)
	txt(45,83,g.mission(),15,MUTE)
	for i in 3:
		var active:bool=g.need(i)==0
		rect(45+i*42,98,34,32,Color(.02,.05,.06,.69))
		rect(45+i*42,128,34,2,GREEN if active else ORANGE)
		txt(62+i*42,121,["A","B","C"][i],21,GREEN if active else PAPER,true,1)
	txt(1395,56,"KÖRPER  +  BLICK" if g.mode=="local" else ("01   KÖRPER" if g.mode=="host" else "02   BLICK"),22,ICE,true,2)
	txt(1394,84,"BÄNDER  %d/16" % g.found_count(),15,MUTE,false,2)
	if g.guide!="" and g.grapple<=0:
		var a:float=g.bearing
		var p:=Vector2(720+clampf(a*196.,-270,270),61)
		var rot:=clampf(a,-PI,PI)
		draw_polyline(PackedVector2Array([p+Vector2(-7,4).rotated(rot),p+Vector2(0,-6).rotated(rot),p+Vector2(7,4).rotated(rot)]),ORANGE,2.7,true)
		txt(p.x,p.y+27,g.guide,16,PAPER,false,1)
	# Torso and gaze share the same sight line.
	draw_circle(Vector2(720,405),3.7,Color(0,0,0,.7))
	draw_circle(Vector2(720,405),2.3,PAPER)
	if g.grapple>0:
		rect(457,421,526,140,DARK)
		txt(720,460,"LETZTE CHANCE",23,ORANGE,true,1)
		txt(720,524,"BEIDE LINKS!" if g.counter==1 else "BEIDE RECHTS!",58,PAPER,true,1)
		rect(457,555,526*clampf(g.grapple/2.45,0.,1.),6,ORANGE)
	elif g.focus!=-1:
		draw_arc(Vector2(720,405),11.,0,TAU,32,Color(PAPER,.74),1.6,true)
		var prompt:String=g.hint()
		var width:float=maxf(336.,MONO.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42)
		rect(720-width*.5,461,width,42,DARK)
		txt(720,489,prompt,18,PAPER,false,1)
		var extra:String=g.detail()
		if extra!="":
			rect(720-width*.5,505,width,36,DARK)
			txt(720,529,extra,17,GREEN if g.deck==5 and g.in_phase() else ORANGE,false,1)
			if g.deck==5 and g.focus<3:
				rect(570,550,300,5,ORANGE)
				rect(570,550,184,5,GREEN)
				rect(570+300*fmod(g.age,4.4)/4.4,546,4,13,PAPER)
	if g.story_time>0 and g.grapple<=0:
		rect(301,151,838,91,DARK)
		rect(301,151,3,91,ORANGE)
		txt(720,183,g.story_title,22,ORANGE,true,1)
		txt(720,219,g.story_line,17,PAPER,false,1)
	if g.notice_time>0:
		txt(720,600,g.notice,23,ORANGE,true,1)
	var readings:=["","ZWEITER KLICK …","SYNCHRON","ABBRUCH  /  KEINE AKTION","ZU SPÄT","ZIEL VERLOREN"]
	var status:String=readings[hand]
	if hand==0 and g.focus>=0 and g.focus<=3: status="BEIDE KLICKEN"
	if status!="":
		txt(720+shake.x,670+shake.y,status,22,color,true,1)
	for i in 2:
		var center:=Vector2(604+i*232,718)+shake*(1 if i==0 else -1)
		var vote:int=g.pact.votes[i]
		var accent:Color=ORANGE if tremor else (GREEN if hand==C.Result.MATCH else (ORANGE if i==0 else ICE))
		rect(center.x-84,center.y-28,168,56,DARK)
		rect(center.x-84,center.y+26,168,2,accent if vote!=0 else Color(MUTE,.52))
		_mouse(center+Vector2(-59,0),vote,accent)
		txt(center.x-35,center.y-4,"01 KÖRPER" if i==0 else "02 BLICK",14,MUTE)
		txt(center.x-35,center.y+18,["—","LINKS","RECHTS"][vote],21,accent if vote else PAPER,true)
	heartbeat(694+shake.x,718+shake.y,52,color if hand else MUTE,12. if hand else 6.)
	if hand==C.Result.WAITING:
		rect(520,754,400,4,Color(.05,.08,.08,.72))
		rect(520,754,400*g.pact.remaining,4,ORANGE)
	if g.focus==-1:
		var k:String="L" if g.mode!="local" else g.local_key(1)
		var r:String="R" if g.mode!="local" else g.local_key(2)
		txt(45,751,k+"   BLITZ"+("   %ds"%ceili(g.cool) if g.cool>0 else ""),18,MUTE if g.cool>0 else PAPER,true)
		txt(1395,751,"SCHUB   "+r+("   %ds"%ceili(g.boost_cd) if g.boost_cd>0 else ""),18,MUTE if g.boost_cd>0 else PAPER,true,2)
		rect(45,765,151*(1-g.cool/8.),3,ICE)
		rect(1244+151*g.boost_cd/12.,765,151*(1-g.boost_cd/12.),3,ORANGE)
	if g.threat>.22:
		heartbeat(666,777,108,Color(ORANGE,g.threat),8+sin(time*12)*5)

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
