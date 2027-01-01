extends Node3D
const Forged=preload("res://scripts/forged.gd")
const BOLD = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const MONO = preload("res://assets/fonts/IBMPlexMono-Medium.ttf")
const DECAY = preload("res://assets/decay.gdshader")
const FIELD = preload("res://assets/field.png")
var deck:=0
var theme:=0
const COLD = Color("a0e2e8")
const WARM = Color("ff6131")
const SAFE = Color("76ffd1")
var paint := {}
var batches := {}
var rng := RandomNumberGenerator.new()
var flickers := []
var targets := []
var env := Environment.new()
var blackout := 0.0
var hanging:=[]
var lights:=[]
var units := {}
var root := Transform3D.IDENTITY
var dust: GPUParticles3D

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
	env.fog_light_color = [Color("26465a"),Color("582a1d"),Color("1b385e"),Color("421819"),Color("164337"),Color("184158"),Color("51302a"),Color("3e1024")][deck%8]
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
	var fabric:=ShaderMaterial.new()
	fabric.shader=preload("res://assets/selvage.gdshader")
	fabric.set_shader_parameter("flecks",FIELD)
	paint["selvage"]=fabric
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

func animate(t:float,player:Vector3,threat:float):
	for pair in lights:
		pair[0].light_energy=pair[1]*(1.-blackout*.968)
	for i in hanging.size():
		hanging[i].rotation.z=.072*sin(t*1.7+float(i)*7.3)
	dust.position=player+Vector3.UP*1.6
	for f in flickers:
		var s:float=f[2]+t
		f[0].light_energy=f[1]*(1.-blackout*.968)*(.08 if sin(s*2.7)+cos(s*13.9)+cos(s*36.2)>2.18-threat*.53 else .97+.03*sin(s*45.))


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

func casting(key:String,material:String,pos:Vector3,size:=Vector3.ONE,rot:=Vector3.ZERO):
	if not units.has(key):units[key]=Forged.mesh(key)
	batch(key,material,pos,size,rot)

func sculpt(parent:Node3D,key:String,p:Vector3,material:="selvage",size:=Vector3.ONE,rot:=Vector3.ZERO)->MeshInstance3D:
	if not units.has(key):units[key]=Forged.mesh(key)
	var item:=shape(parent,key,material,p,size,rot)
	item.visibility_range_end=39.
	return item

func suspended(parent:Node3D,at:Vector3,length:=2.5,variant:=0,yaw:=0.)->Node3D:
	var pivot:=group(parent,at,yaw)
	var size:=minf(length/2.5,1.04)
	var drop:=length-2.15*size
	var links:=maxi(1,roundi(drop/.324))*6
	var link_length:=.054*links+.018
	sculpt(pivot,"chain"+str(links),Vector3.ZERO,"selvage",Vector3(1.,drop/link_length,1.))
	sculpt(pivot,"parcel"+str(posmod(variant,3)),Vector3.DOWN*drop,"selvage",Vector3.ONE*size)
	return pivot

func _hang():
	hanging.append(suspended(self,root*Vector3(0,3.38,-1.61),2.6,hanging.size(),root.basis.get_euler().y))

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
	for j in [1,4]:
		var p:=Vector3(-1.52+j*.59,1.64,-1.429)
		pipe(p,.168,.63,"brass",2)
		casting("wheel","selvage",p+Vector3.BACK*.326,Vector3.ONE*.58,Vector3(0,0,j*.9))
	pipe(Vector3(0,2.61,-1.56),.083,3.21,"cold",1)
	light(Vector3(0,2.54,-1.22),Color("68c6fc"),1.71,4.2)
