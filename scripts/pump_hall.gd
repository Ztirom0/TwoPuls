extends "res://scripts/station.gd"

# Dimensions in metres, with water level 0 in the intake and LIFT above the lock.
const LIFT:=3.6
const INLET:=-89.
const OUTLET:=-112.
const GREEN=Color("69ffd7")
const SALT=Color("9bdff1")
const AMBER=Color("ff863b")
const DANGER=Color("ff2115")
const WALLS:=[
	# mid x, mid z, width, length. Both routes meet at the east lock.
	[0,-31,20,17],[-17,-57,8,7],[9,-61,9,13],
	[-7.5,-87,33,4],[22,-87,4,4],
	[-7.5,-114,33,4],[22,-114,4,4],
	[7,-140,34,6],[-8,-180,32,8],
	[18,-196,6,9],[-14,-218,20,6],[14,-218,20,6]
]
const PIPES:=[[-17,-44,14],[16,-80,16],[-16,-153,16],[16,-188,16]]
var basin:ShaderMaterial
var water:MeshInstance3D
var airlock:Array[Node3D]=[]
var wheels:Array[Node3D]=[]
var craft:Node3D
var blades:Array[Node3D]=[]
var splashes:Array[GPUParticles3D]=[]
var streams:Array[GPUParticles3D]=[]
var paddles:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var port_lamp:MeshInstance3D
var starboard_lamp:MeshInstance3D
var alarm_lamp:OmniLight3D
var red_lenses:Array[MeshInstance3D]=[]
var beacon:Node3D
var gate_lamp:MeshInstance3D
var gauge:Node3D
var ghost:Node3D
var tail:Node3D
var snout:Node3D
var jaw:Node3D
var flippers:Array[Node3D]=[]
var foam_light:OmniLight3D
var watcher:Node3D
var mask:Node3D
var window_glow:OmniLight3D

func _ready():
	theme=2
	rng.seed=417
	_environment()
	_materials()
	env.ambient_light_color=Color("8da8b4")
	env.ambient_light_energy=.126
	env.tonemap_exposure=1.38
	env.fog_light_color=Color("1e3e4d")
	env.fog_light_energy=.47
	env.fog_density=.024
	env.volumetric_fog_density=.036
	env.volumetric_fog_length=49.
	for d in [["oxide","96401d"],["lead","374845"],["green","326b65"],["ivory","b2aa87"],["hull","40463c"],["timber","89643a"],["mold","48432f"]]:
		var m:=paint.rust.duplicate() as ShaderMaterial
		m.set_shader_parameter("paint",Color(d[1]))
		paint[d[0]]=m
	for d in [["alarm",DANGER,5.6],["aqua",GREEN,4.2],["torch",AMBER,3.8]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=d[1]
		m.emission_enabled=true
		m.emission=d[1]
		m.emission_energy_multiplier=d[2]
		paint[d[0]]=m
	var torus:=TorusMesh.new()
	torus.outer_radius=.5
	torus.inner_radius=.392
	torus.rings=32
	torus.ring_segments=8
	units["ring"]=torus
	basin=ShaderMaterial.new()
	basin.shader=preload("res://assets/basin.gdshader")
	basin.set_shader_parameter("flecks",FIELD)
	_pool(0,0,9.,INLET,48.)
	water=_pool(14.5,0,INLET,OUTLET,11.)
	_pool(0,LIFT,OUTLET,-234.,48.)
	_hall()
	_lock()
	_launch_boat()
	_flush()

func _pool(x:float,y:float,a:float,b:float,width:float)->MeshInstance3D:
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(width,a-b)
	mesh.subdivide_width=int(width*3.4)
	mesh.subdivide_depth=int((a-b)*3.4)
	var lake:=MeshInstance3D.new()
	lake.mesh=mesh
	lake.material_override=basin
	lake.position=Vector3(x,y,(a+b)*.5)
	lake.extra_cull_margin=.9
	lake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	return lake

func _hall():
	# Rows of buried intake pipes carry on above the waterline.
	for s in [-1,1]:
		for i in 20:
			var z:=3.-12.*i
			var y:=0. if z>INLET else LIFT
			var h:=12.5-y
			box(Vector3(24.4*s,5.25,z),Vector3(.8,14.5,12.),"wall")
			box(Vector3(24.*s,y+.44,z),Vector3(.16,2.38,12.),"green")
			box(Vector3(23.87*s,y+1.57,z),Vector3(.16,.18,12.),"oxide")
			box(Vector3(23.93*s,5.2,z-5.8),Vector3(.5,14.6,.56),"lead")
			for k in 3:
				var p:=Vector3(s*(23.13-.61*k),y+3.6,z)
				pipe(p,.45,12.05,"rust" if k==1 else "steel",2)
				for m in [-3.,3.]:pipe(p+Vector3.BACK*m,.59,.22,"rubber",2)
			box(Vector3(s*22.48,y+4.18,z),Vector3(3.1,.23,12.),"lead")
			for m in [0.,3.,-3.,6.]:
				box(Vector3(s*21.05,y+4.83,z+m),Vector3(.074,1.18,.065),"rust")
			for rise in [4.78,5.39]:pipe(Vector3(s*21.05,y+rise,z),.075,12.06,"oxide",2)
			if i%2==0:
				pipe(Vector3(s*22.,y+h*.61,z),1.2,h*.67,"steel")
				pipe(Vector3(s*22.,y+4.35,z),1.54,.18,"oxide")
			if i%3==0:
				box(Vector3(22.9*s,y+2.6,z),Vector3(.7,.19,2.48),"rubber")
				box(Vector3(22.78*s,y+2.48,z),Vector3(.36,.09,2.23),"cold")
				light(Vector3(22.27*s,y+2.19,z),SALT,4.7,11.8)
	for i in 20:
		var z:=3.-12.*i
		box(Vector3(0,12.77,z),Vector3(49.,.56,12.),"steel")
		for y in [10.7,12.14]:box(Vector3(0,y,z),Vector3(48.,.31,.43),"lead")
		for k in 24:
			box(Vector3(k*2.-23.,11.44,z),Vector3(2.62,.14,.18),"rust",Vector3(0,0,.643 if k%2 else -.643))
		for s in [-1,1]:
			var p:=Vector3(s*12.,9.2,z)
			pipe(p+Vector3.UP*.78,.036,1.71,"rubber")
			pipe(p,.95,.18,"steel")
			pipe(p+Vector3.DOWN*.16,.79,.16,"warm" if i%4==0 else "cold")
			if i%2==0:
				var bulb:=light(p+Vector3.DOWN*.42,AMBER if i%4==0 else SALT,7.3,17.)
				if i%4==0:flickers.append([bulb,6.6,rng.randf()*3.])
	box(Vector3(0,5.,9.2),Vector3(48.,14.,.4),"lead")
	box(Vector3(0,5.,-231.),Vector3(48.,14.,.4),"lead")
	for i in WALLS.size():
		var a:Array=WALLS[i]
		var y:=LIFT if a[1]<OUTLET else 0.
		_block(Vector3(a[0],y,a[1]),a[2],a[3],i)
	for a in PIPES:
		_low(Vector3(a[0],LIFT if a[1]<OUTLET else 0.,a[1]),a[2])
	# A flooded crew landing, rope coils, floating rescue rings.
	for s in [-1,1]:
		box(Vector3(17.*s,.05,2.77),Vector3(14.03,.96,12.43),"lead")
		for j in 7:
			var p:=Vector3(s*(10.42+j*2.166),1.09,-3.23)
			pipe(p,.089,1.14,"steel")
			box(p+Vector3.UP*.358,Vector3(.099,.21,.099),"brass")
		for y in [.99,1.58]:
			pipe(Vector3(17.02*s,y,-3.23),.065,13.97,"oxide",1)
		for i in 15:
			box(Vector3(7.58*s,.38,5.7-i*.59),Vector3(4.8,.24,.575),"timber")
		for i in 4:
			var p:=Vector3(5.39*s,.4,5.4-i*2.7)
			pipe(p,.27,2.56,"rust")
			for j in 5:pipe(p+Vector3.UP*(.33+j*.059),.36,.055,"brass")
			pipe(p+Vector3.UP*1.21,.34,.084,"dim")
		batch("ring","oxide",Vector3(6.06*s,.6,1.),Vector3(1.,.51,1.))
		_lantern(Vector3(6.94*s,2.32,-2.),AMBER,"torch",5.)
	_sign(Vector3(0.,3.74,-6.8),"PUMPWERK    /    07",.48,7.2)
	_sign(Vector3(0.,2.05,-10.65),"BEI ROT    ·    RUDER STILL",.316,6.46)
	for a in [[-15.,-20.],[15.,-20.],[-14.,-69.],[16.,-73.],[-16.,-131.],[-13.,-166.],[14.,-170.],[6.,-209.]]:
		var p:=Vector3(a[0],2.96+(LIFT if a[1]<OUTLET else 0.),a[1])
		_lantern(p,GREEN,"aqua",3.)
	_sign(Vector3(15.,3.78,-83.),"SCHLEUSE   2",.42,5.45)
	_sign(Vector3(0,LIFT+3.6,-212.),"KÜHLHAUS",.53,6.14)
	_lantern(Vector3(0,LIFT+2.5,-218.),GREEN,"aqua",5.)
	box(Vector3(0,LIFT+4.74,-222.),Vector3(8.7,1.,15.),"rust")
	for z in [-217.,-220.,-223.]:
		pipe(Vector3(0,LIFT+3.85,z),.1,4.1,"cold",1)

func _sign(p:Vector3,message:String,h:float,w:float):
	box(p,Vector3(w,h*2.1,.1),"lead")
	for s in [-1.,1.]:
		var x:float=p.x+s*(w*.5-.16)
		pipe(Vector3(x,(p.y+11.5)*.5,p.z),.036,11.5-p.y,"steel")
		box(p+Vector3(0,s*h,0),Vector3(w,.044,.14),"brass")
	label(p+Vector3.BACK*.064,message,h,Color("ffe7bb"))

func _lantern(p:Vector3,col:Color,mat:String,energy:float):
	pipe(Vector3(p.x,(p.y+11.3)*.5,p.z),.043,11.3-p.y,"rubber")
	pipe(p,.46,.74,mat)
	for s in [-1.,1.]:pipe(p+Vector3.UP*.4*s,.57,.09,"steel")
	for n in 6:
		pipe(p+Vector3(.26,0,0).rotated(Vector3.UP,n*TAU/6.),.028,.77,"steel")
	light(p+Vector3.DOWN*.58,col,energy,9.6)

func _block(p:Vector3,w:float,l:float,index:int):
	var top:=7.4 if index in [3,4,5,6] else 4.7
	box(p+Vector3.UP*(top*.5-1.),Vector3(w,top+2.,l),"wall")
	box(p+Vector3.UP*.39,Vector3(w+.06,1.76,l+.06),"green")
	box(p+Vector3.UP*1.33,Vector3(w+.13,.19,l+.13),"oxide")
	box(p+Vector3.UP*top,Vector3(w+.31,.28,l+.28),"steel")
	var face:=p+Vector3.BACK*(l*.5+.108)
	for s in [-1.,1.]:
		box(face+Vector3(s*(w*.5-.32),2.3,0.),Vector3(.41,5.4,.22),"rubber")
		for j in 4:box(face+Vector3(s*(w*.5-.32),.58+j*.72,.14),Vector3(.38,.28,.05),"brass")
	for j in maxi(1,int(w/5.)):
		var x:=4.86*(j-maxf(1.,floorf(w/5.))*.5+.5)
		pipe(p+Vector3(x,top+1.33,0.),2.55,2.67,"lead")
		for h in [.22,1.8,2.71]:pipe(p+Vector3(x,top+h,0.),2.79,.21,"rust")
		pipe(p+Vector3(x,top+3.98,0.),.86,2.6,"steel")
	if w>=7.:
		var count:=maxi(1,floori(w/7.))
		for j in count:
			var q:=face+Vector3((j-(count-1)*.5)*6.12,2.58,.04)
			pipe(q,3.19,.47,"dark",2)
			batch("ring","rust",q+Vector3.BACK*.26,Vector3(3.49,.89,3.49),Vector3(PI/2,0,0))
			var fan:=group(self,q+Vector3.BACK*.31)
			wheels.append(fan)
			for k in 7:
				var arm:=group(fan,Vector3.ZERO)
				arm.rotation.z=k*TAU/7.
				shape(arm,"b","steel",Vector3(0,.84,0),Vector3(.43,1.15,.087),Vector3(.0,.4,.19))
			pipe(q+Vector3.BACK*.45,.68,.31,"oxide",2)
			for k in 11:
				var x:float=(k-5)*.27
				box(q+Vector3(x,0,.61),Vector3(.045,2.*sqrt(2.3-x*x),.061),"steel")
	if w>=9.:
		var txt:="P  %02d"%(index+1)
		if index==3:txt="SCHLEUSE    →"
		if index==7:txt="←    AUSLAUF"
		if index==8:txt="KÜHLHAUS    →"
		if index==0:txt="←     SCHLEUSE    →"
		if index==2:txt="SCHLEUSE   →"
		box(face+Vector3(0,4.77,.04),Vector3(minf(w-.21,9.),1.16,.22),"lead")
		label(face+Vector3(0,4.77,.17),txt,.58,Color("ffd8a1"))
		light(face+Vector3(0,4.,1.78),AMBER,6.8,12.)
		for s in [-1,1]:
			var q:=face+Vector3((w*.5-1.)*s,2.53,.39)
			pipe(q,.16,1.49,"warm")
			light(q+Vector3.BACK*.34,AMBER,2.6,6.4)

func _low(p:Vector3,w:float):
	pipe(p+Vector3.UP*1.39,.7,w,"oxide",1)
	pipe(p+Vector3.UP*2.,.22,w,"steel",1)
	for i in 10:
		var q:=p+Vector3((i-4.5)*(w/10.),1.39,0.)
		pipe(q,.79,.18,"brass",1)
		if i%3==0:
			pipe(q+Vector3.UP*3.7,.09,7.38,"steel")
			box(q+Vector3(0,.0,.41),Vector3(.33,.096,.06),"dim")
	light(p+Vector3(0,1.8,1.4),AMBER,3.2,9.)

func _gate_hardware(leaf:Node3D,z:float):
	# Removable seal plates, rack guides and two long hydraulic rams.
	var y:=0. if z==INLET else LIFT
	for signum in [-1,1]:
		var d:=float(signum)
		var x:=14.5+4.41*d
		pipe(Vector3(x,9.24,z+.76),.53,5.82,"oxide")
		pipe(Vector3(x,11.67,z+.76),.64,.42,"lead")
		for rod in [-.24,.24]:
			pipe(Vector3(x+rod,9.37,z+.99),.058,4.99,"steel")
		for border in [6.28,6.51,11.62]:
			pipe(Vector3(x,border,z+.76),.611,.11,"brass")
		var ram:=Vector3(4.41*d,1.22,.76)
		shape(leaf,"t","steel",ram+Vector3.UP*2.85,Vector3(.279,5.81,.279))
		shape(leaf,"b","oxide",ram,Vector3(.731,.57,.772))
		shape(leaf,"t","lead",ram+Vector3.BACK*.387,Vector3(.39,.17,.39),Vector3(PI*.5,0,0))
		shape(leaf,"t","brass",ram+Vector3.BACK*.475,Vector3(.241,.057,.241),Vector3(PI*.5,0,0))
		for q in [1.01,2.77]:
			shape(leaf,"b","steel",Vector3(2.42*d,q,.481),Vector3(4.63,.19,.174),Vector3(0,0,d*.369))
		for j in 6:
			var p:=Vector3(2.52*d,1.34+j*1.066,.472)
			shape(leaf,"t","brass",p,Vector3(.097,.084,.097),Vector3(PI*.5,0,0))
		for j in 9:
			box(Vector3(x+d*.738,.65+j*.727,z+.524),Vector3(.214,.379,.114),"stripe")
		box(Vector3(x+d*.738,3.54,z+.4),Vector3(.266,8.52,.194),"lead")
		box(Vector3(x+d*.427,y+3.098,z+.824),Vector3(.271,2.146,.089),"lead")
		pipe(Vector3(x+d*.427,y+3.098,z+.911),.119,2.011,"warm")
		light(Vector3(x+d*.31,y+3.098,z+1.049),AMBER,1.3,4.)
		for j in 7:
			var t:=Vector3(x+d*.427,y+2.191+j*.31,z+.953)
			box(t,Vector3(.238,.037,.103),"steel")
		for j in 8:
			box(Vector3(14.5+d*(.34+.633*j),8.35,z+.632),Vector3(.344,.621,.119),"stripe")
		for b in [-1.,1.]:
			shape(leaf,"t","brass",Vector3(2.031*d,4.87+.411*b,.604),Vector3(.074,.052,.074),Vector3(PI*.5,0,0))
	for top in [4.23,5.49]:
		shape(leaf,"b","oxide",Vector3(.0,top,.566),Vector3(4.47,.089,.092))
	for i in 3:
		var p:=Vector3(11.9+2.6*i,7.77,z+.883)
		box(p,Vector3(1.471,.22,.46),"lead")
		pipe(p+Vector3.DOWN*.162,.133,1.333,"cold",1)
		light(p+Vector3.DOWN*.354,SALT,2.6,6.34)

func _flood_pipes():
	for s in [-1.,1.]:
		var x:float=14.5+5.23*s
		for z in [-93.88,-98.6,-108.84]:
			var p:=Vector3(x,1.147,z)
			var stream:=_spray(3.14,136)
			stream.position=p+Vector3(-s*.71,.0,0.)
			streams.append(stream)
			pipe(p,1.829,.352,"dark",1)
			batch("ring","oxide",p-Vector3.RIGHT*.236*s,Vector3.ONE*1.9,Vector3(0,.0,PI*.5))
			for j in 11:
				var off:=(j-5)*.136
				box(p+Vector3(-s*.302,.0,off),Vector3(.079,2.*sqrt(.56-off*off),.048),"steel")
			for j in 12:
				var a:=TAU*j/12.
				pipe(p+Vector3(-s*.353,.852*sin(a),.852*cos(a)),.067,.048,"brass",1)
			pipe(p+Vector3(-s*.12,5.2,.0),.286,8.52,"green")
			for k in 6:
				pipe(p+Vector3(-s*.12,1.23+k*1.377,.0),.366,.152,"rust")
		for z in [-92.,-106.83]:
			for d in [-.341,.341]:
				pipe(Vector3(x-.247*s,3.52,z+d),.062,8.78,"oxide")
			for j in 27:pipe(Vector3(x-.247*s,.223+j*.279,z),.045,.677,"brass",2)

func _lock():
	_flood_pipes()
	for z in [INLET,OUTLET]:
		var leaf:=group(self,Vector3(14.5,0,z))
		airlock.append(leaf)
		_gate_hardware(leaf,z)
		shape(leaf,"b","green",Vector3(0,3.55,0),Vector3(11.13,8.,.54))
		for i in 12:
			shape(leaf,"b","steel",Vector3(0,i*.68,-.02),Vector3(11.14,.167,.87))
		for i in 5:
			shape(leaf,"b","rust",Vector3((i-2)*2.5,3.6,0),Vector3(.32,8.,.91))
		for i in 22:shape(leaf,"b","brass",Vector3((i-10.5)*.49,.12,.48),Vector3(.23,.66,.062),Vector3(.0,.0,-.55))
		shape(leaf,"b","rubber",Vector3(0,4.87,.49),Vector3(4.4,1.11,.14))
		label(Vector3(0,4.87,.57),"SCHLEUSE   2",.37,SALT,leaf)
		box(Vector3(14.5,10.06,z),Vector3(12.,2.8,1.2),"steel")
	for s in [-1,1]:
		var x:float=14.5+s*5.5
		box(Vector3(x+s*2.,4.,-100.5),Vector3(4.,14.,23.),"wall")
		box(Vector3(x,1.81,-100.5),Vector3(.35,3.71,23.),"green")
		for i in 9:
			var p:=Vector3(x-s*.14,3.33,-90.5-i*2.52)
			pipe(p,.45,10.19,"rubber")
			box(p+Vector3(0,1.56,0),Vector3(.58,.19,.59),"ivory")
		for i in 16:
			box(Vector3(x-s*.26,.48+.4*i,-105.65),Vector3(.087,.132,1.17 if i%2==0 else .63),"ivory")
		for i in 3:
			var p:=Vector3(x-s*.46,5.75,-95.-6.15*i)
			pipe(p,.16,2.1,"cold",2)
			light(p+Vector3(-s*.34,-.16,0),SALT,4.4,9.)
			pipe(p+Vector3.DOWN*4.28,.14,2.1,"warm",2)
			light(p+Vector3(-s*.34,-4.41,0),AMBER,2.7,7.)
	_inspection()
	gate_lamp=shape(self,"t","alarm",Vector3(14.5,8.52,-110.9),Vector3(.18,5.,.18),Vector3(0,0,PI/2))
	beacon=group(self,Vector3(14.5,6.8,-101.))
	pipe(Vector3(14.5,9.21,-101.),.09,4.91,"steel")
	pipe(Vector3(14.5,6.75,-101.),.61,.3,"oxide")
	shape(beacon,"b","alarm",Vector3(0,0,.36),Vector3(.48,.27,.12))
	light(Vector3(0,0,1.47),DANGER,5.3,9.,beacon)

# The intake ward's missing patient, visible through the observation hatch
# only during the rise. The red beacon throws his silhouette across the bars.
func _inspection():
	root=Transform3D(Basis(Vector3.UP,-PI/2),Vector3(19.37,4.52,-104.36))
	box(Vector3.ZERO,Vector3(2.33,2.38,.46),"rust")
	box(Vector3(0,0,.24),Vector3(2.09,2.24,.06),"rubber")
	box(Vector3(0,0,.286),Vector3(1.95,2.01,.04),"dim")
	for s in [-1,1]:
		box(Vector3(1.022*s,0,.61),Vector3(.1,2.18,.79),"steel")
		box(Vector3(0,1.05*s,.61),Vector3(2.15,.12,.79),"steel")
	for i in 7:pipe(Vector3((i-3)*.295,0,.99),.037,2.04,"rust")
	pipe(Vector3(0,-.126,1.019),.044,2.03,"steel",1)
	box(Vector3(0,1.34,.57),Vector3(2.6,.48,.29),"lead")
	label(Vector3(0,1.34,.731),"SCHLEUSENWACHE",.192,Color("d4b992"))
	box(Vector3(0,-1.47,.65),Vector3(2.21,.84,.83),"lead")
	for j in 8:box(Vector3(0,-1.15-.085*j,1.076),Vector3(2.07,.053,.041),"steel",Vector3(-.4,0,0))
	box(Vector3(0,-2.16,.65),Vector3(2.21,.63,.83),"lead")
	root=Transform3D.IDENTITY
	watcher=group(self,Vector3(18.74,3.04,-104.36),-PI/2)
	_guard()
	window_glow=light(Vector3(17.88,5.27,-104.41),AMBER,.0,2.47,self)
	watcher.visible=false

# Cross sections give the slicker, wet faces, boots and oar blades their
# own outlines. Each station is [height, x radius, z radius, z offset].
func _loft(parent:Node3D,mat:String,rows:Array,power:=1.,rough:=0.)->MeshInstance3D:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=24
	for k in rows.size():
		var r:Array=rows[k]
		for i in N:
			var a:=TAU*float(i)/N
			var x:=cos(a)
			var z:=-sin(a)
			var wave:=1.+rough*(sin(a*5.+k*.41)*.53+sin(a*9.-k*.66)*.47)
			mesh.set_uv(Vector2(float(i)/N,r[0]))
			mesh.add_vertex(Vector3(signf(x)*pow(absf(x),power)*r[1]*wave,r[0],signf(z)*pow(absf(z),power)*r[2]*wave+r[3]))
			if k>0:
				var p:=(k-1)*N+i
				var q:=(k-1)*N+(i+1)%N
				for v in [p,p+N,q,q,p+N,q+N]:mesh.add_index(v)
	mesh.generate_normals()
	var part:=MeshInstance3D.new()
	part.mesh=mesh.commit()
	part.material_override=paint[mat]
	parent.add_child(part)
	return part

func _link(parent:Node3D,mat:String,a:Vector3,b:Vector3,d:float)->MeshInstance3D:
	var part:=shape(parent,"t",mat,(a+b)*.5,Vector3(d,a.distance_to(b),d))
	part.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	return part

func _guard():
	# A cinched, torn oilskin. The hands, with split knuckles, brace the bars.
	_loft(watcher,"green",[[.02,.37,.18,-.08],[.64,.317,.166,-.04],[.84,.288,.148,-.045],[.98,.267,.154,-.025],[1.14,.322,.18,0.],[1.29,.356,.169,.0],[1.345,.31,.141,.02],[1.421,.113,.108,.024]],.86,.091)
	_link(watcher,"mold",Vector3(.0,1.3,0.),Vector3(.0,1.67,.02),.17)
	_loft(watcher,"rubber",[[1.31,.177,.142,.03],[1.37,.158,.15,.057],[1.458,.166,.151,.052]],.85,.075)
	_link(watcher,"lead",Vector3(.014,.56,.14),Vector3(-.017,1.346,.178),.029)
	for j in 6:shape(watcher,"t","brass",Vector3(.0,.73+j*.106,.172),Vector3(.023,.011,.023),Vector3(PI*.5,0,0))
	shape(watcher,"b","ivory",Vector3(-.173,1.24,.177),Vector3(.171,.125,.017))
	label(Vector3(-.173,1.24,.188),"17",.088,Color("211d1d"),watcher)
	mask=group(watcher,Vector3(0,1.65,.066))
	_loft(mask,"mold",[[-.244,.018,.022,.091],[-.205,.074,.083,.061],[-.141,.106,.111,.032],[-.081,.127,.144,.012],[-.039,.15,.153,.008],[.056,.152,.173,.0],[.128,.14,.15,-.016],[.185,.101,.118,-.023],[.213,.019,.016,-.024]],.87,.054)
	_loft(mask,"ivory",[[-.191,.031,.023,.174],[-.16,.077,.034,.15],[-.094,.109,.038,.139],[-.051,.142,.041,.135],[.025,.134,.034,.134],[.076,.133,.05,.139],[.111,.108,.048,.118],[.142,.092,.04,.094]],.78,.09)
	_link(mask,"rubber",Vector3(0,-.139,.188),Vector3(0,-.1,.188),.083)
	_link(mask,"dark",Vector3(-.061,-.106,.188),Vector3(.059,-.111,.192),.033)
	for j in 9:
		_link(mask,"brass",Vector3((j-4)*.011,-.096,.207),Vector3((j-4)*.012,-.115-rng.randf()*.014,.204),.0071)
	_link(mask,"mold",Vector3(-.006,.017,.168),Vector3(.0,-.057,.196),.036)
	for s in [-1.,1.]:
		shape(mask,"s","dark",Vector3(.064*s,.009,.169),Vector3(.096,.081,.05))
		shape(mask,"s","eye",Vector3(.064*s,.003,.198),Vector3(.012,.019,.013))
		for i in 12:
			var x:float=s*(.11+i*.0057)
			var start:=Vector3(s*.056,.177,.041)
			var knot:=Vector3(x,.049,.103-rng.randf()*.151)
			var tip:=Vector3(x+s*.03,-.198-rng.randf()*.22,knot.z-.056)
			_link(mask,"dark",start,knot,.028)
			_link(mask,"rubber",knot,tip,.019)
		var upper:=Vector3(.29*s,1.294,.014)
		var low:=Vector3(.478*s,.932,.10)
		var wrist:=Vector3(.449*s,1.397,.253)
		_link(watcher,"green",upper,low,.146)
		_link(watcher,"lead",low,wrist,.131)
		_link(watcher,"rubber",wrist-Vector3.UP*.096,wrist,.147)
		_link(watcher,"mold",wrist,wrist+Vector3.UP*.131,.103)
		var hand:=group(watcher,wrist)
		_loft(hand,"mold",[[.018,.044,.042,.0],[.066,.071,.042,.016],[.139,.077,.04,.031],[.164,.063,.029,.037]],.81,.06)
		for j in 5:
			var offset:float=(float(j)-2.)*.034*s
			var start:=Vector3(offset,.132 if j>0 else .064,.049)
			var joint:=start+Vector3(offset*.38,.077+sin(j*PI*.29)*.047,.031)
			var end:=joint+Vector3(offset*.25,.059,.046)
			_link(hand,"mold",start,joint,.027)
			_link(hand,"ivory",joint,end,.023)
			_link(hand,"dark",end,end+Vector3(0,-.023,.014),.018)

func _fabric(color:Color,damp:float,organic:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://assets/sluice_skin.gdshader")
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("flecks",FIELD)
	mat.set_shader_parameter("damp",damp)
	mat.set_shader_parameter("organic",organic)
	return mat

func _clothing():
	for entry in [["denim","393e3d",.86],["strap","4e4135",.61],["tread","151a1b",.82],["line","9a7951",.87],["chrome","978971",.33]]:
		var cloth:=StandardMaterial3D.new()
		cloth.albedo_color=Color(entry[1])
		cloth.roughness=entry[2]
		if entry[0]=="chrome":cloth.metallic=.61
		if entry[0] in ["denim","strap","line"]:
			paint[entry[0]]=_fabric(Color(entry[1]),.91-entry[2])
		else:paint[entry[0]]=cloth

func _crew(s:float):
	# A bent, booted leg in the footwell. The elbows follow the handle
	# sockets so the sleeves stay attached even with the camera turned.
	var arm:=group(craft,Vector3(.269*s,.652,-.003))
	elbows.append(arm)
	_loft(arm,"denim",[[-.088,.021,.037,-.046],[-.049,.079,.113,-.043],[.013,.105,.133,-.029],[.05,.098,.12,.028],[.072,.106,.114,.061],[.103,.091,.115,.076],[.123,.103,.119,.096],[.158,.096,.114,.136],[.271,.086,.092,.221],[.391,.081,.066,.298]],.91,.083)
	_link(arm,"strap",Vector3(.083*s,.018,.02),Vector3(.0,.097,.097),.021)
	var leg:=group(craft,Vector3(.173*s,0.,-.428),s*.094)
	_loft(leg,"denim",[[.33,.073,.082,-.173],[.372,.081,.104,-.172],[.392,.083,.101,-.162],[.431,.079,.092,-.153],[.46,.096,.107,-.141],[.506,.098,.107,-.108],[.55,.113,.119,-.087],[.618,.097,.116,-.037],[.654,.111,.109,-.017],[.702,.095,.089,.009],[.724,.077,.071,.016],[.741,.021,.015,.022]],.81,.061)
	var thigh:=_loft(leg,"denim",[[-.073,.092,.078,-.01],[.0,.102,.107,.0],[.087,.097,.103,.015],[.12,.111,.107,.019],[.148,.104,.116,.029],[.204,.105,.118,.043],[.305,.131,.126,.05],[.442,.137,.14,.071],[.53,.145,.12,.064]],.77,.061)
	thigh.position=Vector3(0,.622,0.)
	thigh.rotation.x=PI*.5+.32
	var pad:=_loft(leg,"tread",[[.641,.095,.104,.017],[.702,.101,.102,.018],[.724,.089,.092,.018],[.738,.079,.084,.018],[.744,.019,.016,.018]],.662)
	pad.position.y=.008
	for j in 3:
		shape(leg,"b","tread",Vector3(0,.754-.006*j,-.021+j*.041),Vector3(.109,.017,.029),Vector3(.168,0,0))
	for j in 2:
		shape(leg,"b","strap",Vector3(.0,.677-.019*j,.166+.083*j),Vector3(.217,.032,.042),Vector3(.223,0,0))
		shape(leg,"b","chrome",Vector3(.068*s,.698-.019*j,.166+.083*j),Vector3(.029,.011,.036),Vector3(.223,0,0))
	var boot:=group(leg,Vector3(.0,.243,-.207),s*.11)
	_loft(boot,"tread",[[.002,.077,.187,-.055],[.024,.082,.184,-.055],[.046,.082,.181,-.059],[.056,.08,.173,-.061]],.61)
	_loft(boot,"strap",[[.033,.079,.18,-.054],[.067,.083,.18,-.052],[.093,.079,.171,-.051],[.119,.067,.14,-.034],[.141,.064,.112,-.013],[.189,.071,.09,-.002],[.236,.08,.085,.012]],.68,.041)
	for j in 4:
		var v:=Vector3(.045,.127+.019*j,-.141+.017*j)
		for a in [-1,1]:
			var start:=Vector3(a*v.x,v.y,v.z)
			_link(boot,"tread",start,start+Vector3(-a*.09,.016,.005),.0071)
			shape(boot,"t","chrome",start,Vector3(.013,.009,.013))
	_loft(boot,"tread",[[.196,.079,.096,.0],[.209,.083,.091,.0],[.233,.082,.09,.0]],.78)

func _spray(force:float,count:int)->GPUParticles3D:
	var spray:=GPUParticles3D.new()
	add_child(spray)
	spray.emitting=false
	spray.local_coords=false
	spray.amount=count
	spray.lifetime=.55
	spray.visibility_aabb=AABB(Vector3(-3,-2,-3),Vector3(6,5,6))
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proc:=ParticleProcessMaterial.new()
	proc.gravity=Vector3.DOWN*10.
	proc.initial_velocity_min=.81
	proc.initial_velocity_max=force
	proc.spread=68.
	proc.direction=Vector3.UP
	proc.scale_min=.11
	proc.scale_max=1.
	proc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents=Vector3(.12,.011,.22)
	spray.process_material=proc
	var mesh:=SphereMesh.new()
	mesh.radius=.017
	mesh.height=.051
	mesh.radial_segments=5
	mesh.rings=2
	var sheen:=StandardMaterial3D.new()
	sheen.roughness=.122
	sheen.albedo_color=Color("82b9c9")
	sheen.emission_enabled=true
	sheen.emission=Color("456a72")
	mesh.material=sheen
	spray.draw_pass_1=mesh
	return spray

func _oar(s:float):
	splashes.append(_spray(2.27,84))
	var base:=Vector3(.704*s,.623,-.68)
	var socket:=group(craft,base)
	paddles.append(socket)
	for signum in [-1.,1.]:
		var pin:=Vector3(0.,-.083,.062*signum)
		_link(craft,"brass",base+pin,base+pin+Vector3.UP*.127,.026)
		_link(craft,"chrome",base+pin+Vector3.UP*.108,base+pin+Vector3.UP*.131,.046)
	shape(socket,"t","timber",Vector3(.416*s,0,0),Vector3(.046,1.99,.046),Vector3(0,0,PI/2))
	for a in [-.049,.049]:
		shape(socket,"t","brass",Vector3(a*s,0,0),Vector3(.079,.016,.079),Vector3(0,0,PI/2))
	shape(socket,"t","tread",Vector3.ZERO,Vector3(.067,.093,.067),Vector3(.0,.0,PI*.5))
	shape(socket,"t","strap",Vector3(-.442*s,0,0),Vector3(.051,.242,.051),Vector3(.0,.0,PI*.5))
	for i in 12:
		var mat:="chrome" if i in [0,11] else "tread"
		shape(socket,"t",mat,Vector3((-.33-.021*i)*s,0,0),Vector3(.055,.007,.055),Vector3(-.14,0,PI/2))
	for i in 2:
		shape(socket,"t","line",Vector3(s*(.29+.48*i),0,0),Vector3(.053,.081,.053),Vector3(0,0,PI/2))
	var blade:=group(socket)
	blades.append(blade)
	_loft(blade,"oxide",[[.91,.022,.021,.0],[.994,.031,.036,.0],[1.08,.032,.066,.0],[1.182,.028,.081,.0],[1.484,.022,.099,.0],[1.66,.018,.101,.0],[1.697,.013,.082,.0],[1.707,.001,.005,.0]],.71).rotation.z=-s*PI*.5
	shape(blade,"b","ivory",Vector3(1.532*s,0,0),Vector3(.061,.046,.183))
	_link(blade,"chrome",Vector3(1.093*s,.03,.0),Vector3(1.636*s,.017,.0),.014)

func _fittings():
	# Cleats, safety lanyard, instrument binnacle, loose rope and a repair kit.
	for s in [-1.,1.]:
		_link(craft,"steel",Vector3(.701*s,.524,-1.66),Vector3(.276*s,.524,-2.36),.068)
		for j in 10:
			var p:=Vector3(.636*s,.47,.951-.267*j)
			_link(craft,"chrome",p,p+Vector3(.047*s,0.,0.),.026)
		for j in 4:
			var m:=Vector3(.603*s,.375,-.82-.146*j)
			_link(craft,"line",m+Vector3(.081*s,.118,.047),m-Vector3(.064*s,.121,.046),.014)
		for j in 9:
			var angle:=j*TAU/9.
			var p:=Vector3(s*.7+.066*cos(angle),.484,-1.586+.066*sin(angle))
			_link(craft,"chrome",p,p+Vector3.UP*.171,.009)
		shape(craft,"t","lead",Vector3(.7*s,.659,-1.586),Vector3(.145,.021,.145))
		shape(craft,"t","brass",Vector3(.7*s,.49,-1.586),Vector3(.145,.026,.145))
		for y in [.494,.656]:
			_link(craft,"chrome",Vector3(.286*s,y,-1.398),Vector3(.286*s,y,-1.37),.023)
		shape(craft,"b","lead",Vector3(.194*s,.632,-1.348),Vector3(.135,.019,.119),Vector3(-.12,0,0))
		for j in 2:
			_link(craft,"tread",Vector3(.143*s,.515,-1.37),Vector3(.454*s,.236,-1.05-.29*j),.022)
	_link(craft,"steel",Vector3(-.128,.712,-2.325),Vector3(.128,.712,-2.325),.045)
	for j in 7:
		shape(craft,"ring","line",Vector3(.414,.49+j*.017,-1.54),Vector3(.246+.009*sin(j),.158,.23),Vector3(0,.011*j,.054))
	var kit:=group(craft,Vector3(-.404,.338,-1.01),.24)
	shape(kit,"b","green",Vector3.ZERO,Vector3(.269,.179,.394))
	shape(kit,"b","lead",Vector3(0,.099,0),Vector3(.276,.031,.412))
	for a in [-.112,.112]:
		shape(kit,"b","tread",Vector3(.0,.052,a),Vector3(.283,.148,.029))
		shape(kit,"b","brass",Vector3(.061,.128,a),Vector3(.035,.011,.042))
	for j in 5:
		var p:=Vector3(.497,.272,-.92+.113*j)
		shape(craft,"ring","line",p,Vector3(.152,.091,.378),Vector3(.23,.081,.0))
	for s in [-1.,1.]:
		for j in 17:
			shape(craft,"t","tread",Vector3(.546*s,.246,1.04-.159*j),Vector3(.019,.007,.019))

func _launch_boat():
	_clothing()
	craft=group(self)
	_fittings()
	# Riveted skiff with raked bow, pronounced gunwales and two oarlocks.
	shape(craft,"b","hull",Vector3(0,.086,-.24),Vector3(1.34,.21,2.86))
	for j in 17:
		shape(craft,"b","timber",Vector3(0,.217,1.04-.159*j),Vector3(1.28,.057,.15))
	for s in [-1.,1.]:
		shape(craft,"b","green",Vector3(s*.667,.288,-.21),Vector3(.088,.46,2.88),Vector3(0,0,-s*.237))
		shape(craft,"t","steel",Vector3(s*.727,.514,-.25),Vector3(.074,3.06,.074),Vector3(PI/2,0,0))
		for j in 7:
			var v:=Vector3(.604*s,.36,1.01-.427*j)
			shape(craft,"b","steel",v,Vector3(.067,.34,.06),Vector3(0,0,-.324*s))
			shape(craft,"s","brass",v+Vector3(-s*.019,.111,0),Vector3.ONE*.045)
		var prow:=group(craft,Vector3(.486*s,.29,-1.98),s*.521)
		shape(prow,"b","green",Vector3.ZERO,Vector3(.11,.51,.89))
		shape(prow,"t","steel",Vector3(0,.244,0),Vector3(.076,.91,.076),Vector3(PI/2,0,0))
		for j in 4:
			shape(craft,"t","brass",Vector3(.71*s,.53,-1.05-.091*j),Vector3(.096,.064,.096),Vector3(PI/2,0,0))
		shape(craft,"b","lead",Vector3(.704*s,.553,-.68),Vector3(.129,.089,.224))
		_crew(s)
		_oar(s)
	shape(craft,"b","lead",Vector3(0,.29,-2.36),Vector3(.63,.52,.142))
	shape(craft,"b","hull",Vector3(0,.294,1.21),Vector3(1.48,.46,.085))
	for z in [-1.46,.37]:
		shape(craft,"b","timber",Vector3(0,.428,z),Vector3(1.36,.097,.37))
		for s in [-1,1]:shape(craft,"t","lead",Vector3(.53*s,.484,z),Vector3(.056,.026,.056))
	for j in 7:
		shape(craft,"b","timber",Vector3(0,.253,-1.644-j*.092),Vector3(1.27-.115*j,.07,.087))
	shape(craft,"ring","brass",Vector3(0.,.572,-1.387),Vector3(.208,.127,.208),Vector3(PI/2,0.,0.))
	shape(craft,"b","green",Vector3(0,.558,-1.54),Vector3(.635,.243,.24))
	shape(craft,"b","rubber",Vector3(0,.563,-1.537),Vector3(.61,.219,.246))
	shape(craft,"t","brass",Vector3(0,.568,-1.406),Vector3(.199,.016,.199),Vector3(PI/2,0,0))
	shape(craft,"t","dark",Vector3(0,.568,-1.393),Vector3(.18,.015,.18),Vector3(PI/2,0,0))
	for j in 15:
		var a:=1.47-j*.21
		shape(craft,"b","ivory",Vector3(-sin(a)*.075,.568+cos(a)*.075,-1.382),Vector3(.005,.014 if j%2==0 else .008,.006),Vector3(0,0,a))
	for s in [-1,1]:
		shape(craft,"ring","brass",Vector3(s*.191,.57,-1.401),Vector3(.139,.052,.139),Vector3(PI/2,0,0))
		for y in [.49,.631]:
			shape(craft,"t","steel",Vector3(s*.277,y,-1.407),Vector3(.017,.018,.017),Vector3(PI/2,0,0))
	gauge=group(craft,Vector3(0,.568,-1.377))
	shape(gauge,"b","dim",Vector3(0,.026,0),Vector3(.009,.074,.009))
	shape(craft,"t","steel",Vector3(0,.615,-2.33),Vector3(.15,.16,.15))
	for d in [-1,1]:
		shape(craft,"t","tread",Vector3(d*.189,.57,-1.406),Vector3(.122,.032,.122),Vector3(PI/2,0,0))
		var lens:=shape(craft,"t","aqua",Vector3(d*.189,.57,-1.396),Vector3(.079,.026,.079),Vector3(PI/2,0,0))
		if d<0:port_lamp=lens
		else:starboard_lamp=lens
		var red:=shape(craft,"t","rubber",Vector3(.7*d,.569,-1.586),Vector3(.117,.147,.117))
		red_lenses.append(red)
	alarm_lamp=light(Vector3(0,.94,-1.23),DANGER,0.,4.7,craft)
	foam_light=light(Vector3.ZERO,SALT,0.,4.,self)
	_swimmer()

# Dorsal scutes are an uneven silhouette above the wake before the
# rest of the swimmer can be seen. The jaw follows the sound of the oars.
func _swimmer():
	ghost=group(self)
	paint["hide"]=_fabric(Color("21262a"),.684,true)
	paint["gum"]=_fabric(Color("682e25"),.708,true)
	_loft(ghost,"hide",[[-1.28,.074,.061,.089],[-.98,.141,.129,.054],[-.74,.215,.199,.009],[-.39,.286,.259,-.047],[.038,.333,.301,-.075],[.314,.368,.31,-.098],[.57,.344,.281,-.098],[.82,.297,.226,-.09],[1.06,.231,.161,-.068],[1.16,.101,.085,-.055]],.93,.083).rotation.x=PI*.5
	tail=group(ghost,Vector3(0,-.071,-1.02))
	_loft(tail,"hide",[[-1.53,.014,.017,.19],[-1.39,.021,.167,.064],[-1.16,.045,.089,.0],[-.76,.062,.047,.044],[-.29,.109,.081,-.02],[.13,.151,.117,-.033]],.85,.108).rotation.x=PI*.5
	for i in 16:
		var w:=sin((i+1)*PI/17.)
		var b:=group(ghost,Vector3(0,.08+.245*w,-1.09+.13*i))
		b.rotation.x=-.76+.22*w
		var crest:=_loft(b,"hide",[[.0,.068,.122,.0],[.09,.049,.107,.004],[.217,.023,.049,-.016],[.364,.002,.004,-.124]],.87,.14)
		crest.scale.y=.35+.44*w+rng.randf()*.46
		_link(b,"mold",Vector3(.0,.13,-.101),Vector3(.0,.267*crest.scale.y,-.122),.013)
	snout=group(ghost,Vector3(0,.106,.844))
	_loft(snout,"hide",[[.0,.28,.219,.0],[.19,.259,.191,-.067],[.317,.217,.132,-.104],[.417,.17,.086,-.072],[.466,.103,.057,-.045],[.485,.018,.012,-.047]],.79,.1).rotation.x=PI*.5
	jaw=group(snout,Vector3(0,-.123,.013))
	_loft(jaw,"gum",[[.0,.251,.119,.022],[.216,.184,.078,.024],[.409,.163,.052,.026],[.479,.061,.032,.018],[.493,.001,.005,.041]],.74,.088).rotation.x=PI*.5
	# Two offset combs of hooked teeth. A frayed throat membrane spans
	# the dark gap between them as the jaw opens.
	var fang:=CylinderMesh.new()
	fang.top_radius=.025
	fang.bottom_radius=.001
	fang.height=1.
	fang.radial_segments=7
	fang.rings=1
	units["fang"]=fang
	shape(snout,"s","dark",Vector3(.0,.0,.165),Vector3(.362,.28,.112))
	for j in 17:
		var ratio:=(j-8.)/8.
		var z:=.422-.046*ratio*ratio
		var h:=.066+rng.randf_range(.0,.074)
		var upper:=Vector3(.155*ratio,.005,z)
		var lower:=Vector3(.145*ratio,.034,z)
		shape(snout,"fang","ivory" if j%3 else "mold",upper-Vector3.UP*h*.41,Vector3(.381,h,.46),Vector3(.276,.05,ratio*.123))
		shape(jaw,"fang","mold" if j%4 else "ivory",lower+Vector3.UP*h*.311,Vector3(.34,h*.872,.296),Vector3(PI-.34,.0,ratio*.169))
		var p:=Vector3(.14*ratio,.0,.432-.039*ratio*ratio)
		_link(snout,"gum",p,p+Vector3(.004,.048,.003),.028)
		_link(jaw,"gum",p-Vector3.UP*.021,p+Vector3(.006,.039,.001),.024)
	_loft(jaw,"gum",[[.152,.06,.021,-.021],[.231,.082,.041,-.044],[.296,.074,.04,-.048],[.383,.038,.019,-.046],[.411,.012,.014,-.044]],1.,.084).rotation.x=.5*PI
	for d in [-1.,1.]:
		_link(snout,"gum",Vector3(.211*d,.002,.122),Vector3(.151*d,.012,.37),.038)
		for j in 6:
			var at:=Vector3((.192+j*.011)*d,.036,.272-.039*j)
			var mid:=at+Vector3(.073*d,-.16,-.079)
			_link(snout,"mold",at,mid,.012)
			_link(snout,"hide",mid,mid+Vector3(.026*d,-.051-rng.randf()*.132,.018),.009)
		for i in 12:
			var x:float=d*(.204-.006*i)
			var z:=.136+.026*i
			var tooth:=Vector3(x,.002,z)
			_link(snout,"ivory",tooth,tooth+Vector3(-.011*d,-.08-rng.randf()*.064,.019),.023)
			var lower:=Vector3(x,.022,z-.021)
			_link(jaw,"mold",lower,lower+Vector3(-.017*d,.052+rng.randf()*.042,.008),.021)
		var orbit:=Vector3(.173*d,.199,.314)
		shape(snout,"s","dark",orbit,Vector3(.153,.119,.166))
		shape(snout,"s","ivory",orbit+Vector3(.042*d,.021,.045),Vector3(.066,.082,.082))
		shape(snout,"s","eye",orbit+Vector3(.051*d,.04,.083),Vector3(.016,.022,.021))
		for j in 8:
			var p:=Vector3(.264*d,.154,.694-j*.157)
			var q:=p+Vector3(.047*d,.132,-.096)
			_link(ghost,"mold",p,q,.032)
			_link(ghost,"hide",q,q+Vector3(-.138*d,.13,-.082),.045)
		var arm:=group(ghost,Vector3(.29*d,.093,.51))
		flippers.append(arm)
		var elbow:=Vector3(.32*d,.161,-.38)
		var wrist:=Vector3(.466*d,-.046,-.83)
		_link(arm,"hide",Vector3.ZERO,elbow,.139)
		_link(arm,"hide",elbow,wrist,.114)
		for j in 5:
			var start:=wrist+Vector3(d*(j-2.)*.022,.006,0.)
			var end:=start+Vector3(d*(j-2.)*.063,-.079,-.26-.067*sin(j*.91))
			_link(arm,"hide",start,end,.029)

func _swim(t:float,hit:float):
	var strike:=sin(clampf(hit,0.,1.)*PI)
	tail.rotation.y=sin(t*8.9)*.58
	snout.rotation.x=-.13-.61*strike+.061*sin(t*9.1)
	jaw.rotation.x=.112+.109*cos(t*8.44)+strike*.589
	for i in flippers.size():
		flippers[i].rotation.y=(2.*i-1.)*(.46+.263*sin(t*5.7+i*.41))
		flippers[i].rotation.x=.42*sin(t*5.7+i*.41)

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	for w in wheels:
		if player.distance_squared_to(w.position)<2400.:w.rotation.z=.48*t
