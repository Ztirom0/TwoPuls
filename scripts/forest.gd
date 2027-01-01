extends "res://scripts/station.gd"

const WOODLAND = preload("res://assets/woodland.gdshader")
const FOREST_END := 268.
const Pursuit=preload("res://scripts/pursuit.gd")
var hunt:=Pursuit.new()
const START := -90.
var booth_light:OmniLight3D
var window_shape:Node3D
var window_neck:Node3D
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
	var needles:=ShaderMaterial.new()
	needles.shader=preload("res://assets/spruce.gdshader")
	needles.set_shader_parameter("flecks",FIELD)
	paint["needle"]=needles
	_ground()
	_vegetation()
	_landmarks()
	_accident()
	_approach()
	_factory()
	hunt.build(self)
	_windthrow()
	_flush()
	for node in get_children():
		if node is MultiMeshInstance3D: node.visibility_range_end=62. if node.multimesh.mesh==units.bough else 79.
	root=Transform3D.IDENTITY

func _outside():
	env.background_color=Color("527891")
	env.background_energy_multiplier=.59
	env.fog_light_color=Color("577b8c")
	env.fog_density=.024
	env.fog_light_energy=.41
	env.fog_sky_affect=.82
	env.volumetric_fog_length=65.
	env.volumetric_fog_density=.022
	env.volumetric_fog_albedo=Color("739aaa")
	env.ambient_light_color=Color("88b9d1")
	env.ambient_light_energy=.152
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
	if d<0.:
		var bend:=smoothstep(8.,25.,d-START)*(1.-smoothstep(-22.,0.,d))
		return (4.8*sin(d*.096)+1.4*cos(d*.159))*bend
	var curve:=(-6.6*sin(d*.066)+2.17*sin(d*.138))*smoothstep(4.,28.,d)
	# Straight sight lines through the islands, winding roads in between.
	for start in Pursuit.FORKS:
		var flatten:=smoothstep(start-10.,start+2.,d)*(1.-smoothstep(start+42.,start+56.,d))
		curve=lerpf(curve,1.04*sin(d*.083),flatten)
	return curve*(1.-smoothstep(226.,255.,d))

func height(d:float,offset:float) -> float:
	var slope:=smoothstep(1.7,11.,absf(offset)-Pursuit.split(d))
	if d<0.:
		var shoulder:=1.52*slope*(1.15+.49*sin(d*.34+offset))
		var bank:=smoothstep(-64.,-57.,d)*(1.-smoothstep(-45.,-39.,d))
		return shoulder+.64*sin(d*.088)*(1.-smoothstep(-21.,0.,d))*smoothstep(-83.,-64.,d)-bank*smoothstep(1.69,3.8,absf(offset))*4.3
	var hill:=.63*sin(d*.101)+.53*sin(d*.051)
	return (hill+slope*(1.9+.9*sin(d*.38+offset)+.5*sin(d*.77+offset*1.3)))*(1.-smoothstep(231.,255.,d))

func trail(d:float,offset:=0.) -> Vector3:
	return Vector3(road(d)+offset,height(d,offset),-d)

func _ground():
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W:=89
	for i in 815:
		var d:=i*.5-123.
		for j in W:
			var x:float=(j-44)*.5
			var fork:=Pursuit.split(d)
			var rut:=x-signf(x)*fork if not is_zero_approx(x) else fork
			st.set_uv(Vector2(absf(rut),d))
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
	batch("sprig" if width<.25 and mat in ["bark","core","pine","birch"] else "t",mat,(a+b)*.5,Vector3(width,delta.length()+.017,width),Basis(Quaternion(Vector3.UP,delta.normalized())).get_euler())

func _spruce()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 69:
		var t:=float(i)/69.
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*2.39+rng.randf_range(-.42,.42))
		var across:=dir.cross(Vector3.UP)
		var base:=Vector3.UP*(2.45+t*13.47)
		var reach:float=(1.09-t)*rng.randf_range(1.56,3.31)
		var shade:=rng.randf_range(.52,1.14)
		var drop:=rng.randf_range(.05,.46)
		# Two sloping fans share a curved spine. The outer twigs hang low
		# and twist further down as the bough gathers water.
		for side in [-1,1]:
			for j in 3:
				for z in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
					var u:float=(float(j)+z.x)/3.
					var pos:Vector3=base+dir*reach*u+Vector3.UP*(u*.135-drop*sin(PI*u))*reach
					var w:float=(.042+.181*sin(u*PI))*reach
					pos+=across*side*z.y*w
					pos.y-=z.y*w*(.55+drop+.27*sin(i*3.+4.*u+side))
					st.set_color(Color(shade,shade,shade))
					st.set_uv(Vector2(u,.5+.5*z.y*side))
					st.add_vertex(pos)
	st.generate_normals()
	return st.commit()

func _vegetation():
	units["tuft"]=_spray(true,false)
	units["fern"]=_spray(false,true)
	units["bough"]=_spruce()
	for key in ["bole","slate","bark","sprig","track","tyre","cushion"]:
		units[key]=Forged.mesh(key)
	units["fir"]=units["bole"]
	var shale:=ShaderMaterial.new()
	shale.shader=preload("res://assets/faultstone.gdshader")
	shale.set_shader_parameter("flecks",FIELD)
	paint["rock"]=shale
	for side in [-1,1]:
		for i in 947:
			var d:=rng.randf_range(-117,266)
			var border:float=3.12+Pursuit.split(d)+smoothstep(234.,263.,d)*13.6
			var offset:float=side*(border+pow(rng.randf(),1.28)*20.)
			if d<START+8. and side<0 and absf(offset)<7:continue
			if d>-35 and d< -21 and side>0 and offset<10:continue
			if d>-58 and d< -43 and absf(offset)<8:continue
			var p:=trail(d,offset)-Vector3.UP*.28
			var size_factor:=rng.randf_range(.57,1.52)
			var birch:=rng.randf()<.21
			var bark:="birch" if birch else "pine"
			var skew:=Vector3(rng.randf_range(-.07,.07),rng.randf()*TAU,rng.randf_range(-.095,.095))
			var up:=Basis.from_euler(skew)*Vector3.UP
			batch("bole",bark,p+up*7.9*size_factor,Vector3(1,1,1)*size_factor,skew)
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
		for j in 3410:
			var d:=rng.randf_range(-110,264)
			var off:float=side*(Pursuit.split(d)+rng.randf_range(1.22,7.8)+smoothstep(243,264,d)*2.1)
			if d>-58. and d< -44.:continue
			var s:=rng.randf_range(.48,1.4)
			var p:=trail(d,off)
			var rot:=Vector3(0,rng.randf()*TAU,0)
			if j%11==0:
				# Keep the inside shoulder clear of knee-high decorative rocks.
				var depth:=smoothstep(2.84,3.8,absf(off)-Pursuit.split(d))
				batch("slate","rock",p,Vector3(1.37,lerpf(.18,.96,depth),1.11)*s*.71,rot)
			elif j%4==0:
				batch("fern","foliage",p,Vector3.ONE*s,rot)
			else:
				batch("tuft","moss",p,Vector3.ONE*s,rot)
	for j in 2500:
		var d:=rng.randf_range(-103.,265.)
		var p:=trail(d,rng.randf_range(-1.64,1.64)+Pursuit.split(d)*(1. if j%2 else -1.))
		batch("slate","rock",p,Vector3(.14,.047,.09)*rng.randf_range(.24,1.47))


func _landmarks():
	# Abandoned patient transport, open rear and a failing warning lamp.
	root=Transform3D(Basis.from_euler(Vector3(-.072,-.53,.125)),trail(START+4.,-3.68)-Vector3.UP*.235)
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
			batch("tyre","rubber",Vector3(x,.48,z),Vector3.ONE,Vector3(0,0,PI/2))
			pipe(Vector3(x*1.169,.48,z),.374,.086,"dark",1)
			pipe(Vector3(x*1.183,.48,z),.214,.099,"steel",1)
			for i in 7:
				var a:=i*TAU/7.
				pipe(Vector3(x*1.222,.48+.139*sin(a),z+.139*cos(a)),.044,.049,"brass",1)
			pipe(Vector3(x*1.15,.48,z),.5,.07,"steel",1)
	box(Vector3(-.63,1.59,2.58),Vector3(1.09,1.69,.13),"steel")
	box(Vector3(-.63,1.87,2.66),Vector3(.73,.58,.04),"dark")
	batch("cushion","cloth",Vector3(.29,1.01,1.53),Vector3(.68,.27,2.99))
	batch("cushion","cloth",Vector3(.29,1.207,1.119),Vector3(.616,.231,.541))
	for y in [1.01,1.44]:pipe(Vector3(.69,y,1.529),.041,2.16,"steel",2)
	for j in 6:pipe(Vector3(.69,1.246,.51+j*.411),.034,.49,"steel")
	for i in 4:
		pipe(Vector3(.99,1.26,.04+i*.33),.299,.92,"red")
		pipe(Vector3(.99,1.741,.04+i*.33),.155,.109,"steel")
	for z in [.21,1.19,2.28]:
		box(Vector3(0,2.39,z),Vector3(2.24,.088,.129),"steel")
	pipe(Vector3(0,2.29,1.317),.069,1.41,"dim",2)
	box(Vector3(.31,1.14,2.2),Vector3(.67,.087,.19),"rubber")
	box(Vector3(0,2.67,.04),Vector3(1.88,.18,.36),"warm")
	siren=light(Vector3(.72,2.95,.36),Color("ff341b"),8.,8.)
	light(Vector3(.46,2.03,2.55),WARM,2.15,5.)
	for i in 12:
		var d:float=[13.,32.,48.,66.,73.,126.,145.,162.,216.,234.,248.,258.][i]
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
		if i in [2,9]:
			for s in [-1,1]:
				for j in 14:
					root=Transform3D(Basis.IDENTITY,trail(d+j*.87,s*2.12))
					box(Vector3(0,.47,0),Vector3(.13,1.03,.12),"rust")
					for y in [.47,.94]:
						var end:Vector3=trail(d+(j+1)*.87,s*2.12)-root.origin+Vector3.UP*y
						if i==9 and s==-1 and j==11:
							# The timbers have broken through the yard railing.
							end=Vector3(-.14,y*.69,-.21)
						limb(Vector3(0,y,0),end,.082,"steel")
	root=Transform3D.IDENTITY

func _accident():
	root=Transform3D(Basis.from_euler(Vector3(-.072,-.53,.125)),trail(START+4.,-3.68)-Vector3.UP*.235)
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
	root=Transform3D(Basis.from_euler(Vector3(.08,-.32,-.05)),trail(START+5.43,1.41))
	batch("cushion","red",Vector3(0,.17,0),Vector3(.63,.39,.49))
	for s in [-1,1]:
		pipe(Vector3(.114*s,.369,0),.026,.093,"steel")
		box(Vector3(.21*s,.31,.0),Vector3(.057,.099,.508),"rust")
	pipe(Vector3(0,.415,0),.039,.247,"rubber",1)
	box(Vector3(0,.33,0),Vector3(.64,.056,.5),"cloth")
	for dim in [Vector3(.29,.076,.02),Vector3(.083,.24,.02)]:box(Vector3(0,.18,.25),dim,"wall")
	for x in [-.21,.21]:box(Vector3(x,.26,.25),Vector3(.063,.11,.04),"brass")
	for j in 17:
		var p:=trail(START+rng.randf_range(3.,11.),rng.randf_range(.27,1.77))
		root=Transform3D(Basis.from_euler(Vector3(.05,rng.randf_range(0.,6.),0)),p)
		if j%3==0:
			box(Vector3(0,.027,0),Vector3(.222,.008,.288),"cloth")
			for i in 6:box(Vector3(.01,.033,.025*i-.09),Vector3(.14,.004,.006),"dark")
		else:
			pipe(Vector3(0,.042,0),.057,.18,"wall",1)
			pipe(Vector3(.093,.042,0),.065,.047,"red",1)
	for index in 27:
		var d:=START+6.6+index*.47
		root=Transform3D(Basis(Vector3.UP,sin(d*.52)*.64),trail(d,.71*sin(.46*d)+.13*(-1 if index%2 else 1)))
		batch("track","dark",Vector3(0,.011,0),Vector3.ONE)
	root=Transform3D(Basis.IDENTITY,trail(START+10.3,1.62))
	pipe(Vector3(0,.125,0),.064,.44,"red",1)
	pipe(Vector3(.23,.125,0),.071,.18,"warm",1)
	var flare_light:=light(Vector3(.25,.32,0),Color("ff3510"),3.65,5.25)
	flare_light.light_volumetric_fog_energy=4.2
	flickers.append([flare_light,3.8,1.8])
	watching=group(self,trail(START+15.,-.9)+Vector3.UP*2.35)
	var watcher_mat:=StandardMaterial3D.new()
	watcher_mat.albedo_color=Color("090a0d")
	watcher_mat.metallic_specular=.04
	watcher_mat.roughness=.92
	paint["watcher"]=watcher_mat
	var figure:=group(watching,Vector3(0,-2.35,-.167))
	figure.scale=Vector3.ONE*1.286
	sculpt(figure,"figure0",Vector3.ZERO,"watcher")
	var cowl:=group(figure,Vector3(.005,1.56,0))
	cowl.rotation=Vector3(.14,-.095,-.21)
	sculpt(cowl,"cowl",Vector3.ZERO,"watcher")
	for side in [-1,1]:
		shape(cowl,"b","eye",Vector3(.047*side,.235,.188),Vector3(.023,.011,.009),Vector3(0,.27*side,-.11*side))

func _approach():
	# Layers of low mist, old power lines and trail markers leading to the creek.
	var fog:=ShaderMaterial.new()
	fog.shader=preload("res://assets/vapour.gdshader")
	fog.set_shader_parameter("flecks",FIELD)
	fog.set_shader_parameter("density",.27)
	var billow:=QuadMesh.new()
	billow.size=Vector2(18.,2.55)
	for i in 63:
		var distance:=START+float(i)*5.5+rng.randf_range(-1.,1.)
		var m:=MeshInstance3D.new()
		m.mesh=billow
		m.material_override=fog
		m.position=trail(distance,rng.randf_range(-3.,3.))+Vector3.UP*rng.randf_range(.27,.96)
		m.rotation.y=rng.randf_range(-.93,.93)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end=55.
		add_child(m)
	root=Transform3D.IDENTITY
	for i in 6:
		var d:float=-85.+i*17.
		var a:=trail(d,-3.35)
		var b:=trail(d+17.,-3.35)
		pipe(a+Vector3.UP*3.58,.22,7.23,"pine")
		box(a+Vector3.UP*6.86,Vector3(2.4,.15,.16),"pine")
		for side in [-1,1]:
			var p:Vector3=a+Vector3.UP*7.09+Vector3.RIGHT*(.91*side)
			pipe(p,.13,.36,"steel")
			for j in 8:
				var u:=float(j+1)*.125
				var q:Vector3=a.lerp(b,u)+Vector3.UP*(7.09-sin(PI*u)*1.03)+Vector3.RIGHT*(.91*side)
				limb(p,q,.028,"rubber")
				p=q
		box(a+Vector3.UP*1.35,Vector3(.34,.14,.31),"dim")
	# The road narrows to a plank bridge above a cold channel.
	var water:=ShaderMaterial.new()
	water.shader=preload("res://assets/current.gdshader")
	water.set_shader_parameter("field_tex",FIELD)
	paint["creek"]=water
	root=Transform3D(Basis.IDENTITY,trail(-51.))
	box(Vector3(0,-1.34,0),Vector3(29.,.13,11.3),"creek")
	for i in 40:
		var d:float=-58.+float(i)*.35
		var p:=trail(d)
		var q:=trail(d+.35)
		root=Transform3D(Basis.IDENTITY,(p+q)*.5)
		box(Vector3(0,.004,0),Vector3(3.96,.14,.329),"pine",Vector3(.044*sin(i*.78),0,0))
		for s in [-1,1]:
			if i%4==0:
				pipe(Vector3(1.81*s,-.68,0),.145,3.83,"pine")
				box(Vector3(1.81*s,1.12,0),Vector3(.16,.075,.16),"dim")
			for y in [.38,.96]:
				limb(p-root.origin+Vector3(1.81*s,y,0),q-root.origin+Vector3(1.81*s,y,0),.072,"rust")
		if i in [3,36]:light(Vector3(1.51,1.36,0),Color("7bc8d4"),1.17,4.6)
	# A brief silhouette is visible inside a lit guard booth on the bend.
	root=Transform3D(Basis(Vector3.UP,-.83),trail(-28.,5.28))
	box(Vector3(0,.61,0),Vector3(4.,1.4,3.3),"rust")
	box(Vector3(0,2.1,-1.57),Vector3(4.,2.,.18),"pine")
	for s in [-1,1]:
		box(Vector3(s*1.91,2.18,0),Vector3(.18,1.96,3.3),"steel")
		for x in [.65,1.89]:
			box(Vector3(s*x,2.09,1.53),Vector3(.091,1.89,.1),"steel")
	for j in 9:box(Vector3(0,.07+.139*j,1.65),Vector3(3.89,.034,.075),"pine")
	box(Vector3(0,3.14,0),Vector3(4.7,.3,4.),"steel",Vector3(-.059,0,0))
	label(Vector3(0,.93,1.7),"PFÖRTNER",.26,Color("d4c5a1"))
	box(Vector3(0,2.89,-1.17),Vector3(1.21,.08,.19),"warm")
	booth_light=light(Vector3(0,2.48,-.87),Color("ff863c"),2.7,4.65)
	var shadow:=StandardMaterial3D.new()
	shadow.albedo_color=Color("050507")
	shadow.roughness=1.
	shadow.metallic_specular=0.
	paint["silhouette"]=shadow
	window_shape=group(self,root*Vector3(.03,1.48,.96),-.83)
	window_neck=group(window_shape,Vector3(.04,.47,.02))
	sculpt(window_neck,"cowl",Vector3(0,0,.044),"silhouette")
	sculpt(window_shape,"figure1",Vector3(0,-1.074,0),"silhouette")
	root=Transform3D.IDENTITY
	for i in 8:
		var d:=float(i)*10.4-81.
		var s:float=1. if i%2 else -1.
		root=Transform3D(Basis.IDENTITY,trail(d,s*2.39))
		if d< -58. or d> -44.:
			pipe(Vector3(0,.58,0),.091,1.24,"pine")
			box(Vector3(0,1.06,0),Vector3(.17,.18,.13),"rust")
			box(Vector3(0,1.06,.08),Vector3(.115,.114,.05),"dim")
			if i in [1,5,7]:light(Vector3(0,1.07,.26),Color("ffd593"),1.71,4.)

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

# Collision in game.gd is measured from the road at the hazard, rather
# than from the bend at the player's feet. Include the .44 m body radius
# in the clearances. The figures below describe the visible solids only.
const CUT_EDGE:=.35
const TRUNK_RADIUS:=.30

func _windthrow():
	for stain in [["bark","503424"],["pale","988a72"],["core","c99b65"]]:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://assets/windthrow.gdshader")
		mat.set_shader_parameter("tint",Color(stain[1]))
		mat.set_shader_parameter("grain",FIELD)
		paint[stain[0]]=mat
	# Keep the existing animated trunks, including their timing, but
	# replace their reflective tape with patches of peeled bark.
	for pivot in hunt.fallen:
		for part in pivot.get_children():
			if part.material_override==paint.dim:part.visible=false
			if part.material_override==paint.pine:part.material_override=paint.bark
		for j in 17:
			var h:=rng.randf_range(.8,6.8)
			var r:=.38-.023*h
			var a:=rng.randf_range(-1.,1.)
			var loc:=Vector3(sin(a)*r,h,cos(a)*r)
			shape(pivot,"bark","core" if j%5==1 else "pine",loc,Vector3(.034,rng.randf_range(.19,.62),.031),Vector3(.01,a,.03))
	for hazard in preload("res://scripts/course.gd").HAZARDS[0]:
		var d:=float(hazard[0])
		root=Transform3D(Basis.IDENTITY,trail(d))
		match hazard[1]:
			"left":_root_plate()
			"right":_timber_stack()
			"duck":
				if d>235.:_ruptured_main()
				else:_snag(d<120.)
	root=Transform3D.IDENTITY

# Mud and stones still held by the radial roots of an uprooted pine.
func _root_plate():
	var base:=Vector3(.99,1.,0.)
	batch("slate","pine",base,Vector3(2.68,2.38,.49))
	for j in 17:
		var theta:=j*2.399
		var point:=base+Vector3(.88*cos(theta),1.01*sin(theta),-.014)
		batch("slate","rock" if j%3==1 else "pine",point,Vector3(.76,.56,.47),Vector3(0,0,theta+.7))
		if j%3==0:batch("fern","foliage",point,Vector3.ONE*.62,Vector3(.67,theta,theta))
	for j in 4:
		var src:=Vector3(1.95+j*.46,.96,.0)
		var dest:=src+Vector3(.4,.99+.33*sin(j*3.1),-.16)
		limb(src,dest,.14,"bark")
		limb(src.lerp(dest,.48),dest+Vector3(.56,-.39,.24),.071,"bark")
		batch("fern","foliage",dest,Vector3.ONE*.91,Vector3(1.26,j,.23))
	light(Vector3(-.84,.77,.94),Color("ffb980"),1.15,3.8)
	limb(base,Vector3(6.,.46,-.08),.55,"bark")
	for i in 37:
		var theta:=i*2.399
		var axis:=Vector3(cos(theta),sin(theta),0.)
		var tangent:=Vector3(-axis.y,axis.x,0.)
		var reach:=rng.randf_range(1.13,2.12)
		var prev:=base+axis*.14+Vector3.BACK*.14
		for j in 5:
			var u:float=(j+1)*.2
			var q:=base+axis*reach*u+tangent*rng.randf_range(-.17,.17)
			q.x=maxf(-CUT_EDGE+.09,q.x)
			q.z=rng.randf_range(.095,.21)
			if j==1:
				batch("slate","pine" if i%3 else "rock",q-Vector3.BACK*.21,Vector3(.53,.71,.46),Vector3(0,0,theta))
			limb(prev,q,.18-.15*u,"core" if j==4 and i%3==0 else "bark")
			if j>1 and i%2==0:
				var tip:=q+tangent*.17+axis*.21
				tip.x=maxf(-CUT_EDGE+.02,tip.x)
				limb(q,tip,.037,"pine")
				limb(tip,tip-Vector3.UP*rng.randf_range(.12,.48),.013,"pine")
			prev=q
	for i in 12:
		var pt:=Vector3(.17+i*.24,rng.randf_range(.0,.32),rng.randf_range(-.22,.22))
		batch("fern","foliage",pt,Vector3.ONE*rng.randf_range(.47,1.31),Vector3(0,i,0))
		batch("slate","rock",pt,Vector3(.65,.67,.39))

# A rack of wet logs outside the yard. Keep the exposed ends on the
# right so runners can see the edge even at grazing angles.
func _timber_stack():
	for j in 5:
		var r:=rng.randf_range(.259,TRUNK_RADIUS)
		var end:=CUT_EDGE-(.025 if j==2 else rng.randf_range(.052,.185))
		var y:=.21+j*.514
		var p:=Vector3(end,y,0.)
		limb(p,Vector3(-6.,y+.067*sin(2.34*j),0),r*2.,"pale" if j==3 else "bark")
		pipe(p+Vector3.RIGHT*.004,r*1.86,.016,"core",1)
		pipe(p+Vector3.RIGHT*.013,r*1.41,.006,"pine",1)
		pipe(p+Vector3.RIGHT*.018,r*1.35,.007,"core",1)
		for k in 6:
			var knot:=p+Vector3(-rng.randf_range(.23,4.6),rng.randf_range(-.11,.12),r-.014)
			batch("bark","core" if k%3==0 else "pine",knot,Vector3(.31,.038,.041),Vector3(0,0,.097))
	for x in [-3.61,-.49]:
		for z in [-.27,.27]:
			pipe(Vector3(x,1.23,z),.107,2.77,"rust")
		for n in 3:
			var u:float=x+.027*n+.057
			limb(Vector3(u,0,.293),Vector3(u+.04,2.62,.293),.018,"steel")
			limb(Vector3(u+.04,2.62,.293),Vector3(u+.04,2.62,-.293),.018,"steel")
		box(Vector3(x+.08,1.22,.30),Vector3(.14,.071,.02),"rust")

# Leave an unbroken silhouette above the opening. The crown and snapped
# limbs stay above the main trunk, outside the crouched camera's path.
func _snag(birch:bool):
	var hand:=1. if birch else -1.
	var wood:="pale" if birch else "bark"
	var base:=Vector3(0,1.40,0.)
	pipe(base,TRUNK_RADIUS*2.,9.2,wood,1)
	for side in [-1,1]:
		var p:=Vector3(3.43*side,-.23,-.16)
		limb(p,p+Vector3(.11,1.84,.12),.76,"bark")
		for i in 15:
			var loc:=p+Vector3(.32*cos(i*2.399),1.69,.32*sin(i*2.399))
			limb(loc,loc+Vector3(rng.randf_range(-.1,.1),rng.randf_range(.09,.78),.02),.073,"core" if i%3 else "bark")
	for i in 8:
		if i in [3,6]:continue
		var p:=base+Vector3(hand*(-2.86+i*.84+rng.randf_range(-.21,.21)),.16,.0)
		var top:=p+Vector3(hand*rng.randf_range(.28,1.),rng.randf_range(.58,2.),rng.randf_range(-.37,.37))
		var fork:=p.lerp(top,.56)+Vector3(-hand*.143,.07,.07)
		limb(p,fork,.175,wood)
		limb(fork,top,.108,wood)
		for j in 4:
			var src:=fork.lerp(top,rng.randf_range(-.23,.86))
			var tip:=src+Vector3(rng.randf_range(-.71,.56),rng.randf_range(.15,.83),rng.randf_range(-.5,.49))
			limb(src,tip,.06,wood)
			for k in 3:
				var spread:=Vector3(rng.randf_range(-.32,.37),rng.randf_range(.12,.45),.09)
				limb(tip-spread*.03,tip+spread,.018,"core" if j==3 else wood)
			if not birch and j%2==0:
				batch("fern","foliage",tip,Vector3.ONE*.99,Vector3(.32,i,.86))
	for n in 57:
		var a:=rng.randf_range(-1.3,1.3)
		var pt:=base+Vector3(rng.randf_range(-3.2,3.2),sin(a)*.287,cos(a)*.287)
		batch("bark","pine" if birch or n%4 else "core",pt,Vector3(rng.randf_range(.056,.37),.043,.044),Vector3(-a,0,.076))
	# Spill reflected lamp light through the gap.
	light(Vector3(hand*1.1,.51,-1.59),Color("8ecbd9") if birch else Color("f4b474"),1.38,4.5)
	if not birch:light(Vector3(1.47,2.68,1.61),Color("85bdd7"),1.38,4.7)

func _ruptured_main():
	for y in [1.40,1.98]:
		pipe(Vector3(0,y,0),.57,14.4,"rust",1)
		for x in [-5.7,-2.62,1.4,4.55]:
			for dx in [-.046,.046]:
				pipe(Vector3(x+dx,y,0),.63,.068,"steel",1)
			for k in 10:
				pipe(Vector3(x,y+.293*cos(k*TAU/10.),.293*sin(k*TAU/10.)),.035,.21,"rust",1)
	for s in [-1,1]:
		pipe(Vector3(7.23*s,1.32,0),.64,4.54,"rust")
		limb(Vector3(s*7.,3.45,0),Vector3(s*4.5,2.1,0),.18,"steel")
		for n in 4:
			pipe(Vector3(7.23*s,2.7+.17*n,0),.72,.094,"steel")
	for n in 3:
		var last:=Vector3(-7.,3.48,.21)
		for j in 24:
			var u:float=(j+1)/24.
			var p:=Vector3(14.*u-7.,3.48-(1.14+.26*n)*sin(PI*u),.22+.04*n)
			limb(last,p,.041,"rubber")
			last=p
	light(Vector3(-.69,.57,-1.61),WARM,1.41,4.31)

const RAILS:=[[-58.,-44.,1.37],[48.,60.18,1.63],[234.,246.18,1.63],[257.3,258.7,3.38]]

func _path_width(d:float)->float:
	var width:=2.71+smoothstep(238.,256.,d)*4.
	# Follow the guard rails on the bridge and at the two washouts.
	for rail in RAILS:
		var margin:=maxf(rail[0]-d,d-rail[1])
		if margin<4.:width=lerpf(rail[2],width,smoothstep(.12,4.,margin))
	return width

func slide(p:Vector3,delta:Vector3,radius:=.44)->Vector3:
	var d:=clampf(-p.z-delta.z,START-1.,FOREST_END-1.78)
	if Pursuit.in_fork(d):return hunt.constrain(self,p,p.x+delta.x,d)
	var width:=_path_width(d)
	var wanted:=p.x+delta.x
	var offset:=absf(wanted-road(d))
	# When the road bends away, pushing into the outer verge should not
	# tow the runner around the bend at full speed. Steering inwards or
	# moving parallel to the verge immediately restores normal speed.
	if offset>width and absf(p.x-road(d))>width:
		var pressure:=(offset-width)/maxf(absf(delta.z),.001)
		d=lerpf(d,-p.z,.81*smoothstep(.01,.56,pressure))
		width=_path_width(d)
	var x:=clampf(wanted,road(d)-width,road(d)+width)
	for tree in trees:
		if absf(tree.y-d)>1.1: continue
		var diff:=Vector2(x-tree.x,d-tree.y)
		if diff.length()<tree.z+radius:
			var move:Vector2=diff.normalized()*(tree.z+radius)
			x=tree.x+move.x
			d=tree.y+move.y
	if d<START+7.34 and d>START+1.2:x=maxf(x,-1.86)
	return trail(d,x-road(d))

func clear_line(a:Vector3,b:Vector3)->bool:
	return absf(a.z-b.z)<29

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	siren.light_energy=8. if sin(t*6.9)>.36 else .34
	wreck_glow.light_energy=3.1 if sin(t*6.9)>.43 else .27
	window_shape.visible=player.z>33.
	window_neck.rotation.z=-.45-.29*smoothstep(37.,42.,player.z)+.037*sin(t*4.1)
	booth_light.light_energy=2.7 if absf(player.z-30.)>4.5 else .026
	watching.visible=player.z> -START-6.8 and not (sin(t*3.)>.993)
	watching.rotation.z=.085*sin(t*1.6)
	rain.position=player+Vector3.UP*5.2
	rain.visible=env.volumetric_fog_enabled
