extends "res://scripts/station.gd"

const WOODLAND = preload("res://assets/woodland.gdshader")
const FOREST_END := 164.
var sliding:Node3D
var rain:GPUParticles3D
var siren:OmniLight3D
var moon:DirectionalLight3D
var wreck_glow:OmniLight3D
var watching:Node3D
var trees:=[]

func _ready():
	rng.seed=17714
	_environment()
	_materials()
	_outside()
	for data in [["trail","504c30",0],["pine","4b3929",1],["birch","b9b7a5",1],["rock","474a41",1],["foliage","354d31",2],["needle","19372e",2],["moss","748042",2],["brick","783c2b",3]]:
		var m:=ShaderMaterial.new()
		m.shader=WOODLAND
		m.set_shader_parameter("tint",Color(data[1]))
		m.set_shader_parameter("surface",data[2])
		m.set_shader_parameter("flecks",FIELD)
		paint[data[0]]=m
	_ground()
	_vegetation()
	_landmarks()
	_accident()
	_factory()
	preload("res://scripts/course.gd").obstacles(self,0)
	_flush()
	for node in get_children():
		if node is MultiMeshInstance3D: node.visibility_range_end=86.
	root=Transform3D.IDENTITY

func _outside():
	env.background_color=Color("426378")
	env.background_energy_multiplier=.59
	env.fog_light_color=Color("5c8192")
	env.fog_density=.024
	env.fog_light_energy=.41
	env.fog_sky_affect=.82
	env.volumetric_fog_length=65.
	env.volumetric_fog_density=.018
	env.volumetric_fog_albedo=Color("739aaa")
	env.ambient_light_color=Color("88b9d1")
	env.ambient_light_energy=.21
	env.tonemap_exposure=1.35
	moon=DirectionalLight3D.new()
	add_child(moon)
	moon.rotation_degrees=Vector3(-32,153,0)
	moon.light_color=Color("87c5e1")
	moon.light_energy=.78
	moon.shadow_enabled=true
	moon.directional_shadow_max_distance=39
	moon.light_volumetric_fog_energy=.61
	moon.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	rain=GPUParticles3D.new()
	add_child(rain)
	rain.amount=2100
	rain.lifetime=1.22
	rain.preprocess=1.22
	rain.visibility_aabb=AABB(Vector3(-16,-16,-16),Vector3(32,32,32))
	var pm:=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(10,1,10)
	pm.direction=Vector3(.095,-1,0)
	pm.spread=1.8
	pm.initial_velocity_min=10.
	pm.initial_velocity_max=14.
	pm.gravity=Vector3(1,-2,0)
	rain.process_material=pm
	var splash:=BoxMesh.new()
	splash.size=Vector3(.003,.128,.003)
	var rainmat:=StandardMaterial3D.new()
	rainmat.albedo_color=Color(.62,.81,.9,.21)
	rainmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	splash.material=rainmat
	rain.draw_pass_1=splash
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func road(d:float) -> float:
	return (-6.6*sin(d*.066)+2.17*sin(d*.138))*smoothstep(4.,28.,d)*(1.-smoothstep(109.,151.,d))

func height(d:float,offset:float) -> float:
	var slope:=smoothstep(1.7,11.,absf(offset))
	var hill:=.63*sin(d*.101)+.53*sin(d*.051)
	return (hill+slope*(1.9+.9*sin(d*.38+offset)+.5*sin(d*.77+offset*1.3)))*(1.-smoothstep(127.,151.,d))

func trail(d:float,offset:=0.) -> Vector3:
	return Vector3(road(d)+offset,height(d,offset),-d)

func _ground():
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W:=89
	for i in 417:
		var d:=i*.5-29.
		for j in W:
			var x:float=(j-44)*.5
			st.set_uv(Vector2(x,d))
			st.add_vertex(trail(d,x))
			if i>0 and j>0:
				var p:int=i*W+j
				for idx in [p-W-1,p-1,p,p-W-1,p,p-W]: st.add_index(idx)
	st.generate_normals()
	var terrain:=MeshInstance3D.new()
	terrain.mesh=st.commit()
	terrain.material_override=paint.trail
	add_child(terrain)

func _leaf(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:float):
	st.set_color(Color(col*.71,col*.7,col*.62,.0))
	st.add_vertex(a)
	st.add_vertex(b)
	st.set_color(Color(col,col*1.18,col,.92))
	st.add_vertex(c)

func _spray(grass:bool,fern:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if grass:
		for j in 35:
			var pivot:=Vector3(rng.randf_range(-.26,.26),-.04,rng.randf_range(-.26,.26))
			var v:=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
			_leaf(st,pivot,pivot+v*.046,pivot+v.cross(Vector3.UP)*rng.randf_range(.02,.23)+Vector3.UP*rng.randf_range(.18,.65),rng.randf_range(.55,1.3))
	else:
		var count:=12 if fern else 47
		for i in count:
			var u:=float(i)/count
			var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*2.39+rng.randf()*.3)
			var lateral:=axis.cross(Vector3.UP)
			var base:=Vector3.ZERO if fern else Vector3.UP*(3.+u*12.6)
			var span:float=rng.randf_range(.48,.98) if fern else (1.11-u)*rng.randf_range(1.65,3.54)
			var prev:=base
			for j in 12:
				var t:float=(j+1)/12.
				var h:float=(sin(t*2.1)*.52+.08*t) if fern else t*.31+sin(t*PI)*.16
				var next:=base+(axis*t+Vector3.UP*h)*span
				var w:float=(.03+.16*sin(t*PI)) if fern else (.13+.36*(1.-t))
				for side in [-1,1]:
					var tip:Vector3=next+(lateral*side*w+axis*.19-Vector3.UP*(.05 if fern else rng.randf_range(.08,.38)))*span
					_leaf(st,prev,next,tip,rng.randf_range(.54,1.25))
					if not fern:
						_leaf(st,prev,tip,next+Vector3.DOWN*span*.48,rng.randf_range(.58,1.06))
				prev=next
	st.generate_normals()
	return st.commit()

func limb(a:Vector3,b:Vector3,width:float,mat:String):
	var delta:=b-a
	batch("t",mat,(a+b)*.5,Vector3(width,delta.length()+.017,width),Basis(Quaternion(Vector3.UP,delta.normalized())).get_euler())

func _vegetation():
	units["tuft"]=_spray(true,false)
	units["fern"]=_spray(false,true)
	units["bough"]=_spray(false,false)
	var trunk:=CylinderMesh.new()
	trunk.top_radius=.042
	trunk.bottom_radius=.35
	trunk.radial_segments=9
	trunk.height=15.8
	units["fir"]=trunk
	for side in [-1,1]:
		for i in 445:
			var d:=rng.randf_range(-24,162)
			var border:float=3.12+smoothstep(130.,159.,d)*13.6
			var offset:float=side*(border+pow(rng.randf(),1.28)*20.)
			if d<5 and side<0 and absf(offset)<7: continue
			var p:=trail(d,offset)-Vector3.UP*.28
			var size_factor:=rng.randf_range(.57,1.52)
			var birch:=rng.randf()<.21
			var bark:="birch" if birch else "pine"
			var skew:=Vector3(rng.randf_range(-.07,.07),rng.randf()*TAU,rng.randf_range(-.095,.095))
			var up:=Basis.from_euler(skew)*Vector3.UP
			batch("fir",bark,p+up*7.9*size_factor,Vector3(1,1,1)*size_factor,skew)
			if not birch:
				batch("bough","needle",p,Vector3.ONE*size_factor,skew)
			if absf(offset)<10:
				trees.append(Vector3(p.x,-p.z,size_factor*.35))
				for k in 6:
					var v:=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
					var origin:=p+up*(2.2+k*.95)*size_factor
					var end:=origin+v*rng.randf_range(.75,2.4)+Vector3.UP*rng.randf_range(-.54,1.01)
					limb(origin,end,.085*size_factor,bark)
					limb(end,end+v*.53+Vector3.UP*rng.randf_range(.3,1.),.036,bark)
					limb(origin.lerp(end,.66),end+v.cross(Vector3.UP)*.63,.033,bark)
					if k<3:
						limb(p+up*.84,p+v*1.24,.23,bark)
		for j in 1580:
			var d:=rng.randf_range(-13,160)
			var off:float=side*(rng.randf_range(1.22,7.8)+smoothstep(139,160,d)*2.1)
			var s:=rng.randf_range(.48,1.4)
			var p:=trail(d,off)
			var rot:=Vector3(0,rng.randf()*TAU,0)
			if j%11==0:
				batch("s","rock",p,Vector3(1.37,.96,1.11)*s*.71,rot)
			elif j%4==0:
				batch("fern","foliage",p,Vector3.ONE*s,rot)
			else:
				batch("tuft","moss",p,Vector3.ONE*s,rot)
	for j in 1162:
		var p:=trail(rng.randf_range(-12.,161.),rng.randf_range(-1.64,1.64))
		batch("s","rock",p,Vector3(.14,.047,.09)*rng.randf_range(.24,1.47))


func _landmarks():
	# Abandoned patient transport, open rear and a failing warning lamp.
	root=Transform3D(Basis.from_euler(Vector3(-.072,-.53,.125)),trail(4.,-3.68))
	box(Vector3(0,.64,0),Vector3(2.39,.38,5.23),"steel")
	box(Vector3(0,1.08,-1.98),Vector3(2.3,.99,1.58),"wall")
	box(Vector3(0,1.87,-1.56),Vector3(2.21,.82,.22),"rubber",Vector3(-.17,0,0))
	box(Vector3(0,2.52,.38),Vector3(2.36,.19,4.52),"wall")
	for s in [-1,1]:
		var x:float=s*1.1
		box(Vector3(x,1.55,.39),Vector3(.158,1.9,4.3),"wall")
		box(Vector3(x*1.08,1.64,.42),Vector3(.055,.18,4.17),"red")
		box(Vector3(x,1.64,2.61),Vector3(.17,.18,.05),"warm")
		for z in [-1.57,1.61]:
			pipe(Vector3(x,.48,z),.89,.32,"rubber",1)
			pipe(Vector3(x*1.15,.48,z),.5,.07,"steel",1)
	box(Vector3(-.63,1.59,2.58),Vector3(1.09,1.69,.13),"steel")
	box(Vector3(-.63,1.87,2.66),Vector3(.73,.58,.04),"dark")
	box(Vector3(.29,1.01,1.53),Vector3(.68,.27,2.99),"cloth")
	box(Vector3(.31,1.14,2.2),Vector3(.67,.087,.19),"rubber")
	box(Vector3(0,2.67,.04),Vector3(1.88,.18,.36),"warm")
	siren=light(Vector3(.72,2.95,.36),Color("ff341b"),8.,8.)
	light(Vector3(.46,2.03,2.55),WARM,2.15,5.)
	for i in 10:
		var d:=13.+i*15.3
		var side:=1 if i%2 else -1
		root=Transform3D(Basis.IDENTITY,trail(d,side*2.7))
		var tall:float=4.8+rng.randf()
		pipe(Vector3(0,tall*.5,0),.19,tall,"rust")
		for k in 3:
			pipe(Vector3(0,.81+k*.24,0),.202,.11,"dim")
		limb(Vector3(0,tall-.7,0),Vector3(-side*1.09,tall-.46,0),.085,"steel")
		box(Vector3(-side*1.17,tall-.5,0),Vector3(.58,.14,.4),"rubber")
		box(Vector3(-side*1.17,tall-.59,0),Vector3(.46,.057,.32),"dim")
		if i not in [1,4,7]:
			var l:=light(Vector3(-side*1.17,tall-.81,0),Color("ffb069"),4.6,7.6)
			l.light_volumetric_fog_energy=2.3
			if i in [3,5]: flickers.append([l,4.6,float(i)])
		if i in [0,3,7,9]:
			box(Vector3(0,1.87,.15),Vector3(1.65,.71,.12),"steel")
			box(Vector3(0,1.87,.23),Vector3(1.59,.65,.063),"rubber")
			label(Vector3(0,1.91,.27),"WERK   07",.241,Color("e7debd"))
			label(Vector3(0,1.68,.27),str(roundi(FOREST_END-d))+" M",.121,Color("e7debd"),null,true)
		if i in [2,6]:
			for s in [-1,1]:
				for j in 14:
					root=Transform3D(Basis.IDENTITY,trail(d+j*.87,s*2.12))
					box(Vector3(0,.47,0),Vector3(.13,1.03,.12),"rust")
					for y in [.47,.94]:
						limb(Vector3(0,y,0),trail(d+(j+1)*.87,s*2.12)-root.origin+Vector3.UP*y,.082,"steel")
	root=Transform3D.IDENTITY

func _accident():
	root=Transform3D(Basis.from_euler(Vector3(-.072,-.53,.125)),trail(4.,-3.68))
	for side in [-1,1]:
		for z in [-.94,.18,1.33]:
			box(Vector3(1.20*side,2.073,z),Vector3(.04,.57,.99),"steel")
			box(Vector3(1.223*side,2.073,z),Vector3(.026,.475,.91),"dark")
			for k in 5:pipe(Vector3(1.25*side,2.07,z+.17*(k-2)),.022,.5,"steel")
		pipe(Vector3(1.23*side,1.,.04),.054,4.52,"brass",2)
		for y in [1.32,1.89]:
			box(Vector3(1.235*side,y,-.436),Vector3(.063,.067,.25),"steel")
	for n in 5:
		box(Vector3(1.255,1.5,.75+n*.085),Vector3(.028,.72,.027),"rust",Vector3(.57+randf_range(-.1,.1),0,0))
	root=Transform3D(Basis(Vector3.UP,PI/2-.53),root*Vector3(1.24,1.299,-.21))
	label(Vector3(0,0,.043),"WERK 07   /   TRANSPORT 02",.158,Color("282724"))
	wreck_glow=light(Vector3(0,.92,.59),Color("ff3b16"),3.,5.)
	wreck_glow.light_volumetric_fog_energy=2.2
	root=Transform3D(Basis.from_euler(Vector3(.08,-.32,-.05)),trail(5.43,1.41))
	box(Vector3(0,.17,0),Vector3(.62,.31,.48),"red")
	box(Vector3(0,.33,0),Vector3(.64,.056,.5),"cloth")
	for dim in [Vector3(.29,.076,.02),Vector3(.083,.24,.02)]:box(Vector3(0,.18,.25),dim,"wall")
	for x in [-.21,.21]:box(Vector3(x,.26,.25),Vector3(.063,.11,.04),"brass")
	for j in 17:
		var p:=trail(rng.randf_range(3.,11.),rng.randf_range(.27,1.77))
		root=Transform3D(Basis.from_euler(Vector3(.05,rng.randf_range(0.,6.),0)),p)
		if j%3==0:
			box(Vector3(0,.027,0),Vector3(.222,.008,.288),"cloth")
			for i in 6:box(Vector3(.01,.033,.025*i-.09),Vector3(.14,.004,.006),"dark")
		else:
			pipe(Vector3(0,.042,0),.057,.18,"wall",1)
			pipe(Vector3(.093,.042,0),.065,.047,"red",1)
	for index in 27:
		var d:=6.6+index*.47
		root=Transform3D(Basis(Vector3.UP,sin(d*.52)*.64),trail(d,.71*sin(.46*d)+.13*(-1 if index%2 else 1)))
		batch("s","dark",Vector3(0,.011,0),Vector3(.19,.035,.43))
		for toe in 3:batch("s","rust",Vector3(-.078+toe*.078,.02,-.247),Vector3(.049,.03,.109))
	root=Transform3D(Basis.IDENTITY,trail(10.3,1.62))
	pipe(Vector3(0,.125,0),.064,.44,"red",1)
	pipe(Vector3(.23,.125,0),.071,.18,"warm",1)
	var flare_light:=light(Vector3(.25,.32,0),Color("ff3510"),3.65,5.25)
	flare_light.light_volumetric_fog_energy=4.2
	flickers.append([flare_light,3.8,1.8])
	watching=group(self,trail(15.,-.9)+Vector3.UP*2.35)
	for side in [-1,1]:
		shape(watching,"s","eye",Vector3(.065*side,0,0),Vector3(.042,.024,.036))
	shape(watching,"s","dark",Vector3(0,-.02,-.16),Vector3(.36,.44,.28))
	shape(watching,"s","dark",Vector3(0,-.69,-.21),Vector3(.66,1.17,.43))
	for side in [-1,1]:
		shape(watching,"t","dark",Vector3(.4*side,-.96,-.3),Vector3(.109,1.44,.109),Vector3(0,0,side*.13))

func _factory():
	root=Transform3D(Basis.IDENTITY,Vector3(0,0,-FOREST_END))
	box(Vector3(0,7,-8),Vector3(34,14,16),"brick")
	box(Vector3(0,15.2,-4),Vector3(12,2.45,8),"brick")
	for x in [-12,9]:
		pipe(Vector3(x,14,-8),2.6,28,"brick")
		for y in [17.2,21.6,25.8,27.7]:
			pipe(Vector3(x,y,-8),2.74,.39,"steel")
		pipe(Vector3(x,28.28,-8),.7,.58,"warm")
		var l:=light(Vector3(x,28.46,-7.),WARM,4.,5.)
		l.distance_fade_enabled=false
	for j in 9:
		var x:float=(j-4)*3.72
		box(Vector3(x-1.81,6.99,.18),Vector3(.39,14.1,.5),"steel")
		for k in 3:
			if j==4: continue
			var y:float=2.94+4.12*k
			box(Vector3(x,y,.045),Vector3(3.21,3.55,.15),"steel")
			box(Vector3(x,y,.145),Vector3(2.98,3.3,.1),"dark")
			for a in 4:
				for b in 4:
					if rng.randf()<.23:continue
					var lit:bool=(j%3==0 and k==1) or (j==5 and k==2)
					box(Vector3(x+(a-1.5)*.732,y+(b-1.5)*.806,.211),Vector3(.681,.756,.034),"dim" if lit else "rubber")
	for y in [6.8,13.83]:
		box(Vector3(0,y,.42),Vector3(34.85,.29,.82),"steel")
	for s in [-1,1]:
		for j in 2:
			pipe(Vector3(s*(6.26+j*.67),5.24,.63),.45,10.48,"rust")
			for k in 6: pipe(Vector3(s*(6.26+j*.67),1.+k*1.74,.63),.56,.18,"steel")
		for j in 13:
			var x:float=s*(3.92+j*1.96)
			box(Vector3(x,1.42,10.),Vector3(.103,2.95,.13),"rust")
			for k in 9:
				box(Vector3(x+s*k*.214,1.23,10.),Vector3(.047,2.51,.045),"steel")
			for y in [.23,2.34,2.93]:
				box(Vector3(x+s*.98,y,10.),Vector3(2.,.042,.075),"steel")
		box(Vector3(s*2.2,2.42,.51),Vector3(.38,4.9,.97),"stripe")
		pipe(Vector3(s*2.2,3.11,1.11),.33,.84,"warm")
		light(Vector3(s*2.2,3.33,1.49),WARM,4.4,6.3)
	box(Vector3(0,7.99,.5),Vector3(11.93,2.14,.3),"rubber")
	var signboard:=label(Vector3(0,8.05,.68),"W E R K   0 7",1.33,Color("f7c596"))
	signboard.visibility_range_end=82
	signboard.shaded=false
	box(Vector3(0,4.88,1.33),Vector3(6.7,.29,3.34),"steel")
	box(Vector3(0,4.69,2.61),Vector3(2.31,.1,.15),"cold")
	light(Vector3(0,4.31,2.9),COLD,4.9,8.2)
	box(Vector3(0,2.32,.19),Vector3(4.14,4.64,.29),"dark")
	sliding=group(self,root*Vector3(0,0,.4))
	shape(sliding,"b","steel",Vector3(0,2.34,0),Vector3(4.05,4.66,.26))
	for j in 18:
		shape(sliding,"b","rust",Vector3(0,.18+j*.25,.18),Vector3(4.08,.067,.092))
	shape(sliding,"b","stripe",Vector3(0,.19,.25),Vector3(4.12,.34,.12))
	shape(sliding,"b","rubber",Vector3(0,1.35,.24),Vector3(1.09,.49,.18))
	shape(sliding,"b","brass",Vector3(0,1.34,.42),Vector3(.83,.095,.154))
	label(Vector3(0,2.8,.26),"EINFAHRT",.52,Color("f2e3bf"),sliding)
	targets.append(root*Vector3(0,1.37,.8))

func slide(p:Vector3,delta:Vector3,radius:=.44)->Vector3:
	var d:=clampf(-p.z-delta.z,-6.,FOREST_END-1.78)
	var width:=2.71+smoothstep(134.,152.,d)*4.
	if absf(d-154.)<.74: width=3.47
	var off:=clampf(p.x+delta.x-road(d),-width,width)
	var x:=off+road(d)
	for tree in trees:
		if absf(tree.y-d)>1.1: continue
		var diff:=Vector2(x-tree.x,d-tree.y)
		if diff.length()<tree.z+radius:
			var move:Vector2=diff.normalized()*(tree.z+radius)
			x=tree.x+move.x
			d=tree.y+move.y
	if d<7.34 and d>1.2: x=maxf(x,-1.86)
	return trail(d,x-road(d))

func clear_line(a:Vector3,b:Vector3)->bool:
	return absf(a.z-b.z)<29

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	siren.light_energy=8. if sin(t*6.9)>.36 else .34
	wreck_glow.light_energy=3.1 if sin(t*6.9)>.43 else .27
	watching.visible=player.z> -6.8 and not (sin(t*3.)>.993)
	watching.rotation.z=.085*sin(t*1.6)
	rain.position=player+Vector3.UP*5.2
	rain.visible=env.volumetric_fog_enabled
