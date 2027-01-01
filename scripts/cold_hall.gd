extends "res://scripts/station.gd"

const SALT=Color("dbefd9")
const BRINE=Color("78e5fa")
const AMBER=Color("ff8735")
const CHERRY=Color("ff3219")
const BAY=14.
const BRAKE=Vector3(-1.1,1.42,-49.37)
# Forward distances are measured down the building, not along the path.
# Each cold bank has one passage, with room to approach from either side.
const BANKS:=[
	[10.,-7.,5.6],[24.,7.,6.2],[37.,-8.,6.6],[52.,4.5,8.6],
	[68.,-7.,7.4],[87.,7.,7.],[104.,0.,6.],[115.,0.,5.6],[129.,0.,6.],
	[146.,-8.,7.8],[162.,8.,8.2],[178.,.0,7.8],[192.,-8.,7.6],
	[208.,8.,8.],[228.,0.,5.6]]
const BARS:=[[87.,7.,7.,0],[146.,-8.,7.8,1],[178.,0.,7.8,0],[208.,8.,8.,1]]
const ISLANDS:=[[-6.3,17.,3.,5.],[7.,31.3,3.8,4.2],[6.,43.,3.,5.],[-5.,60.,3.2,5.6],
	[-5.,79.,3.1,5.5],[1.,77.,3.,6.],[6.,96.,3.,6.],[-7.,95.,3.,5.],
	[6.,138.,4.,6.],[-7.,169.,3.,5.],[4.5,185.,3.,4.2],[-7.5,215.,3.,5.]]
var solids:Array[Rect2]=[]
var spinners:Array[Node3D]=[]
var lamps:Array[OmniLight3D]=[]
var trolley:Node3D
var load_bag:Node3D
var cabinet:Node3D
var brake:Node3D
var ice_seal:Node3D
var drop:Node3D
var shutter:Node3D
var grid_lights:Array[OmniLight3D]=[]
var mist:ShaderMaterial
var blades_phase:=0.
var motor_shade:StandardMaterial3D
var verge:StandardMaterial3D

func _ready():
	theme=0
	rng.seed=18021
	_environment()
	_materials()
	env.ambient_light_color=Color("88a5bc")
	env.ambient_light_energy=.115
	env.fog_light_color=Color("20435a")
	env.fog_density=.039
	env.fog_light_energy=.47
	env.volumetric_fog_density=.047
	env.volumetric_fog_length=39.
	env.tonemap_exposure=1.27
	var pp:=dust.process_material as ParticleProcessMaterial
	pp.gravity=Vector3(.022,-.107,-.048)
	pp.scale_min=.51
	pp.scale_max=1.63
	_finish()
	_shell()
	for a in BANKS:
		var lo:float=a[1]-a[2]*.5
		var hi:float=a[1]+a[2]*.5
		var metal:bool=a[0] in [10.,104.,115.,129.,228.]
		_bank(-BAY,lo,a[0],metal)
		_bank(hi,BAY,a[0],metal)
		_port(a[1],a[0],a[2])
	for a in ISLANDS:_storage(a[0],a[1],a[2],a[3])
	for a in BARS:_bar(a[0],a[1],a[2],a[3])
	_carriage()
	_conveyor()
	_tread(Vector2(-.8,1.),Vector2(-1.65,7.))
	_tread(Vector2(-2.01,7.36),Vector2(-6.48,7.3))
	_tread(Vector2(-6.7,7.89),Vector2(-7.,12.))
	_tread(Vector2(-7.23,39.6),Vector2(-7.7,43.))
	_tread(Vector2(-7.7,43.),Vector2(-1.1,48.48))
	_airlock()
	_flush()

func _finish():
	for row in [["frost","578693",.28,.535,1.],["white","abc2c4",.23,.42,.3],["ivory","b5ad90",.18,.16,.29],["iron","30495a",.64,.27,.15],["mark","9e3923",.32,.19,.4],["steelblue","1f5266",.39,.31,.52],["vial","225567",.18,.53,.9],["concrete","53626b",.12,.33,.92]]:
		var m:=ShaderMaterial.new()
		m.shader=preload("res://assets/rime.gdshader")
		m.set_shader_parameter("pat",FIELD)
		m.set_shader_parameter("tint",Color(row[1]))
		m.set_shader_parameter("metal",row[2])
		m.set_shader_parameter("snow",row[3])
		m.set_shader_parameter("pane",row[4])
		paint[row[0]]=m
	var rim:=TorusMesh.new()
	rim.rings=32
	rim.ring_segments=7
	rim.outer_radius=.5
	rim.inner_radius=.449
	units["rim"]=rim
	# Slightly bent, faceted tips keep the silhouette irregular in backlight.
	for k in 3:
		var tip:=SurfaceTool.new()
		tip.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev:=PackedVector3Array()
		for q in 6:
			var u:=float(q)/5.
			var ring:=PackedVector3Array()
			for i in 7:
				var a:=i*TAU/7.
				var r:float=.47*pow(1.-u,.81)*rng.randf_range(.8,1.14)+.006
				ring.append(Vector3(r*sin(a)+u*u*(k-1)*.39,-u,r*cos(a)))
			if q>0:
				for i in 7:
					var j:=(i+1)%7
					for v in [prev[i],ring[j],ring[i],prev[i],prev[j],ring[j]]:tip.add_vertex(v)
			prev=ring
		tip.generate_normals()
		units["icicle%d"%k]=tip.commit()
	mist=ShaderMaterial.new()
	mist.shader=preload("res://assets/cold_vapor.gdshader")
	mist.set_shader_parameter("pat",FIELD)
	mist.set_shader_parameter("fog",Color("72a0b7"))
	motor_shade=paint.cold.duplicate()
	paint["signal"]=motor_shade
	verge=paint.safe.duplicate()
	paint["latch"]=verge

func _vapor(at:Vector3,w:float,h:float,spin:=0.):
	var plane:=QuadMesh.new()
	plane.size=Vector2(w,h)
	var v:=MeshInstance3D.new()
	v.mesh=plane
	v.material_override=mist
	v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.position=at
	v.rotation=Vector3(-.26,spin,0.)
	v.visibility_range_end=28.
	add_child(v)

func _frozen(at:Vector3,w:float,n:int,height:float):
	for j in n:
		var r:=rng.randf_range(.04,.185)
		var l:=rng.randf_range(.12,height)
		var v:=at+Vector3(w*rng.randf_range(-.5,.5),0,rng.randf_range(-.09,.09))
		batch("icicle%d"%(j%3),"frost",v,Vector3(r,l,r),Vector3(0.,rng.randf()*TAU,rng.randf_range(-.04,.04)))

func _shell():
	box(Vector3(0,2.7,4.3),Vector3(28.,6.8,.52),"steelblue")
	box(Vector3(0,2.7,-239.3),Vector3(28.,6.8,.52),"iron")
	for i in 30:
		var z:float=-i*8.
		var chase:=z< -125.
		box(Vector3(0.,-.13,z),Vector3(28.,.26,8.),"concrete" if chase else "frost")
		box(Vector3(0.,6.23,z),Vector3(28.,.42,8.),"iron")
		box(Vector3(0.,5.7,z),Vector3(28.,.39,.43),"steelblue")
		for s in [-1,1]:
			box(Vector3(14.2*s,2.87,z),Vector3(.42,6.53,8.),"white")
			for j in 6:box(Vector3(13.956*s,2.74,z-3.98+j*1.333),Vector3(.082,6.,.033),"iron")
			box(Vector3(13.89*s,.26,z),Vector3(.23,.52,8.),"steelblue")
			box(Vector3(13.86*s,1.47,z),Vector3(.27,.118,8.),"mark")
			for j in 3:
				var p:=Vector3(s*(12.42-j*.49),4.97,z)
				pipe(p,.27,8.01,"mark" if j==0 else "frost",2)
				pipe(p+Vector3.FORWARD*2.,.35,.17,"iron",2)
			for x in [2.,8.,12.]:
				var p:=Vector3(x*s,4.46,z)
				box(p,Vector3(.17,.18,8.),"iron")
				box(p+Vector3.DOWN*.11,Vector3(.33,.041,8.),"steel")
				pipe(p+Vector3.UP*.54,.043,1.17,"steel")
				box(Vector3(x*s,.006,z),Vector3(.116,.011,7.998),"iron")
			if i%2==0:
				_chiller(Vector3(s*5.45,4.33,z),chase)
			elif i%3==0:_vapor(Vector3(7.*s,.61,z+2.),14.,3.,.36*s)
			if chase:
				for j in 9:box(Vector3(s*5.,.019,z+j*.106),Vector3(7.,.032,.045),"iron")
			if i%2==1:
				box(Vector3(13.81*s,2.6,z),Vector3(.22,.37,2.41),"rubber")
				box(Vector3(13.68*s,2.6,z),Vector3(.06,.17,2.27),"warm" if chase else "signal")
				var l:=light(Vector3(13.19*s,2.48,z),CHERRY if chase else BRINE,3.6,9.3)
				if chase:flickers.append([l,4.5,float(i)])
				else:lamps.append(l)
	box(Vector3(0.,-.12,-237.),Vector3(28.,.24,6.),"iron")
	for d in [18.,31.,45.,62.,74.,93.,138.,157.,171.,198.,217.]:
		_vapor(Vector3(0.,.56,-d),22.,3.84,.22)
		for j in 3:
			var p:=Vector3(-10.+j*10.,3.76,-d)
			for s in [-1,1]:pipe(p+Vector3(.63*s,.72,0),.026,1.58,"steel")
			box(p,Vector3(1.71,.19,.37),"iron")
			box(p+Vector3.DOWN*.094,Vector3(1.56,.05,.22),"signal" if d<125 else "warm")
			var l:=light(p+Vector3.DOWN*.35,BRINE if d<125 else AMBER,4.7,9.5)
			if d<125:lamps.append(l)
			else:grid_lights.append(l)

func _chiller(p:Vector3,red:bool):
	box(p,Vector3(4.68,1.92,1.24),"steelblue")
	box(p+Vector3.UP*.89,Vector3(4.79,.16,1.38),"frost")
	for s in [-1,1]:
		var f:=p+Vector3(1.13*s,0,.65)
		pipe(f,1.68,.22,"rubber",2)
		for j in 4:
			var size:float=1.72-.37*j
			batch("rim","iron",f+Vector3.BACK*.3,Vector3(size,.17,size),Vector3(PI/2,0,0))
		var rotor:=group(self,f+Vector3.BACK*.18)
		spinners.append(rotor)
		for i in 6:
			var a:float=i*PI/3.
			shape(rotor,"b","mark" if red else "white",Vector3(.494*sin(a),.494*cos(a),0),Vector3(.231,.64,.053),Vector3(0.,.42,-a-.18))
			box(f+Vector3.BACK*.32,Vector3(.033,1.67,.048),"steel",Vector3(0,0,a*.5))
		pipe(f+Vector3.BACK*.33,.26,.15,"mark",2)
		box(p+Vector3(2.21*s,0,.65),Vector3(.092,1.28,.043),"warm" if red else "signal")
	_frozen(p+Vector3(0,-.93,.62),4.6,18,.84)
	_vapor(p+Vector3(0,-.98,1.),5.33,2.36)

func _bank(left:float,right:float,d:float,metal:bool):
	var w:=right-left
	var x:=(right+left)*.5
	var p:=Vector3(x,0,-d)
	solids.append(Rect2(left,-d-1.42,w,2.84))
	box(p+Vector3.UP*2.15,Vector3(w,4.3,2.8),"white" if metal else "steelblue")
	var count:=maxi(1,roundi(w/1.53))
	for s in [-1.,1.]:
		for j in count:
			var q:=p+Vector3(((j+.5)/count-.5)*w,0,s*1.426)
			box(q+Vector3.UP*2.14,Vector3(w/count-.046,4.19,.042),"white" if metal else "iron")
			if metal:
				box(q+Vector3.UP*.32,Vector3(w/count,.62,.053),"steelblue")
				box(q+Vector3.UP*2.03,Vector3(w/count,.15,.06),"mark")
			else:
				for k in 4:
					var r:=q+Vector3(0,.54+k*.88,.06*s)
					box(r,Vector3(w/count-.075,.814,.11),"frost" if rng.randf()<.32 else "steelblue")
					box(r+Vector3(.0,.196,.059*s),Vector3(.62,.096,.035),"rubber")
					box(r+Vector3(-.32,.0,.059*s),Vector3(.28,.183,.022),"ivory")
		box(p+Vector3(0,4.28,s*1.46),Vector3(w,.139,.23),"frost")
		_frozen(p+Vector3(0,4.22,s*1.52),w,count*4,1.05)
	if not metal and w>6.:
		var side:=1 if x<0 else -1
		var edge:=right if side>0 else left
		root=Transform3D(Basis(Vector3.UP,PI/2*side),Vector3(edge,2.56,-d))
		box(Vector3.ZERO,Vector3(1.61,1.55,.12),"iron")
		label(Vector3(0,.11,.08),"%02d"%int(d/3.),.75,Color("d4e4cc"))
		root=Transform3D.IDENTITY

func _port(x:float,d:float,w:float):
	var p:=Vector3(x,0.,-d)
	box(p+Vector3.UP*4.44,Vector3(w,1.74,2.87),"iron")
	for s in [-1.,1.]:
		var q:=p+Vector3((w*.5-.07)*s,1.78,1.51)
		box(q,Vector3(.22,3.64,.23),"steel")
		box(q,Vector3(.08,1.56,.246),"safe" if d<126. else "warm")
		pipe(q+Vector3.DOWN*1.38,.29,.86,"mark")
	light(p+Vector3(0,2.6,2.02),SAFE if d<126. else AMBER,3.54,10.)
	box(p+Vector3(0,3.074,1.55),Vector3(1.41,.148,.23),"safe")
	_frozen(p+Vector3(0,3.55,1.223),w,21,.73)
	if d in [10.,52.,104.,115.,129.,228.]:
		var line:String={10.:"KÜHLHAUS   III",52.:"ROLLREGAL   04",104.:"LUFTSCHLEUSE",115.:"− 32 °C",129.:"VERSAND",228.:"FLUTSTOLLEN"}[d]
		box(p+Vector3(0,3.97,1.49),Vector3(minf(5.3,w),.81,.16),"rubber")
		label(p+Vector3(0,3.96,1.59),line,.38,SALT)

func _storage(x:float,d:float,w:float,l:float):
	solids.append(Rect2(x-w*.5,-d-l*.5,w,l))
	var p:=Vector3(x,0,-d)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			box(p+Vector3(s*(w*.5-.082),2.13,t*(l*.5-.08)),Vector3(.141,4.3,.14),"iron")
		box(p+Vector3(0,4.19,s*(l*.5-.08)),Vector3(w,.19,.167),"steelblue")
		box(p+Vector3(s*(w*.5-.076),4.18,0),Vector3(.158,.21,l),"iron")
		box(p+Vector3(s*(w*.5-.076),.5,0),Vector3(.122,.17,l),"steel")
	for j in 2:
		var u:float=x+(j-.5)*w*.41
		pipe(Vector3(u,3.87,-d),.065,l,"steel",2)
		for i in 3:
			var at:=Vector3(u,3.85,-d+l*.31*(i-1))
			var sack:Node3D=suspended(self,at,rng.randf_range(2.69,3.61),rng.randi()%3,rng.randf_range(-1.67,1.67))
			hanging.append(sack)
	_frozen(p+Vector3(0,4.12,l*.5),w,22,.58)

# The overhead conveyor stops over the inspection floor. Its load continues
# to swing on the chain when the drive stops.
func _conveyor():
	var p:=Vector3(0,5.1,-19.5)
	for dy in [-.15,.15]:box(p+Vector3.UP*dy,Vector3(27.5,.053,.41),"iron")
	box(p,Vector3(27.5,.298,.07),"steel")
	for i in 7:
		var x:=(i-3)*3.95
		pipe(p+Vector3(x,.52,0),.089,1.08,"iron")
		box(p+Vector3(x,.21,0),Vector3(.34,.056,.42),"white")
	trolley=group(self,p)
	for s in [-1,1]:
		shape(trolley,"b","mark",Vector3(0,-.093,s*.25),Vector3(.76,.49,.09))
		for q in [-1,1]:
			shape(trolley,"t","iron",Vector3(q*.204,-.01,s*.154),Vector3(.24,.18,.24),Vector3(PI/2,0,0))
			shape(trolley,"t","brass",Vector3(q*.204,-.01,s*.304),Vector3(.096,.074,.096),Vector3(PI/2,0,0))
	shape(trolley,"b","stripe",Vector3(0,-.31,0),Vector3(.74,.138,.55))
	shape(trolley,"b","warm",Vector3(0,-.32,.27),Vector3(.33,.041,.08))
	load_bag=suspended(trolley,Vector3.DOWN*.36,2.4,1,.53)
	light(Vector3(3.2,3.8,-20.3),Color("aed4cf"),5.,7.3)
	for x in [-11.,-2.,11.]:
		for i in 3:
			var start:=Vector3(x+.224*i,4.87,-19.5)
			var n:=rng.randi_range(1,4)
			sculpt(self,"chain"+str(6*n),start)

# Impressions in the frost lead out of the bay and toward the brake.
func _tread(a:Vector2,b:Vector2):
	var delta:=b-a
	var n:=ceili(delta.length()/.67)
	for i in n:
		var f:=a.lerp(b,float(i)/float(n))
		var yaw:=atan2(-delta.x,delta.y)+rng.randf_range(-.18,.18)
		var shift:=.099 if i%2 else -.099
		root=Transform3D(Basis(Vector3.UP,yaw),Vector3(f.x,.006,-f.y)).translated_local(Vector3(shift,0.,0.))
		for j in 8:
			if j==5 or rng.randf()<.094:continue
			for s in [-1.,1.]:
				var w:float=.045 if j in [0,7] else .058
				box(Vector3(w*.5*s,0.,-.13+j*.037),Vector3(w,.005,.022),"vial",Vector3(0.,-.33*s,0.))
		root=Transform3D.IDENTITY

func _bar(d:float,x:float,w:float,jump:int):
	var y:=.57 if jump else 1.37
	var p:=Vector3(x,y,-d)
	pipe(p,.43,w,"mark",1)
	for i in 9:pipe(p+Vector3((i-4)*w*.108,0,0),.473,.151,"white",1)
	if jump:
		box(p+Vector3.DOWN*.31,Vector3(w,.47,.23),"steelblue")
	else:
		pipe(p+Vector3.UP*.6,.54,w,"frost",1)
		for s in [-1.,1.]:pipe(p+Vector3((w*.5-.52)*s,1.08,0),.09,2.29,"iron")
		_frozen(p+Vector3(0,.44,.255),w,14,.32)

func _carriage():
	for d in [50.75,52.3]:
		box(Vector3(0,.026,-d),Vector3(18.47,.051,.08),"steel")
	cabinet=group(self,Vector3(4.5,0,-51.41))
	shape(cabinet,"b","iron",Vector3(0,1.81,0),Vector3(8.82,3.54,1.59))
	for i in 8:
		var x:=(i-3.5)*1.092
		for j in 4:
			var p:=Vector3(x,.54+.833*j,.82)
			shape(cabinet,"b","white",p,Vector3(1.057,.802,.12))
			shape(cabinet,"b","steel",p+Vector3(0,.17,.1),Vector3(.34,.067,.08))
			shape(cabinet,"b","mark",p+Vector3(-.32,-.22,.065),Vector3(.167,.18,.022))
		shape(cabinet,"t","iron",Vector3(x,.21,.76),Vector3(.37,.21,.37),Vector3(PI/2,0,0))
	shape(cabinet,"b","mark",Vector3(0,.29,.97),Vector3(8.8,.29,.19))
	for i in 22:shape(cabinet,"b","ivory",Vector3(i*.392-4.1,.29,1.07),Vector3(.16,.3,.012),Vector3(0,0,-.55))
	solids.append(Rect2(-1.85,-50.7,1.5,1.32))
	var panel:=BRAKE+Vector3.FORWARD*.65
	box(panel,Vector3(1.36,2.77,1.09),"iron")
	box(panel+Vector3.BACK*.51,Vector3(1.18,2.58,.12),"mark")
	box(BRAKE+Vector3(0,.86,-.05),Vector3(1.09,.29,.081),"rubber")
	label(BRAKE+Vector3(0,.86,.011),"BREMSE",.166,SALT)
	pipe(BRAKE+Vector3(0,.43,-.04),.147,.139,"latch",2)
	pipe(BRAKE+Vector3(0,0,-.038),.714,.112,"iron",2)
	brake=group(self,BRAKE)
	for s in [-1,1]:shape(brake,"b","steel",Vector3(.16*s,.209,.191),Vector3(.039,.58,.087),Vector3(.67,0,0))
	shape(brake,"t","stripe",Vector3(0,.428,.374),Vector3(.11,.58,.11),Vector3(0,0,PI/2))
	light(panel+Vector3(0,1.88,1.32),AMBER,3.7,6.41)

func _bulkhead(d:float)->Node3D:
	var panel:=group(self,Vector3(0,0,-d))
	shape(panel,"b","steelblue",Vector3(0,1.84,0),Vector3(6.,3.71,.39))
	for i in 17:shape(panel,"b","white",Vector3(0,.31+i*.19,0),Vector3(5.87,.178,.49))
	shape(panel,"b","mark",Vector3(0,.154,0),Vector3(5.98,.308,.59))
	return panel

func _airlock():
	ice_seal=_bulkhead(115.)
	drop=_bulkhead(129.)
	shutter=_bulkhead(228.)
	box(Vector3(0,2.93,4.2),Vector3(28.,6.,.4),"iron")
	box(Vector3(-1.7,1.68,-8.44),Vector3(4.18,1.47,.096),"iron")
	label(Vector3(-1.7,2.08,-8.37),"WENN DIE LÜFTER STEHEN",.194,AMBER)
	label(Vector3(-1.7,1.51,-8.37),"Stehen bleiben.\nOder geduckt weiter.",.19,SALT)
	light(Vector3(-1.8,2.6,-7.21),SALT,4.2,6.)
	light(Vector3(-6,3.45,-4.),BRINE,4.8,13.)
	for d in [110.,122.]:
		for s in [-1.,1.]:
			var p:=Vector3(4.29*s,.7,-d)
			solids.append(Rect2(p.x-.55,p.z-1.42,1.1,2.84))
			box(p,Vector3(.86,1.42,2.64),"iron")
			box(p+Vector3(-.44*s,.02,0),Vector3(.06,.97,2.26),"warm")
			for i in 18:pipe(p+Vector3(-.52*s,.02,-1.088+.128*i),.055,1.17,"steel")
			for i in 4:pipe(p+Vector3(-.52*s,-.56+i*.37,0),.078,2.33,"iron",2)
			light(p+Vector3(-.87*s,.4,0),AMBER,6.8,10.)
			_vapor(p+Vector3(0.,1.2,0.),3.68,1.62,PI/2)
	light(Vector3(0,2.46,-232.),SAFE,4.9,10.)
	box(Vector3(0,2.7,-237.),Vector3(28.,6.,.38),"steelblue")

var motor:=1.
var alarm:=false
var rail_time:=0.
var last_frame:=0.
func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	blades_phase+=clampf(t-last_frame,0.,.09)*motor*13.
	last_frame=t
	# Motion after the trolley hits the bumper is a damped pendulum.
	var travel:=maxf(0.,rail_time-1.6)
	var coast:=maxf(0.,travel-3.1)
	trolley.position.x=9.4-12.31*smoothstep(0.,3.1,travel)
	load_bag.rotation.z=.24*sin(minf(1.,travel/3.1)*TAU)-.63*sin(coast*2.52)*exp(-coast*.42)
	load_bag.rotation.y=.53+.42*sin(travel*1.6)*exp(-coast*.19)
	hanging[0].rotation.x=.103*sin(rail_time*16.1)*exp(-pow((rail_time-.75)*5.,2.))
	hanging[0].rotation.z+=.211*sin(rail_time*2.)*exp(-rail_time*.61)
	for f in spinners:
		var on:=absf(f.position.z-player.z)<28.
		f.visible=on
		if on:f.rotation.z=blades_phase*signf(f.position.x)
	var tint:Color=BRINE if motor>.98 else (AMBER if motor>.08 else CHERRY)
	motor_shade.albedo_color=tint
	motor_shade.emission=tint
	motor_shade.emission_energy_multiplier=3.9 if motor>.08 else .33
	for l in lamps:
		l.light_color=tint
		l.light_energy*=.072+.96*motor
	if alarm:
		for l in grid_lights:
			l.light_color=CHERRY
			l.light_energy*=.77+.53*sin(t*4.68+l.position.z)
