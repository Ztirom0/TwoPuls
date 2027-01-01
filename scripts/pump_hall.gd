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
		for i in 15:
			box(Vector3(4.64*s,.38,5.7-i*.59),Vector3(4.8,.24,.575),"timber")
		for i in 4:
			var p:=Vector3(2.45*s,.4,5.4-i*2.7)
			pipe(p,.27,2.56,"rust")
			for j in 5:pipe(p+Vector3.UP*(.33+j*.059),.36,.055,"brass")
			pipe(p+Vector3.UP*1.21,.34,.084,"dim")
		batch("ring","oxide",Vector3(3.12*s,.6,1.),Vector3(1.,.51,1.))
		_lantern(Vector3(4.*s,2.32,-2.),AMBER,"torch",5.)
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

func _lock():
	for z in [INLET,OUTLET]:
		var leaf:=group(self,Vector3(14.5,0,z))
		airlock.append(leaf)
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
	box(Vector3(0,-1.47,.65),Vector3(2.21,.84,.83),"rubber")
	box(Vector3(0,-2.16,.65),Vector3(2.21,.63,.83),"lead")
	root=Transform3D.IDENTITY
	watcher=group(self,Vector3(18.74,3.04,-104.36),-PI/2)
	shape(watcher,"s","rubber",Vector3(0,.84,0),Vector3(.57,1.06,.312))
	shape(watcher,"s","lead",Vector3(0,1.275,0),Vector3(.73,.41,.329))
	shape(watcher,"t","dark",Vector3(0,1.49,0),Vector3(.17,.33,.17))
	mask=group(watcher,Vector3(0,1.65,.022))
	shape(mask,"s","rubber",Vector3(0,0,0),Vector3(.31,.433,.32))
	shape(mask,"s","dark",Vector3(0,-.102,.098),Vector3(.244,.232,.158))
	shape(watcher,"b","ivory",Vector3(-.173,1.24,.163),Vector3(.172,.127,.017))
	label(Vector3(-.173,1.24,.174),"17",.088,Color("211d1d"),watcher)
	for s in [-1.,1.]:
		shape(mask,"s","dark",Vector3(.065*s,.01,.14),Vector3(.082,.069,.056))
		shape(mask,"s","eye",Vector3(.065*s,.01,.17),Vector3.ONE*.013)
		shape(watcher,"s","lead",Vector3(.372*s,1.155,.0),Vector3(.16,.56,.14),Vector3(.06,0,s*.36))
		shape(watcher,"s","rubber",Vector3(.452*s,1.21,.122),Vector3(.135,.581,.13),Vector3(.39,0,-s*.12))
		shape(watcher,"s","dark",Vector3(.442*s,1.489,.232),Vector3(.147,.189,.078))
		for k in 5:
			shape(watcher,"t","dark",Vector3((.361+.038*k)*s,1.589+.036*sin(k*.86),.25),Vector3(.026,.184,.025),Vector3(0,0,s*(2-k)*.147))
	window_glow=light(Vector3(17.88,5.27,-104.41),AMBER,.0,2.47,self)
	watcher.visible=false

func _launch_boat():
	craft=group(self)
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
		var arm:=group(craft,Vector3(.269*s,.652,-.003))
		elbows.append(arm)
		shape(arm,"s","hull",Vector3(0,.069,.056),Vector3(.192,.309,.242),Vector3(.64,0,0))
		shape(arm,"s","cloth",Vector3(-s*.041,.193,.117),Vector3(.195,.37,.242),Vector3(.54,0,0))
		shape(craft,"s","rubber",Vector3(.167*s,.383,-.68),Vector3(.192,.217,.364))
		shape(craft,"s","hull",Vector3(.154*s,.495,-.503),Vector3(.209,.249,.387),Vector3(.51,0,0))
		shape(craft,"s","hull",Vector3(.154*s,.547,-.215),Vector3(.24,.225,.533),Vector3(-.25,0,0))
		shape(craft,"s","rubber",Vector3(.156*s,.62,-.427),Vector3(.161,.083,.192))
		var socket:=group(craft,Vector3(.704*s,.623,-.68))
		paddles.append(socket)
		shape(socket,"t","brass",Vector3.ZERO,Vector3(.097,.082,.097),Vector3(0,0,PI/2))
		shape(socket,"t","timber",Vector3(.4*s,0,0),Vector3(.047,1.86,.047),Vector3(0,0,PI/2))
		shape(socket,"t","rubber",Vector3(-.431*s,0,0),Vector3(.053,.21,.053),Vector3(0,0,PI/2))
		for i in 4:shape(socket,"t","lead",Vector3((-.37-.043*i)*s,0,0),Vector3(.057,.009,.057),Vector3(0,0,PI/2))
		shape(socket,"b","oxide",Vector3(1.31*s,0,0),Vector3(.69,.053,.17))
		shape(socket,"b","ivory",Vector3(1.53*s,0,0),Vector3(.089,.057,.18))
	shape(craft,"b","lead",Vector3(0,.29,-2.36),Vector3(.63,.52,.142))
	shape(craft,"b","hull",Vector3(0,.294,1.21),Vector3(1.48,.46,.085))
	for z in [-1.46,.37]:
		shape(craft,"b","timber",Vector3(0,.428,z),Vector3(1.36,.097,.37))
		for s in [-1,1]:shape(craft,"t","lead",Vector3(.53*s,.484,z),Vector3(.056,.026,.056))
	for j in 4:shape(craft,"ring","brass",Vector3(.421,.492+j*.024,-1.536),Vector3(.244,.138,.239))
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
		var lens:=shape(craft,"s","aqua",Vector3(d*.189,.57,-1.408),Vector3(.093,.093,.05))
		if d<0:port_lamp=lens
		else:starboard_lamp=lens
		var red:=shape(craft,"t","rubber",Vector3(.7*d,.569,-1.586),Vector3(.117,.147,.117))
		red_lenses.append(red)
	alarm_lamp=light(Vector3(0,.94,-1.23),DANGER,0.,4.7,craft)
	foam_light=light(Vector3.ZERO,SALT,0.,4.,self)
	# A shadow and dorsal ridges breaching the surface before a strike.
	ghost=group(self)
	shape(ghost,"s","dark",Vector3.ZERO,Vector3(.74,.37,2.61))
	for i in 12:
		var y:=sin(PI*(i+1)/13.)
		shape(ghost,"s","rubber",Vector3(0,.14*y,-1.04+i*.166),Vector3(.36*y,.43*y,.13),Vector3(-.68,0,0))

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	for w in wheels:
		if player.distance_squared_to(w.position)<2400.:w.rotation.z=.48*t
