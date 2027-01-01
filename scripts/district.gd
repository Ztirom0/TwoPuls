extends "res://scripts/station.gd"

# Shapes below use local coordinates along each six-metre section. Leave the
# central lane clear for the synchronized collision simulation.
var fog_sheet:ShaderMaterial
var open_air:=false
var cranes:=[]

func _palette():
	open_air=deck in [11,12,13,17,18]
	fog_sheet=ShaderMaterial.new()
	fog_sheet.shader=preload("res://assets/vapour.gdshader")
	fog_sheet.set_shader_parameter("flecks",FIELD)
	fog_sheet.set_shader_parameter("density",.31)
	fog_sheet.set_shader_parameter("tint",Color("8ca8b0" if deck in [8,15] else ("df7450" if deck in [12,14] else "485963")))
	for tone in [["patina","1c7876"],["oxide","a84732"],["enamel","d4c896"],["pale","b9dbe5"],["cobalt","275378"]]:
		var mat:ShaderMaterial=paint.steel.duplicate()
		mat.set_shader_parameter("paint",Color(tone[1]))
		paint[tone[0]]=mat
	var incandescent:=ShaderMaterial.new()
	incandescent.shader=preload("res://assets/slag.gdshader")
	incandescent.set_shader_parameter("flecks",FIELD)
	paint["molten"]=incandescent
	var sling:=TorusMesh.new()
	sling.inner_radius=.37
	sling.outer_radius=.5
	sling.rings=18
	sling.ring_segments=6
	units["loop"]=sling
	if open_air:
		env.background_color=Color("486782" if deck!=12 else "943330")
		env.background_energy_multiplier=.47
		env.fog_density=.021
		env.volumetric_fog_density=.017
		env.fog_light_color=Color("46596c" if deck!=12 else "90382b")
		var skyline:=DirectionalLight3D.new()
		add_child(skyline)
		skyline.light_color=Color("90b5d7")
		skyline.light_energy=.45
		skyline.rotation=Vector3(-.69,.67,0)
		skyline.shadow_enabled=true
		skyline.directional_shadow_max_distance=36.
		skyline.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	if deck in [12,14]:
		env.fog_light_color=Color("ab4932")
		dust.process_material.gravity=Vector3(.32,.68,.16)
		dust.amount=1120
		dust.draw_pass_1.material.albedo_color=Color("ffb64f")
		dust.draw_pass_1.material.emission_enabled=true
		dust.draw_pass_1.material.emission=Color("ff6a20")
	elif deck==15:
		env.fog_light_color=Color("729db9")
		env.fog_light_energy=.42
		env.volumetric_fog_density=.064
		dust.draw_pass_1.size=Vector2(.024,.024)
	elif deck==16:
		env.volumetric_fog_density=.056
		env.fog_light_color=Color("144337")
	if deck in [6,17,11]:paint.floor.set_shader_parameter("paint",Color("3c3830"))

func _mist(pos:Vector3,w:float,h:float,angle:=0.):
	var quad:=QuadMesh.new()
	quad.size=Vector2(w,h)
	var sheet:=MeshInstance3D.new()
	sheet.mesh=quad
	sheet.material_override=fog_sheet
	sheet.position=root*pos
	sheet.rotation.y=root.basis.get_euler().y+angle
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end=48.
	add_child(sheet)

func _truss(y:float,w:float):
	for k in [0.,1.24]:
		box(Vector3(0,y+k,0),Vector3(w,.18,.38),"rust")
	var n:=ceili(w/1.26)
	for i in n:
		box(Vector3(-w*.5+(float(i)+.5)*w/n,y+.62,0),Vector3(1.84,.103,.18),"steel",Vector3(0,0,.78 if i%2 else -.78))

func _tower(i:int,s:int):
	var x:float=s*(16.+rng.randf_range(0.,6.))
	var h:=rng.randf_range(13.,31.)
	var r:=rng.randf_range(1.24,2.7)
	pipe(Vector3(x,h*.5-6.,0),r,h+12.,"rust")
	for j in 6:
		pipe(Vector3(x,(h*.5-6.)+j*2.,0),r+.15,.14,"steel")
	pipe(Vector3(x,h-.41,0),r+.26,.85,"oxide")
	pipe(Vector3(x,h+.11,0),.32,.42,"molten" if i%2 else "warm")
	_mist(Vector3(x,h+1.5,0),r*4.,6.)
	var z:float=4.2
	var base:=h*.41
	for dx in [-3.78,3.78]:
		for dz in [-3.33,3.33]:
			pipe(Vector3(x+dx,(base-23.)*.5,z+dz),.69,base+5.23,"steel")
		box(Vector3(x+dx,base-10.23,z),Vector3(.91,.61,7.85),"rust")
	box(Vector3(x,base-5.,z),Vector3(9.,10.4,8.),"wall")
	for k in 6:
		for j in 3:
			box(Vector3(x-4.58*s,base-j*1.72-.8,z+(k-2.5)*1.21),Vector3(.11,.82,.92),"dim" if rng.randf()<.29 else "rubber")

func _gantry(i:int,y:float):
	# A traveling trolley, articulated cable and claw. The lower limit stays
	# above head height, even at the bottom of the winch's cycle.
	box(Vector3(0,y,-.55),Vector3(17.,.25,.25),"steel")
	var crane:=group(self,root.origin,root.basis.get_euler().y)
	var carriage:=group(crane,Vector3(0,y-.29,-.23))
	shape(carriage,"b","oxide",Vector3.ZERO,Vector3(1.47,.45,1.22))
	shape(carriage,"b","stripe",Vector3(0,-.139,.63),Vector3(1.44,.152,.073))
	var hook:=group(carriage,Vector3(0,-.26,0))
	for side in [-1,1]:
		shape(carriage,"t","steel",Vector3(.456*side,.244,.43),Vector3(.383,.28,.383),Vector3(PI/2,0,0))
		shape(hook,"t","rust",Vector3(.127*side,-.93,0),Vector3(.063,1.86,.063))
	var pulley:=group(carriage)
	shape(pulley,"t","brass",Vector3.ZERO,Vector3(.62,.42,.62),Vector3(PI/2,0,0))
	shape(pulley,"t","steel",Vector3.ZERO,Vector3(.31,.47,.31),Vector3(PI/2,0,0))
	shape(pulley,"b","oxide",Vector3(0,-.31,0),Vector3(.29,.49,.25))
	shape(pulley,"loop","rust",Vector3(0,-.693,0),Vector3.ONE*.642,Vector3(PI/2,0,0))
	shape(pulley,"t","warm",Vector3(0,.27,0),Vector3(.13,.21,.13))
	light(Vector3(0,-.27,.39),WARM,1.24,2.4,pulley)
	cranes.append([crane,carriage,hook,pulley,float(i)])

func animate(t:float,player:Vector3,threat:float):
	super.animate(t,player,threat)
	for group_data in cranes:
		var frame:Node3D=group_data[0]
		frame.visible=absf(frame.position.z-player.z)<44.
		if not frame.visible:continue
		var clock:float=t+group_data[4]
		var carriage:Node3D=group_data[1]
		var cable:Node3D=group_data[2]
		var pulley:Node3D=group_data[3]
		carriage.position.x=4.5*sin(clock*.57)
		var length:=1.52+.58*sin(.86*clock)
		cable.rotation.z=.126*sin(clock*.57-.45)+.03*sin(clock*2.)
		cable.scale.y=length/1.86
		pulley.position=cable.transform*Vector3(0,-1.86,0)
		pulley.rotation.z=cable.rotation.z
		pulley.rotation.y=.56*sin(clock*1.05)

func _span(i:int,dist:float):
	if i%4==0:
		_truss(7.21,21.)
		if deck==12:_gantry(i,7.21)
	for s in [-1,1]:
		var x:float=s*7.93
		if i%4==0:
			for z in [-.79,.79]:
				box(Vector3(x,1.,z),Vector3(.51,31.,.46),"rust")
				box(Vector3(x,4.92,z),Vector3(.52,3.8,.47),"stripe")
			for j in 12:
				box(Vector3(x,float(j)*1.58-10.,0),Vector3(.19,2.28,.19),"steel",Vector3(.78 if j%2 else -.78,0,0))
		if i%5==1:_tower(i,s)
		if deck==12:
			box(Vector3(x,-6.8,0),Vector3(8.7,.45,dist+1.1),"rust")
			box(Vector3(x,-6.5,0),Vector3(2.5,.18,dist+1.1),"molten")
			if i%2==0:
				light(Vector3(x,-4.,0),Color("ff530d"),8.2,15.)
				_mist(Vector3(x,-3.6,0),12.,9.)
			pipe(Vector3(s*5.96,9.,0),.24,dist+2.7,"rust",2)
			if i%4==0:
				box(Vector3(s*6.92,8.95,0),Vector3(2.62,.38,.45),"steel")
			if i%3==0:
				pipe(Vector3(s*5.96,6.1,0),.094,6.2,"steel")
				pipe(Vector3(s*5.96,3.12,0),.52,.38,"warm")
				light(Vector3(s*5.71,2.8,0),WARM,4.,9.)
		else:
			var xx:float=s*1.89
			for y in [.21,.94]:
				pipe(Vector3(xx,y,0),.081,dist+.57,"steel",2)
			box(Vector3(xx,.54,1.98),Vector3(.1,1.19,.1),"rust")
			if i%2==0:
				box(Vector3(xx,.95,1.98),Vector3(.15,.16,.17),"dim")
			if i%4==0:
				pipe(Vector3(xx,3.41,0),.21,7.43,"steel")
				box(Vector3(xx*.73,5.83,0),Vector3(1.61,.14,.62),"steel")
				box(Vector3(xx*.73,5.76,0),Vector3(1.49,.08,.51),"cold")
				light(Vector3(xx*.73,5.36,0),COLD,5.,9.)
			if i%3==1:
				box(Vector3(s*11.,-2.,0),Vector3(2.3,.57,19.),"steel")
				for k in 4:pipe(Vector3(s*(10.3+.44*k),-1.42,0),.42,19.,"rust",2)
			pipe(Vector3(.56*s,6.64,0),.051,dist+.61,"rubber",2)

func _reservoir(i:int,dist:float):
	if i%5==0:
		_truss(4.79,18.)
		_mist(Vector3(0,.64,1.),13.,2.34)
	for s in [-1,1]:
		var x:float=s*7.84
		box(Vector3(x,-1.23,0),Vector3(1.73,6.5,dist+2.),"wall",Vector3(0,0,-s*.29))
		for y in [2.28,3.03]:
			pipe(Vector3(x,y,0),.08,dist+1.26,"steel",2)
		if i%5==0:
			box(Vector3(5.96*s,1.41,0),Vector3(1.15,7.08,1.49),"wall")
			for j in 6:box(Vector3(5.96*s,4.3-j*.67,.79),Vector3(1.02,.16,.074),"patina")
		if i%4==0:_tower(i,s)
		if (i+s)%3==0:
			pipe(Vector3(6.6*s,.87,0),2.52,4.7,"patina",1)
			pipe(Vector3(4.22*s,.87,0),2.87,.41,"steel",1)
			pipe(Vector3(3.99*s,.87,0),2.31,.064,"dark",1)
			for k in 6:
				pipe(Vector3(3.92*s,.04+.34*k,0),.084,1.99,"steel",2)
			pipe(Vector3(4.76*s,2.39,0),.26,.5,"safe")
			light(Vector3(4.61*s,2.66,0),SAFE,2.7,7.)
		for j in 3:
			var p:=Vector3(s*rng.randf_range(3.48,5.79),-.15,rng.randf_range(-2.87,2.87))
			pipe(p,.21,.53,"rust")
			pipe(p+Vector3.UP*.13,.215,.064,"dim")

func _containers(i:int,dist:float):
	for s in [-1,1]:
		var height:int=1+int(abs(sin(i*.37+float(s)))*3.)
		var x:float=s*6.1
		for j in height:
			var p:=Vector3(x+sin(i*4.3+j)*.23,1.36+j*2.72,0)
			var mat:String=["oxide","patina","cobalt","rust"][posmod(i*7+s+j,4)]
			box(p,Vector3(2.87,2.63,dist+.08),mat)
			for a in 15:
				box(p+Vector3(-s*1.44,0,(a-7)*dist/15.),Vector3(.144,2.39,.12),mat)
			for y in [-1.22,1.22]:
				box(p+Vector3(-s*1.52,y,0),Vector3(.08,.091,dist+.16),"steel")
			for z in [-2.4,2.4]:
				box(p+Vector3(-s*1.49,1.13,z),Vector3(.11,.25,.29),"enamel")
		if i%3==1:
			pipe(Vector3(s*4.1,2.1,0),.1,4.21,"rust")
			box(Vector3(s*4.06,4.23,0),Vector3(.65,.23,.47),"warm")
			light(Vector3(s*3.79,4.,0),WARM,4.18,8.)
	if i%6==0:
		_truss(7.,17.)
		_gantry(i,7.)
		box(Vector3(0,8.35,0),Vector3(24.,.25,4.),"oxide")
		box(Vector3(0,6.87,0),Vector3(2.4,.09,.19),"cold")
		light(Vector3(0,6.11,0),COLD,6.,12.)
		_mist(Vector3(0,.53,1.),10.,2.1)

func _tunnel(i:int,dist:float):
	var pressure:=deck==16
	var radius:=5.4 if pressure else 5.12
	var depth:=1.4 if pressure else .76
	for j in 17:
		var a:float=(float(j)-8.)*.206
		var axis:=Vector3(sin(a),cos(a),0)
		var rot:=Vector3(0,0,-a)
		var mat:String="patina" if pressure else "wall"
		box(Vector3.UP*depth+axis*radius,Vector3(radius*.226,.54,dist+1.97),mat,rot)
		box(Vector3.UP*depth+axis*(radius-.31),Vector3(radius*.23,.29,.35),"steel",rot)
		if pressure and j%2==0:
			pipe(Vector3.UP*depth+axis*(radius-.62),.44,dist+1.88,"steel",2)
		if not pressure and j%3==0:
			pipe(Vector3.UP*depth+axis*(radius-.61),.106,dist+.91,"rust",2)
	for s in [-1,1]:
		box(Vector3(5.*s,-1.85,0),Vector3(.81,5.64,dist+1.7),"wall")
		if pressure:
			for k in 6:
				pipe(Vector3(s*3.79,-1.44+k*.43,0),.079,dist+1.58,"patina",2)
			if i%2==0:
				pipe(Vector3(s*3.66,-.48,0),.122,1.48,"safe")
				light(Vector3(s*3.45,-.66,0),Color("49cf9e"),2.4,6.)
		else:
			pipe(Vector3(s*3.2,.37,0),.71,dist+1.4,"steel",2)
			pipe(Vector3(s*3.2,.37,0),.89,.23,"rust",2)
			if i%3==0:
				box(Vector3(3.96*s,1.8,0),Vector3(.31,.62,.34),"warm")
				var l:=light(Vector3(3.4*s,1.8,0),WARM,4.4,8.2)
				flickers.append([l,4.4,i*1.77])
	if not pressure and i%4==0:_mist(Vector3(0,.84,0),10.,2.8)
	if pressure and i%4==0:
		for k in 13:
			pipe(Vector3(2.83*sin(i),4.47-k*.26,0),.184,.29,"rust",0 if k%2 else 1)

func _frozen(i:int,dist:float):
	for s in [-1,1]:
		box(Vector3(5.96*s,2.1,0),Vector3(.7,11.38,dist+1.81),"wall")
		for j in 4:
			var p:=Vector3(s*(4.88+.42*sin(float(i+j))),.79,j*1.66-2.67)
			var k:=rng.randf_range(.72,1.89)
			var basis:=Vector3(.09*sin(j*4.),i*.34,s*.14)
			batch("s","pale",p,Vector3(1.31,4.88*k,2.48),basis)
			pipe(p+Vector3.UP*3.19,.25,3.54,"pale")
			for b in 4:
				var tip:=p+Vector3(-s*.41,3.16,float(b)*.36-.9)
				pipe(tip,.091,rng.randf_range(.97,2.8),"pale")
		box(Vector3(3.76*s,.08,0),Vector3(.95,.3,dist+1.27),"pale")
		pipe(Vector3(3.44*s,.32,0),.061,dist+1.1,"cold",2)
		if i%3==0:
			light(Vector3(3.18*s,.77,0),Color("66bbff"),3.12,8.)
			if (i+s)%2==0:_mist(Vector3(1.29*s,.7,0),12.,3.)
	box(Vector3(0,4.9,0),Vector3(13.,.37,dist+1.39),"wall")
	for j in 7:pipe(Vector3(j*.76-2.28,4.43,0),.38,dist+1.47,"pale",2)
	if i%4==0:
		_truss(3.54,11.)
		box(Vector3(0,3.53,0),Vector3(1.28,.062,.27),"cold")
		light(Vector3(0,3.27,0),COLD,2.8,6.6)

func _smelter(i:int,dist:float):
	for s in [-1,1]:
		box(Vector3(8.43*s,3.,0),Vector3(.83,14.,dist+2.),"rust")
		box(Vector3(s*5.87,-.08,0),Vector3(3.84,.184,dist+1.91),"molten")
		pipe(Vector3(s*3.92,.17,0),.31,dist+.93,"steel",2)
		if i%2==0:
			light(Vector3(s*5.,.97,0),Color("ff4f0e"),7.,10.)
			_mist(Vector3(s*4.85,1.42,0),5.41,4.,s*.9)
		for y in [4.1,5.4,6.7]:
			pipe(Vector3(s*6.66,y,0),1.16,dist+2.,"rubber",2)
		if (i+s)%3==0:
			pipe(Vector3(s*5.35,3.52,0),2.88,2.6,"steel")
			for h in [2.41,3.98,4.52]:
				pipe(Vector3(s*5.35,h,0),3.,.17,"rust")
			for k in 10:
				var a:float=k*TAU*.1
				pipe(Vector3(s*5.35+cos(a)*1.44,3.44,sin(a)*1.44),.111,2.14,"steel")
			pipe(Vector3(s*5.35,2.14,0),2.45,.21,"molten")
			pipe(Vector3(s*5.35,1.13,0),.53,2.2,"molten")
		pipe(Vector3(4.21*s,4.,2.),.38,9.23,"rust")
	if i%3==0:
		_truss(5.8,14.)
		for x in [-2.4,2.4]:pipe(Vector3(x,5.2,0),.08,1.3,"steel")
		pipe(Vector3(0,4.43,0),.21,4.8,"cold",1)
		light(Vector3(0,4.14,0),Color("89cff7"),3.1,9.)

func _rail_bed(dist:float):
	for side in [-.83,.83]:
		box(Vector3(side,.15,0),Vector3(.145,.19,dist+.22),"steel")
	for j in 6:box(Vector3(0,.026,(j-2.5)*dist/6.),Vector3(2.6,.144,.28),"rust")

func _special(i:int,dist:float)->bool:
	match deck:
		10,16:
			if deck==10:_rail_bed(dist)
			_tunnel(i,dist)
		12,18:
			if deck==18:
				box(Vector3(0,-.23,0),Vector3(4.17,.45,dist+.88),"steel")
				_rail_bed(dist)
			_span(i,dist)
		13:_reservoir(i,dist)
		14:_smelter(i,dist)
		15:_frozen(i,dist)
		17:_containers(i,dist)
		_:return false
	return true
