extends Node3D
const BOLD = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const MONO = preload("res://assets/fonts/IBMPlexMono-Medium.ttf")
const DECAY = preload("res://assets/decay.gdshader")
const FIELD = preload("res://assets/field.png")
const MAPS = [[
	"#############",
	"#.....#.....#",
	"#.###.#.###.#",
	"#.#.......#.#",
	"#.#.##.##.#.#",
	"#...##.##...#",
	"#.###...###.#",
	"#...#...#...#",
	"#.#.#...#.#.#",
	"#.#.......#.#",
	"#.###.#.###.#",
	"#.....#.....#",
	"#############"
],[
	"#############",
	"#...........#",
	"#.#.#####.#.#",
	"#.#.......#.#",
	"#.##.....##.#",
	"#....#.#....#",
	"###.##.##.###",
	"#...#...#...#",
	"#.#.##.##.#.#",
	"#.#.......#.#",
	"#.###.#.###.#",
	"#.....#.....#",
	"#############"
],[
	"#############",
	"#.....#.....#",
	"###.#.#.#.###",
	"#...#...#...#",
	"#.###.#.###.#",
	"#.....#.....#",
	"#.###...###.#",
	"#...#.#.#...#",
	"###...#...###",
	"#...........#",
	"#.#.#.#.#.#.#",
	"#...#.#.#...#",
	"#############"
],[
	"#############",
	"#...........#",
	"#.###.#.###.#",
	"#...#...#...#",
	"###.##.##.###",
	"#...##.##...#",
	"#.#.......#.#",
	"#.###...###.#",
	"#...##.##...#",
	"#.#.......#.#",
	"#.###.#.###.#",
	"#.....#.....#",
	"#############"
]]
var deck:=0
var PLAN:Array
var CELLS = [Vector2i(1,7),Vector2i(6,3),Vector2i(11,7),Vector2i(6,9)]
var size:=13
var theme:=0
const DIRS = [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]
const TAPES = [[Vector2i(1,1),Vector2i(11,11)],[Vector2i(11,1),Vector2i(3,11)],[Vector2i(5,1),Vector2i(9,11)],[Vector2i(3,3),Vector2i(9,3)],
[Vector2i(15,1),Vector2i(1,13)],[Vector2i(1,1),Vector2i(15,13)],[Vector2i(15,3),Vector2i(1,9)],[Vector2i(1,1),Vector2i(15,1)]]
const PLACES=["PUMPWERK","KESSELHAUS","KÜHLTRAKT","TIEFSPEICHER","SIGNALARCHIV","SCHLEUSEN","FUNDAMENT","SCHACHT NULL"]
const JOBS=["RELAIS","VENTIL","SPEICHER","SPERRE","KONSOLE","PUMPE","SPIEGEL","AUSGANG"]
const MARKS = ["A","B","C","↑"]
const COLD = Color("a0e2e8")
const WARM = Color("ff6131")
const SAFE = Color("76ffd1")
const H = 3.5
var nav := AStarGrid2D.new()
var paint := {}
var batches := {}
var rng := RandomNumberGenerator.new()
var flickers := []
var rotors := []
var panels := []
var targets := []
var env := Environment.new()
var blackout := 0.0
var hanging:=[]
var lights:=[]
var units := {}
var root := Transform3D.IDENTITY
var dust: GPUParticles3D

func _ready():
	rng.seed = 304 + deck*131
	theme=[0,1,2,3,0,2,1,3][deck]
	if deck<4:
		PLAN=MAPS[deck]
	else:
		size=17
		CELLS=[Vector2i(1,[3,7,5,11][deck-4]), Vector2i([9,11,5,7][deck-4],1), Vector2i(15,[9,5,11,7][deck-4]),Vector2i(9,15)]
		_deep_layout()
	_environment()
	_materials()
	nav.region = Rect2i(0,0,size,size)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	nav.update()
	for y in range(size):
		for x in range(size):
			var c := Vector2i(x,y)
			nav.set_point_solid(c,not free_cell(c))
			if free_cell(c):
				_tile(c)
	for i in 4:
		_panel(i)
	for i in 2:
		_tape(i)
	_signs()
	_flush()

func _environment():
	var world := WorldEnvironment.new()
	add_child(world)
	world.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d161c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("88aab9")
	env.ambient_light_energy = .058
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.26
	env.tonemap_white = 4.
	env.fog_enabled = true
	env.fog_density = .029
	env.fog_light_color = [Color("26465a"),Color("582a1d"),Color("1b385e"),Color("421819"),Color("164337"),Color("184158"),Color("51302a"),Color("3e1024")][deck]
	env.fog_light_energy = .42
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = [.033,.047,.061,.037][theme]
	env.volumetric_fog_albedo = Color("9cafba")
	env.volumetric_fog_length = 36
	env.volumetric_fog_ambient_inject = .06
	env.volumetric_fog_detail_spread = 2.
	env.ssao_enabled = true
	env.ssao_radius = .85
	env.ssao_intensity = 2.8
	env.ssr_enabled = true
	env.ssr_max_steps = 44
	env.glow_enabled = true
	env.glow_intensity = .8
	env.glow_bloom = .06
	env.glow_hdr_threshold = .95
	dust = GPUParticles3D.new()
	add_child(dust)
	dust.amount = 650
	dust.lifetime = 9.
	dust.preprocess = 9.
	dust.visibility_aabb = AABB(Vector3(-10,-5,-10),Vector3(20,10,20))
	var pp := ParticleProcessMaterial.new()
	pp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pp.emission_box_extents = Vector3(6,2,6)
	pp.gravity = Vector3(.012,-.038,.003)
	pp.scale_min = .32
	pp.scale_max = 1.1
	pp.initial_velocity_min = .02
	pp.initial_velocity_max = .14
	pp.direction = Vector3(.1,0.,-.1)
	pp.spread = 180
	dust.process_material = pp
	var quad := QuadMesh.new()
	quad.size = Vector2(.007,.007)
	var pm := StandardMaterial3D.new()
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.albedo_color = Color(.64,.74,.72,.44)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = pm
	dust.draw_pass_1 = quad

func _materials():
	for d in [["wall","918d80",0],["floor","515855",1],["rust","79553f",2],["steel","47504d",2],["red","a33d27",2],["stripe","ffaa36",3],["rubber","161b1f",4],["cloth","606861",4],["skin","af9984",4],["brass","b58b51",2],["dark","0c0d0e",4]]:
		var m := ShaderMaterial.new()
		m.shader = DECAY
		m.set_shader_parameter("field_tex",FIELD)
		m.set_shader_parameter("paint",Color(d[1]))
		m.set_shader_parameter("kind",d[2])
		paint[d[0]] = m
	for d in [["cold",COLD,5.],["warm",WARM,5.],["safe",SAFE,3.8],["dim",Color("fee1b1"),.65],["eye",Color("ffcea0"),3.]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = d[1]
		m.emission_enabled = true
		m.emission = d[1]
		m.emission_energy_multiplier = d[2]
		paint[d[0]] = m
	var cube := BoxMesh.new()
	var tube := CylinderMesh.new()
	tube.top_radius=.5
	tube.bottom_radius=.5
	tube.height=1.
	tube.radial_segments=14
	tube.rings=1
	var oval := SphereMesh.new()
	oval.radial_segments=14
	oval.rings=7
	oval.height=1
	units={"b":cube,"t":tube,"s":oval}

func group(parent: Node, pos:=Vector3.ZERO, yaw:=0.0) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position=pos
	n.rotation.y=yaw
	return n

func shape(parent: Node, what: String, mat: String, pos: Vector3, size: Vector3, rot:=Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh=units[what]
	mesh.material_override=paint[mat]
	parent.add_child(mesh)
	mesh.transform=Transform3D(Basis.from_euler(rot).scaled_local(size),pos)
	return mesh

func batch(what: String, mat: String, pos: Vector3, size: Vector3, rot:=Vector3.ZERO):
	var t := root * Transform3D(Basis.from_euler(rot).scaled_local(size),pos)
	var cell := Vector2i(floori(t.origin.x/16),floori(t.origin.z/16))
	var key := "%s %s %d %d" % [what,mat,cell.x,cell.y]
	if not batches.has(key): batches[key]=[]
	batches[key].append(t)

func box(pos: Vector3, size: Vector3, mat: String, rot:=Vector3.ZERO):
	batch("b",mat,pos,size,rot)

func pipe(pos: Vector3, diameter: float, length: float, mat: String, along:=0):
	batch("t",mat,pos,Vector3(diameter,length,diameter),[Vector3.ZERO,Vector3(0,0,PI/2),Vector3(PI/2,0,0)][along])

func _flush():
	for k in batches:
		var pieces: PackedStringArray = k.split(" ")
		var m := MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=units[pieces[0]]
		m.instance_count=batches[k].size()
		for i in m.instance_count:
			m.set_instance_transform(i,batches[k][i])
		var node := MultiMeshInstance3D.new()
		node.visibility_range_end=49.
		node.multimesh=m
		node.material_override=paint[pieces[1]]
		add_child(node)
	batches.clear()

func label(pos:Vector3, text:String, height:float, color:Color, parent:Node=null, mono:=false) -> Label3D:
	var l := Label3D.new()
	l.font=MONO if mono else BOLD
	l.font_size=96
	l.pixel_size=height/75.
	l.text=text
	l.modulate=color
	l.outline_size=0
	l.double_sided=false
	l.visibility_range_end=28.
	l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if parent:
		parent.add_child(l)
		l.position=pos
	else:
		add_child(l)
		l.transform=root*Transform3D(Basis.IDENTITY,pos)
	return l

func light(pos:Vector3, tint:Color, power:float, radius:float, parent:Node=null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color=tint
	l.light_energy=power
	l.omni_range=radius
	l.omni_attenuation=1.45
	l.light_volumetric_fog_energy=.72
	if not parent: lights.append([l,power])
	l.distance_fade_enabled=true
	l.distance_fade_begin=22
	l.distance_fade_length=8
	if parent:
		parent.add_child(l)
		l.position=pos
	else:
		add_child(l)
		l.position=root*pos
	return l

func free_cell(c:Vector2i) -> bool:
	return c.x>=0 and c.y>=0 and c.x<size and c.y<size and PLAN[c.y][c.x]=="."

func at(c:Vector2i) -> Vector3:
	return Vector3((c.x-CELLS[3].x)*4,0,(c.y-CELLS[3].y)*4)

func cell(v:Vector3) -> Vector2i:
	return Vector2i(roundi(v.x/4)+CELLS[3].x,roundi(v.z/4)+CELLS[3].y)

func yaw(d:Vector2i) -> float:
	return atan2(-d.x,-d.y)

func clear_line(a:Vector3,b:Vector3) -> bool:
	var steps:=ceili(a.distance_to(b)*3.3)
	for i in range(1,steps):
		if not free_cell(cell(a.lerp(b,float(i)/steps))): return false
	return true

func slide(p:Vector3, delta:Vector3, radius:=.44) -> Vector3:
	for axis in [0,2]:
		var next:=p
		next[axis]+=delta[axis]
		var ok:=true
		for x in [-radius,radius]:
			for z in [-radius,radius]:
				if not free_cell(cell(next+Vector3(x,0,z))): ok=false
		if radius>.3:
			for target in targets:
				var station_point:=Vector3(target.x,0,target.z)
				if next.distance_squared_to(station_point)<.66 and next.distance_squared_to(station_point)<p.distance_squared_to(station_point):
					ok=false
		if ok: p=next
	return p

func _tile(c:Vector2i):
	root=Transform3D(Basis.IDENTITY,at(c))
	box(Vector3(0,-.09,0),Vector3(4,.18,4),"floor")
	box(Vector3(0,H+.1,0),Vector3(4,.2,4),"wall")
	var wide:=free_cell(c+Vector2i.LEFT) and free_cell(c+Vector2i.RIGHT)
	if wide: root.basis=Basis(Vector3.UP,PI/2)
	for x in [-1.46,-1.13,1.35]:
		var d:=.22 if x< -1.2 else .125
		pipe(Vector3(x,3.18,0),d,4,"red" if x==1.35 else "rust",2)
		for z in [-1.76,.86]:
			pipe(Vector3(x,3.18,z),d+.068,.09,"steel",2)
			box(Vector3(x,3.39,z),Vector3(.06,.27,.078),"steel")
	box(Vector3(0,3.39,-1.87),Vector3(4,.18,.19),"steel")
	if rng.randf()<.38:
		var side:=1.0 if rng.randf()>.5 else -1.
		for i in 12:
			var z:=i/12.0
			var h:=3.4-sin(z*PI)*.74
			var end:=3.4-sin((z+1./12)*PI)*.74
			pipe_rot(Vector3(side*.85,(h+end)*.5,-1.8+3.6*(z+1./24)),Vector2(.3,end-h).length()+.017,atan2(.3,end-h))
	if (c.x+c.y)%3==0 or c in [Vector2i(6,6), Vector2i(6,8),Vector2i(6,4)]:
		var hot:bool= (c.x*3+c.y)%5==0 or c == Vector2i(6,6) or theme in [1,3]
		if c == Vector2i(6,8): hot=deck==3
		box(Vector3(0,3.31,0),Vector3(1.62,.24,.29),"steel")
		for z in [-.07,.07]:
			pipe(Vector3(0,3.17,z),.065,1.4,"warm" if hot else "cold",1)
		var l:=light(Vector3(0,2.92,0),WARM if hot else (Color('639cff') if theme==2 else (SAFE if deck==4 else COLD)),2.65 if hot else 1.65,5.1)
		if rng.randf()<.56 or c==Vector2i(6,8): flickers.append([l,l.light_energy,rng.randf()*120.])
	for i in rng.randi_range(1,5):
		box(Vector3(rng.randf_range(-1.78,1.78),.006,rng.randf_range(-1.7,1.7)),Vector3(rng.randf_range(.04,.21),.008,rng.randf_range(.04,.23)),"rubber" if i%2 else "cloth",Vector3(0,rng.randf()*PI,0))
	for dir in DIRS:
		var d:Vector2i=dir
		if not free_cell(c+d):
			root=Transform3D(Basis(Vector3.UP,yaw(d)),at(c))
			_wall(c,d)

func pipe_rot(pos:Vector3,length:float,angle:float):
	batch("t","rubber",pos,Vector3(.029,length,.029),Vector3(angle,0,0))

func _wall(c:Vector2i,d:Vector2i):
	box(Vector3(0,1.75,-2.14),Vector3(4,3.5,.28),"wall")
	for y in [.12,2.84]:
		box(Vector3(0,y,-1.947),Vector3(4,.14,.12),"steel")
	box(Vector3(-1.885,1.75,-1.92),Vector3(.21,3.5,.16),"wall")
	box(Vector3(-1.88,.41,-1.8),Vector3(.23,.72,.09),"stripe")
	for j in 4:
		box(Vector3(-1.88,.72+j*.62,-1.81),Vector3(.21,.045,.086),"steel")
	var station:=CELLS.find(c)
	if station!=-1 and d==DIRS[station]: return
	if c==Vector2i(6,9): return
	if c in TAPES[deck]: return
	var roll:=rng.randf()
	if c.x in [1,11,3,9] and c.y in [2,5,8,11] and roll>.66:
		_hang()
		return
	if deck==4 and roll<.57:
		_racks()
		return
	if deck==5 and roll<.63:
		_pipes()
		return
	if theme==1 and roll<.52:
		_furnace()
		return
	if theme==2 and roll<.61:
		_tank()
		return
	if theme==3 and roll<.48:
		_nest()
		return
	if roll < .35:
		for y in [.39,.73,.96]:
			var diam:=.31 if y < .4 else .16
			pipe(Vector3(0,y,-1.78),diam,4,"red" if y>.8 else "rust",1)
			for x in [-1.28,1.2]:
				pipe(Vector3(x,y,-1.78),diam+.074,.098,"steel",1)
		pipe(Vector3(.27,1.2,-1.86),.109,2.4,"steel")
		pipe(Vector3(.27,1.42,-1.71),.35,.13,"steel",2)
		pipe(Vector3(.27,1.42,-1.63),.28,.07,"dim",2)
		box(Vector3(.31,1.455,-1.586),Vector3(.014,.13,.01),"dark",Vector3(0,0,-.69))
	elif roll<.57:
		box(Vector3(0,1.8,-1.96),Vector3(2.42,2.76,.13),"steel")
		box(Vector3(0,1.8,-1.878),Vector3(2.18,2.49,.052),"dark")
		var rotor:=group(self,root*Vector3(0,1.8,-1.83),yaw(d))
		rotors.append(rotor)
		for j in 3:
			shape(rotor,"b","rust",Vector3.ZERO,Vector3(.27,2.,.042),Vector3(0,0,PI*j/3))
		pipe(Vector3(0,1.8,-1.78),.45,.09,"steel",2)
		for j in 17:
			box(Vector3(-1.04+j*.13,1.8,-1.715),Vector3(.023,2.46,.025),"steel")
		for j in 8:
			box(Vector3(0,.64+j*.33,-1.71),Vector3(2.18,.026,.03),"steel")
	elif roll<.78:
		for j in 4:
			var x:float=-1.24+j*.72
			box(Vector3(x,1.17,-1.87),Vector3(.69,2.32,.24),"steel")
			box(Vector3(x,1.18,-1.73),Vector3(.62,2.19,.062),"rust" if j==1 else "rubber")
			box(Vector3(x+.2,1.24,-1.68),Vector3(.036,.26,.055),"brass")
			for m in 5: box(Vector3(x,2.-m*.064,-1.69),Vector3(.42,.027,.02),"steel")
	else:
		label(Vector3(0,1.98,-1.99),"%02d" % (c.y*4+c.x),.69,Color("d6cfad"))
		label(Vector3(0,1.48,-1.989),PLACES[deck],.101,Color("eadbc4"),null,true)

func _panel(i:int):
	root=Transform3D(Basis(Vector3.UP,yaw(DIRS[i])),at(CELLS[i]))
	var panel:=group(self,root*Vector3(0,1.42,-1.7),yaw(DIRS[i]))
	targets.append(panel.position)
	if i==3:
		box(Vector3(0,1.45,-1.958),Vector3(3.55,2.9,.13),"steel")
		for x in [-.79,.79]:
			box(Vector3(x,1.42,-1.86),Vector3(1.55,2.78,.07),"rubber")
			for j in 9:
				box(Vector3(x-.72+j*.18,1.4,-1.798),Vector3(.034,2.7,.08),"steel")
			box(Vector3(x,1.35,-1.76),Vector3(1.54,.18,.11),"stripe")
		label(Vector3(0,2.56,-1.7),"AUFZUG   /   %02d"%(7+deck),.32,Color("d2d3b9"))
	else:
		label(Vector3(-1.13,1.88,-1.99),MARKS[i],1.22,Color("f8e4ba"))
		label(Vector3(0,2.61,-1.985),JOBS[deck]+"   /   0"+str(i+1),.29,Color("e9dbc9"))
		for j in 5:
			pipe(Vector3(-.26+.13*j,1.03,-1.85),.08,1.96,"rust")
		box(Vector3(1.1,1.68,-1.94),Vector3(.49,.74,.08),"stripe")
		box(Vector3(1.1,1.68,-1.89),Vector3(.45,.54,.04),"rubber")
		label(Vector3(1.1,1.69,-1.86),"400 V",.137,Color("fff1b4"))
	shape(panel,"b","steel",Vector3.ZERO,Vector3(1.05,1.39,.24))
	shape(panel,"b","rubber",Vector3(0,0,.135),Vector3(.93,1.26,.11))
	shape(panel,"b","stripe",Vector3(0,-.55,.193),Vector3(.91,.093,.017))
	var leds:=[]
	var arms:=[]
	for side in [-1,1]:
		var x:float=side*.22
		shape(panel,"b","steel",Vector3(x,-.108,.215),Vector3(.32,.68,.052))
		shape(panel,"b","dark",Vector3(x,-.1,.244),Vector3(.097,.53,.017))
		leds.append(shape(panel,"b","warm",Vector3(x,.3,.214),Vector3(.33,.041,.045)))
		var arm:=group(panel,Vector3(x,-.12,.24))
		shape(arm,"b","brass",Vector3(0,.088,.09),Vector3(.061,.21,.096),Vector3(.57,0,0))
		shape(arm,"t","red",Vector3(0,.17,.19),Vector3(.096,.242,.096),Vector3(0,0,PI/2))
		arms.append(arm)
	var tag:=label(Vector3(0,.467,.208),"L    R",.151,Color.WHITE,panel)
	tag.shaded=false
	var beacon:=shape(panel,"t","warm",Vector3(0,.81,.05),Vector3(.18,.22,.18))
	var bulb:=light(Vector3(0,.79,.38),WARM,2.45,3.8,panel)
	panels.append({"leds":leds,"arms":arms,"tag":tag,"beacon":beacon,"bulb":bulb,"value":-1})

func set_panel(i:int,need:int):
	var d:Dictionary=panels[i]
	if d.value==need: return
	d.value=need
	var tint:Color=SAFE if need==0 else WARM
	d.bulb.light_color=tint
	d.beacon.material_override=paint["safe" if need==0 else "warm"]
	d.tag.text=["AKTIV","LINKS","RECHTS","GESPERRT"][need]
	d.tag.modulate=tint
	for j in 2:
		d.leds[j].material_override=paint["safe" if need==0 else ("warm" if need==j+1 else "steel")]
		d.arms[j].rotation.x=1.48 if need==0 or need==j+1 else 0.

func _signs():
	if deck>=4:
		root=Transform3D.IDENTITY
		box(Vector3(0,2.77,-1.64),Vector3(3.12,.52,.081),"rubber")
		var title:=label(Vector3(0,2.76,-1.59),PLACES[deck],.288,SAFE)
		title.shaded=false
		return
	for entry in [[Vector2i(6,9),Vector2i.UP,"<   A       B  ^       C   >"],[Vector2i(6,9),Vector2i.DOWN,"AUFZUG"],[Vector2i(1,9),Vector2i.LEFT,"A    /    "+JOBS[deck]],[Vector2i(11,9),Vector2i.RIGHT,"C    /    "+JOBS[deck]],[Vector2i(6,5),Vector2i.DOWN,"AUFZUG"]]:
		root=Transform3D(Basis(Vector3.UP,yaw(entry[1])),at(entry[0]))
		box(Vector3(0,2.78,-1.57),Vector3(2.84,.51,.08),"steel")
		box(Vector3(0,2.78,-1.517),Vector3(2.76,.45,.03),"rubber")
		for x in [-1.12,1.12]: pipe(Vector3(x,3.2,-1.57),.028,.54,"steel")
		if not free_cell(entry[0]): continue
		var l:=label(Vector3(0,2.79,-1.49),entry[2],.239,Color("e8dcc5"))
		l.shaded=false
	root=Transform3D.IDENTITY

func animate(t:float,player:Vector3,threat:float):
	for pair in lights:
		pair[0].light_energy=pair[1]*(1.-blackout*.968)
	for i in hanging.size():
		hanging[i].rotation.z=.072*sin(t*1.7+float(i)*7.3)
	dust.position=player+Vector3.UP*1.6
	for f in flickers:
		var s:float=f[2]+t
		f[0].light_energy=f[1]*(1.-blackout*.968)*(.08 if sin(s*2.7)+cos(s*13.9)+cos(s*36.2)>2.18-threat*.53 else .97+.03*sin(s*45.))
	for r in rotors:
		r.rotation.z=t*.47

func _furnace():
	box(Vector3(0,1.51,-1.93),Vector3(3.4,3.02,.16),"rust")
	box(Vector3(0,1.43,-1.8),Vector3(2.84,1.47,.16),"rubber")
	box(Vector3(0,1.45,-1.71),Vector3(2.3,.82,.04),"warm")
	for j in 17:
		box(Vector3((j-8)*.14,1.45,-1.67),Vector3(.09,.92,.07),"steel")
	for j in 4:
		box(Vector3(0,1.05+j*.25,-1.638),Vector3(2.34,.091,.045),"rust")
	for s in [-1,1]: pipe(Vector3(1.63*s,1.62,-1.8),.28,3.24,"rust")
	flickers.append([light(Vector3(0,1.5,-1.36),Color("ff510d"),1.88,3.95),1.9,rng.randf()*120])

func _tank():
	for s in [-1,1]:
		var x:float=s*.9
		box(Vector3(x,1.57,-1.91),Vector3(1.54,2.87,.17),"steel")
		box(Vector3(x,1.54,-1.79),Vector3(1.17,2.29,.12),"dark")
		pipe(Vector3(x,2.57,-1.657),.057,.94,"cold",1)
		for y in [.49,2.74]:
			box(Vector3(x,y,-1.73),Vector3(1.3,.14,.26),"steel")
		if rng.randf()<.76:
			batch("s","cloth",Vector3(x,1.53,-1.62),Vector3(.55,1.71,.28))
			batch("s","skin",Vector3(x,2.32,-1.57),Vector3(.29,.32,.27),Vector3(.42,.28,.46))
			for j in 4:
				box(Vector3(x,.96+.3*j,-1.46),Vector3(.72,.067,.053),"rubber")
		for i in 2:
			pipe(Vector3(x-.53+i*1.06,1.57,-1.57),.048,2.37,"steel")
	light(Vector3(0,2.46,-1.26),Color("4386f5"),1.19,3.74)

func _nest():
	for i in 22:
		var x:=rng.randf_range(-1.85,1.85)
		var y:=rng.randf_range(.27,3.28)
		batch("s","red" if i%4==0 else "dark",Vector3(x,y,-1.84),Vector3(.2+rng.randf()*.42,1.41,.4),Vector3(.048,0,rng.randf_range(-.78,.78)))
		if i%6==0:
			batch("s","skin",Vector3(x,y,-1.63),Vector3(.235,.32,.19),Vector3(.1,0,x))
			for s in [-1,1]: batch("s","dark",Vector3(x+.049*s,y+.04,-1.54),Vector3(.05,.074,.035))

func _tape(i:int):
	var c:Vector2i=TAPES[deck][i]
	var d:=Vector2i.UP
	for v in DIRS:
		if not free_cell(c+v):
			d=v
			break
	root=Transform3D(Basis(Vector3.UP,yaw(d)),at(c))
	var holder:=group(self,root*Vector3(0,1.41,-1.38),yaw(d))
	targets.append(holder.position)
	shape(holder,"b","steel",Vector3.ZERO,Vector3(.83,.56,.23))
	shape(holder,"b","rubber",Vector3(0,0,.134),Vector3(.77,.49,.07))
	for s in [-1,1]:
		shape(holder,"t","cloth",Vector3(.178*s,.047,.18),Vector3(.264,.037,.264),Vector3(PI/2,0,0))
		shape(holder,"t","dark",Vector3(.178*s,.047,.204),Vector3(.078,.04,.078),Vector3(PI/2,0,0))
	shape(holder,"b","cold",Vector3(0,-.165,.189),Vector3(.38,.022,.037))
	var tag:=label(Vector3(0,.54,0),"BAND  /  %02d"%(deck*2+i+1),.18,COLD,holder)
	tag.shaded=false
	light(Vector3(0,.16,.41),COLD,1.21,2.64,holder)

func _hang():
	var hook:=group(self,root*Vector3(0,3.38,-1.61),root.basis.get_euler().y)
	hanging.append(hook)
	for j in 7:
		shape(hook,"t","rust",Vector3(0,-.071*j,0),Vector3(.034,.12,.034))
	shape(hook,"s","rubber",Vector3(0,-1.33,0),Vector3(.57,1.63,.37))
	shape(hook,"s","cloth",Vector3(0,-.69,0),Vector3(.29,.41,.26))
	shape(hook,"s","cloth",Vector3(.03,-1.98,.02),Vector3(.37,.99,.31))
	for j in 10:
		var y:float=-.89-j*.153
		shape(hook,"b","cloth" if j%4 else "red",Vector3(.01,y,.04),Vector3(.58-(j*.019),.132,.32),Vector3(.07,.08,sin(j*.7)*.23))
	for i in 2:
		shape(hook,"s","skin",Vector3(-.074+.15*i,-2.46,.104),Vector3(.106,.29,.187),Vector3(-.26,0,0))

# Growing tree maze with extra crossings. Odd cells always have a path to
# the central shaft. The outer wall is reserved for switches and recordings.
func _deep_layout():
	for i in size: PLAN.append("#".repeat(size))
	var path:=[CELLS[3]]
	PLAN[15][9]="."
	while not path.is_empty():
		var a:Vector2i=path.back()
		var options:=[]
		for d in DIRS:
			var b:Vector2i=a+d*2
			if b.x in range(1,16) and b.y in range(1,16) and PLAN[b.y][b.x]=="#": options.append(d)
		if options.is_empty():
			path.pop_back()
		else:
			var dir:Vector2i=options[rng.randi_range(0,options.size()-1)]
			for n in [1,2]:
				var c:Vector2i=a+dir*n
				PLAN[c.y][c.x]="."
			path.append(a+dir*2)
	for y in range(1,16):
		for x in range(1,16):
			if x%2!=y%2 and rng.randf()<.28: PLAN[y][x]="."
	for j in [3,9,13]:
		var start:=rng.randi_range(1,6)*2
		for z in 3:
			for x in 3:
				PLAN[j+z][start+x]="."
	for z in range(11,16): PLAN[z][9]="."

func _racks():
	for j in 4:
		var x:float=-1.24+j*.82
		box(Vector3(x,1.53,-1.86),Vector3(.79,2.92,.23),"rubber")
		for i in 12:
			var y:float=.36+i*.215
			box(Vector3(x,y,-1.71),Vector3(.72,.184,.11),"steel")
			box(Vector3(x-.09,y,-1.632),Vector3(.46,.13,.06),"dark")
			box(Vector3(x+.26,y,-1.647),Vector3(.059,.035,.021),"safe" if rng.randf()>.11 else "warm")
	light(Vector3(0,1.5,-1.22),SAFE,1.26,3.8)

func _pipes():
	for j in 6:
		var x:float=-1.52+j*.59
		pipe(Vector3(x,1.6,-1.78),.39,3.2,"rust" if j%2==0 else "steel")
		for y in [.21,1.25,2.94]:
			pipe(Vector3(x,y,-1.78),.49,.12,"brass")
	pipe(Vector3(0,2.61,-1.56),.083,3.21,"cold",1)
	light(Vector3(0,2.54,-1.22),Color("68c6fc"),1.71,4.2)

