extends RefCounted

# Small indexed meshes shared between all occurrences of a prop. The profile's
# local front is +Z. Position, shade and material class are per-vertex.
static var _cache:Dictionary={}
var _verts:=PackedVector3Array()
var _faces:=PackedInt32Array()
var _tints:=PackedColorArray()

const STEEL=Color(.47,.46,.39,1)
const BRASS=Color(.71,.512,.258,1)
const TAR=Color(.143,.132,.107,.63)
const SEAM=Color(.239,.18,.114,.19)
const LABEL=Color(.79,.74,.57,.15)
const OXIDE=Color(.36,.082,.046,.64)

static func mesh(key:String)->ArrayMesh:
	if not _cache.has(key):
		var tool=new()
		tool.call("_"+key.rstrip("0123456789"),key.to_int())
		_cache[key]=tool._finish()
	return _cache[key]

func _finish()->ArrayMesh:
	var normals:=PackedVector3Array()
	normals.resize(_verts.size())
	for i in range(0,_faces.size(),3):
		var a:=_faces[i]
		var b:=_faces[i+1]
		var c:=_faces[i+2]
		var n:=(_verts[c]-_verts[a]).cross(_verts[b]-_verts[a]).normalized()
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	for i in normals.size():normals[i]=normals[i].normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=_tints
	arrays[Mesh.ARRAY_INDEX]=_faces
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

func _vertex(p:Vector3,c:Color):
	_verts.append(p)
	_tints.append(c)

func _bridge(a:int,b:int,n:int):
	for j in n:
		var k:=(j+1)%n
		_faces.append_array([a+j,b+j,a+k,a+k,b+j,b+k])

func _cap(start:int,count:int,top:bool):
	var center:=Vector3.ZERO
	var index:=_verts.size()
	for j in count:
		center+=_verts[start+j]
		_vertex(_verts[start+j],_tints[start+j])
	_vertex(center/count,_tints[start])
	for j in count:
		var next:=index+(j+1)%count
		if top:_faces.append_array([index+j,index+count,next])
		else:_faces.append_array([index+j,next,index+count])

# Horizontal cross sections [height, x, z, half-width, half-depth,
# pleat depth, bias on the hem, local contact shadow].
func _loft(rows:Array,color:Color,n:=18,phase:=0.,squareness:=1.,caps:=true):
	var start:=_verts.size()
	for i in rows.size():
		var r:Array=rows[i]
		var wrinkles:float=r[5] if r.size()>5 else 0.
		var bias:float=r[6] if r.size()>6 else 0.
		var shade:float=r[7] if r.size()>7 else 1.
		for j in n:
			var a:=j*TAU/n
			var x:=sin(a)
			var z:=cos(a)
			var u:float=a+.043*cos(4.7*r[0]+phase)
			var f:float=.62*sin(8.*u+phase)+.36*cos(13.*u+r[0])+.25*sin(5.*u+4.1*r[0])
			var w:=1.+wrinkles*f
			var p:=Vector3(r[1]+signf(x)*pow(absf(x),squareness)*r[3]*w,r[0]+bias*(x+.28*sin(3.*u)),r[2]+signf(z)*pow(absf(z),squareness)*r[4]*w)
			var c:=color*(shade*(1.+wrinkles*f*2.2))
			c.a=color.a
			_vertex(p,c)
		if i:_bridge(start+(i-1)*n,start+i*n,n)
	if caps:
		_cap(start,n,false)
		_cap(start+(rows.size()-1)*n,n,true)

# Sweep a tube of variable radius. Carry its frame between bends so a sharply
# turned wrist, cable or iron hook doesn't twist at the world vertical.
func _curve(path:Array,radii:Array,color:Color,n:=8,closed:=false):
	var start:=_verts.size()
	var count:=path.size()
	var axis:=Vector3.BACK
	for i in count:
		var a:Vector3=path[(i+count-1)%count] if closed else path[maxi(i-1,0)]
		var b:Vector3=path[(i+1)%count] if closed else path[mini(i+1,count-1)]
		var dir:=(b-a).normalized()
		if absf(axis.dot(dir))>.96:axis=Vector3.RIGHT if absf(dir.x)<.8 else Vector3.UP
		var lateral:=dir.cross(axis).normalized()
		axis=lateral.cross(dir)
		for j in n:
			var t:=TAU*j/n
			_vertex(path[i]+(lateral*sin(t)+axis*cos(t))*radii[mini(i,radii.size()-1)],color)
		if i:_bridge(start+(i-1)*n,start+i*n,n)
	if closed:_bridge(start+(count-1)*n,start,n)
	else:
		_cap(start,n,false)
		_cap(start+(count-1)*n,n,true)

func _link(c:Vector3,width:float,height:float,r:float,hue:Color,side:=false):
	var path:=[]
	for i in 12:
		var t:=TAU*i/12.
		var h:=cos(t)
		var d:=sin(t)*width
		path.append(c+Vector3(0 if side else d,height*signf(h)*sqrt(absf(h)),d if side else 0))
	_curve(path,[r],hue,6,true)

func _ticket(point:Vector3):
	_link(point,.016,.026,.004,BRASS)
	var p:=point-Vector3.UP*.096
	_loft([[p.y-.081,p.x-.018,p.z+.013,.056,.003],[p.y+.053,p.x+.012,p.z,.056,.003],[p.y+.079,p.x+.015,p.z,.021,.003]],LABEL,8,0.,.135)
	for i in 6:
		var c:=p+Vector3(-.013+.003*i,-.063+.015*i,.02-.0019*i)
		_curve([c-Vector3(.034,.007,0),c+Vector3(.032 if i%2 else .013,.005,0)],[.0019 if i!=4 else .005],TAR,4)

func _chain(count:int):
	# A length of chain remains one mesh, even under a high crane track.
	for i in count:
		_link(Vector3(0,-.037-.054*i,0),.022,.038,.0076,STEEL,i%2==1)

# Compression bands sit in narrower sewn grooves of the shroud. Stagger the
# weave and the seams between profiles while keeping attachment points fixed.
func _parcel(variant:int):
	var material:Color=[Color(.69,.653,.526,.1),Color(.36,.449,.409,.15),Color(.54,.42,.33,.13)][variant]
	var phase:=variant*2.13
	var layout:=[
		[-2.15,.027,.088,.084,.085,.11,.015,.43],
		[-2.111,.014,.101,.132,.127,.068,.018,.56],
		[-2.05,.006,.094,.178,.164,.079,.023],
		[-1.972,.013,.047,.171,.16,.089,.024],
		[-1.931,.017,.041,.148,.142,.024,.021,.58],
		[-1.875,.017,.041,.148,.142,.024,.021,.62],
		[-1.83,.012,.038,.166,.146,.1,.014],
		[-1.658,-.008,-.001,.183,.156,.132,-.016],
		[-1.559,-.013,.002,.211,.165,.075,-.02],
		[-1.471,-.012,-.009,.189,.144,.087,-.031,.54],
		[-1.408,-.012,-.009,.189,.144,.048,-.031,.55],
		[-1.369,-.005,-.004,.223,.171,.069,-.028],
		[-1.19,.019,.012,.248,.18,.089,.026],
		[-1.103,.016,.021,.263,.19,.075,.035],
		[-1.024,.018,.023,.228,.177,.024,.032,.57],
		[-.961,.018,.023,.228,.177,.024,.032,.58],
		[-.925,.013,.015,.252,.189,.09,.019],
		[-.838,.006,.011,.26,.191,.076,.008],
		[-.714,-.011,.021,.305,.204,.059,-.023],
		[-.653,-.018,.027,.316,.212,.059,-.027],
		[-.612,-.021,.029,.298,.188,.021,-.028,.53],
		[-.553,-.021,.029,.298,.188,.019,-.028,.53],
		[-.497,-.019,.034,.331,.197,.056,-.037],
		[-.427,-.006,.025,.303,.177,.081,-.029],
		[-.359,.029,.027,.21,.156,.082,-.015,.82],
		[-.32,.044,.047,.132,.137,.064,-.027,.61],
		[-.24,.058,.075,.149,.153,.065,-.028],
		[-.162,.054,.047,.143,.156,.078,-.027],
		[-.108,.033,.031,.127,.134,.061,-.017],
		[-.054,.013,.017,.089,.079,.129,.007],
		[-.035,.005,.01,.054,.052,.059,.009,.52],
		[.018,0,0,.041,.042,.034,0,.58],
		[.071,.009,-.005,.065,.044,.22,.025]]
	_loft(layout,material,36,phase,.86)
	var seam:=[]
	for r in layout:
		var a:float=.042*sin(r[0]*9.)+.077*variant-.033
		seam.append(Vector3(r[1]+a*r[3],r[0]+r[6]*a,r[2]+r[4]*(1.+r[5]*.67)+.002))
	_curve(seam,[.0068],SEAM,6)
	for i in [4,9,14,20,30]:
		var r:Array=layout[i]
		var rows:=[]
		for h in [0.,.12,.88,1.]:
			var pad:=.011 if h==0. or h==1. else .017
			rows.append([lerpf(r[0],layout[i+1][0],h),r[1],r[2],r[3]+pad,r[4]+pad,0.,r[6]])
		_loft(rows,OXIDE if (variant+i)%3==0 else TAR,24,phase,.86,false)
		var p:=Vector3(r[1]-.029,.5*(r[0]+layout[i+1][0]),r[2]+r[4]+.019)
		_link(p,.038,.032,.005,BRASS)
		_curve([p+Vector3(-.023,0,.002),p+Vector3(.038,0,.005)],[.0046],STEEL,6)
	_ticket(Vector3(-.04,-.602,.263))
	_link(Vector3(0,.028,0),.045,.066,.013,STEEL)

# The watcher is a patient in a torn canvas smock. The neck and cowl can
# pivot independently while the two hands stay planted on the windowsill.
const FLESH=Color(.213,.179,.147,.39)
const SHADE=Color(.066,.052,.044,.56)
const SACK=Color(.191,.183,.141,.15)
const SMOCK=Color(.133,.158,.147,.13)

func _cowl(_variant:int):
	_loft([[-.09,0,0,.074,.063],[.036,-.006,.011,.061,.071,.047],
		[.119,-.002,.028,.058,.067],[.177,.016,.034,.081,.082]],FLESH)
	var base:=[
		[.051,.004,.108,.043,.039,.096,.008,.52],
		[.076,.007,.084,.075,.082,.048,-.008],
		[.105,.004,.062,.088,.097,.022,-.010],
		[.137,.003,.052,.1,.111,.044,.001],
		[.147,.002,.058,.093,.106,.019,-.002,.52],
		[.19,.001,.05,.106,.122,.014,-.001],
		[.222,-.003,.045,.112,.129,.013,-.009,.61],
		[.248,-.005,.047,.115,.132,.029,-.011],
		[.262,-.008,.037,.119,.146,.039,-.013],
		[.298,-.012,.037,.12,.143,.032,-.01],
		[.347,-.016,.031,.099,.113,.054,.004],
		[.375,-.021,.029,.054,.072,.077,.006],
		[.384,-.011,.036,.014,.025]]
	_loft(base,SACK,27,.73,.85)
	# Creases across the eye line and cords pulled tight below the jaw.
	for s in [-1,1]:
		var sign_x:=float(s)
		_curve([Vector3(.005,.235,.179),Vector3(.053*s,.238,.169),Vector3(.087*s,.231,.142),Vector3(.109*s,.206,.091),Vector3(.092*s,.164,-.009)],[.006,.018,.014,.011,.004],SHADE)
		_curve([Vector3(.012*s,.201,.174),Vector3(.038*s,.186,.166),Vector3(.078*s,.189,.147),Vector3(.096*s,.172,.12)],[.006,.013,.008,.003],SACK)
		_curve([Vector3(.018*s,.194,.169),Vector3(.042*s,.161,.164),Vector3(.064*s,.117,.146),Vector3(.086*s,.098,.107)],[.004,.008,.007,.002],FLESH)
		_curve([Vector3(.02*s,.136,.164),Vector3(.051*s,.128,.16),Vector3(.072*s,.122,.145)],[.011,.008,.003],SHADE)
		for j in 4:
			var start:=Vector3(.101*sign_x,.197+.016*j,.031*j-.031)
			_curve([start,start+Vector3(.008*s,-.13,.037),start+Vector3(.017*s,-.216-.045*cos(j),.073),start+Vector3(.036*s,-.278+.064*sin(j),.042)],[.008,.012,.007,.001],SEAM,6)
	_loft([[.165,.006,.178,.018,.014],[.18,.003,.18,.021,.022],[.224,.004,.169,.012,.014],[.258,.003,.165,.009,.009]],SACK,9)
	_curve([Vector3(.001,.12,.168),Vector3(.007,.178,.198),Vector3(.003,.266,.181),Vector3(-.011,.354,.145),Vector3(-.006,.384,.078),Vector3(-.017,.371,-.051),Vector3(-.028,.267,-.111)],[.004],SEAM,5)
	for j in 5:
		var y:=.279+.017*j
		var z:=.191-.008*j
		_curve([Vector3(-.016,y,z),Vector3(.012,.006+y,z)],[.0023],FLESH,5)
	for j in 2:
		_loft([[.047+j*.018,0,.027,.077,.08,0.,.019],[.061+j*.018,0,.026,.076,.083,0.,.019]],TAR,17,0.,1.,false)

func _hand(p:Vector3,s:float,ledge:bool):
	var dir:=Vector3.DOWN
	var side:=Vector3(s,0,0)
	var bend:=Vector3.BACK
	if ledge:
		dir=Vector3(0,-.55,.835)
		bend=Vector3(0,-.835,-.55)
	_curve([p-dir*.044,p,p+dir*.046,p+dir*.094,p+dir*.102],[.031,.033,.044,.042,.029],FLESH,10)
	for j in 4:
		var a:=p+side*(j-1.5)*.021
		var len_factor:=.17-.011*absf(j-1.23)
		var k:=a+dir*.09
		var q:=k+dir*(len_factor*.47)+side*((j-1.)*.008)
		var r:=q+dir*(len_factor*.34)+bend*(.018 if not ledge else .048)
		var t:=r+bend*.021+dir*.025
		_curve([a+dir*.025-bend*.021,k,q,q.lerp(r,.3),r,t],[.006,.013,.009,.011,.008,.004],FLESH,7)
		_curve([r-bend*.007,t-bend*.002,t+dir*.013+bend*.017],[.006,.004,.0006],TAR,5)
	_curve([p+dir*.03,p+dir*.065-side*.052,p+dir*.088-side*.063+bend*.031,p+dir*.103-side*.074+bend*.053],[.026,.018,.012,.005],FLESH,7)

func _figure(variant:int):
	var at_window:=variant==1
	_loft([[.544,.008,.024,.247,.165,.177,.051,.56],
		[.62,.01,.018,.239,.155,.171,.033,.79],
		[.823,.003,-.028,.209,.154,.152,-.024],
		[.961,-.014,-.044,.178,.129,.156,-.02],
		[1.021,-.021,-.048,.159,.124,.091,.022,.7],
		[1.125,-.019,-.038,.169,.128,.101,.031],
		[1.278,-.004,-.043,.193,.151,.078,-.027],
		[1.371,.006,-.046,.207,.158,.061,-.028],
		[1.46,.003,-.041,.229,.142,.043,-.021],
		[1.513,.008,-.052,.259,.113,.07,-.018],
		[1.553,.017,-.046,.207,.109,.045,-.019],
		[1.577,.021,-.031,.127,.106,.072,-.011],
		[1.603,.018,.013,.083,.086,.041,-.008,.49]],SMOCK,36,.084)
	_loft([[1.545,.007,.001,.148,.106,.031,.011],[1.609,.009,-.005,.109,.104,.061,.023],[1.643,.006,-.003,.092,.091,.099,.027]],SACK,21,.11,.93,false)
	for s in [-1.,1.]:
		var shoulder:=Vector3(.218*s,1.467-s*.013,-.042)
		var elbow:=Vector3(.29*s,1.049,.011) if not at_window else Vector3(.394*s,.957,.131)
		var wrist:=Vector3(.334*s,.716+s*.048,.152) if not at_window else Vector3(.436*s,1.048,.681)
		var forearm:=wrist-elbow
		var cuff:=shoulder.lerp(elbow,.65)
		_curve([shoulder+Vector3(-.095*s,.027,.014),shoulder+Vector3(-.041*s,.016,0),shoulder,shoulder.lerp(cuff,.17),shoulder.lerp(cuff,.58),cuff+Vector3.UP*.039,cuff,elbow],[.062,.089,.092,.097,.077,.086,.087,.052],SMOCK,14)
		_curve([cuff+Vector3.UP*.018,cuff,cuff-Vector3.UP*.019],[.087,.093,.088],SACK,14)
		_curve([cuff,elbow+Vector3.UP*.039,elbow,elbow+forearm*.2,elbow+forearm*.47,wrist-forearm*.08,wrist],[.062,.046,.054,.058,.045,.03,.036],FLESH,12)
		for j in 3:
			var u:=.52+j*.049
			_curve([elbow+u*forearm,elbow+(u+.044)*forearm],[.049-j*.002],SACK,10)
		_hand(wrist,s,at_window)
		if not at_window:
			var knee:=Vector3(.104*s,.552,.038)
			var ankle:=Vector3(.136*s,.105,-.039*s)
			_curve([Vector3(.083*s,.74,.012),knee+Vector3.UP*.089,knee,knee.lerp(ankle,.32)-Vector3.BACK*.041,knee.lerp(ankle,.56),ankle],[.084,.062,.059,.069,.053,.039],FLESH,11)
			var x:=ankle.x
			var z:=ankle.z
			_loft([[.007,x,z+.061,.063,.133],[.027,x,z+.061,.064,.138],[.055,x,z+.053,.061,.127],[.097,x,z+.01,.048,.077],[.121,x,z,.042,.044]],TAR,12,.3,.76)
			_loft([[.078,x,z,.052,.064,.042,.005],[.207,x,z,.046,.051,.079,.014]],SACK,12)
		_curve([Vector3(.112*s,1.591,.063),Vector3(.074*s,1.489,.098),Vector3(.016*s,1.337,.115),Vector3(.011*s,1.213,.109)],[.012,.014,.008,.002],TAR)
		for j in 6:
			var a:=j*.51
			var p:=Vector3(s*.219*sin(a),.609,.145*cos(a))
			_curve([p+Vector3.UP*.051,p,p-Vector3(.014,.081+.09*cos(j*2.7),.015)],[.02,.024,.001],SMOCK,6)
	_ticket(Vector3(-.093,1.477,.121))
	_curve([Vector3(.21,1.412,.013),Vector3(.156,1.323,.083),Vector3(.037,1.216,.117),Vector3(.015,.988,.099),Vector3(-.012,.783,.132),Vector3(-.015,.573,.165)],[.01],SACK,6)

# Slabbed sides, a cleavage line and an asymmetric crown shared by the small
# aggregate on the path and the much larger clods in an uprooted tree.
func _slate(index:int):
	var start:=_verts.size()
	_loft([[-.47,-.02,-.01,.31,.38,.16,-.021],[-.264,-.027,-.03,.451,.49,.136,.021],
		[.146,.041,.016,.455,.472,.19,.093],[.364,.002,.078,.379,.32,.16,.09],
		[.442,-.107,.046,.169,.184,.119,.052]],SACK,9,float(index)*.83,.63)
	for j in range(start,_verts.size()):
		var p:=_verts[j]
		p.y-=(.15*sin(p.x*7.+index)+.16*p.z)*maxf(p.y,0.)
		_verts[j]=p

func _bole(_variant:int):
	_loft([[-7.91,-.01,.03,.472,.56,.14],[-7.54,.0,.01,.352,.367,.12],
		[-6.85,.012,-.003,.317,.32,.055],[-4.36,-.012,.013,.271,.267,.049],
		[-1.45,.102,-.043,.219,.225,.043],[2.12,-.07,.083,.16,.158],
		[5.74,-.08,.044,.094,.084],[7.9,.05,.024,.022,.029]],SEAM,10)

func _sprig(_variant:int):
	_curve([Vector3(.0,-.52,.0),Vector3(-.052,-.33,.012),Vector3(.114,.1,.047),Vector3(-.023,.502,0.)],[.556,.51,.387,.096],SACK,6)

func _bark(_variant:int):
	_loft([[-.5,-.137,.003,.086,.117],[-.36,-.026,.018,.29,.327,.16],
		[-.081,-.093,-.012,.369,.446,.09],[.091,.089,.059,.414,.433,.12],
		[.34,.04,.05,.247,.302,.13],[.51,.22,-.045,.079,.053]],SEAM,7)

func _track(_variant:int):
	_loft([[-.011,0,.0,.091,.206,.11],[.002,0,.0,.088,.212,.12],
		[.014,.004,-.027,.058,.127,.19]],OXIDE,14)
	for j in 3:
		var x:float=(j-1)*.056
		var p:=Vector3(x,.0,-.153)
		_curve([p,p+Vector3(x*.15,.006,-.047),p+Vector3(x*.46,.002,-.104),p+Vector3(x*.67,-.003,-.174+.019*absf(j-1))],[.028,.026,.015,.002],OXIDE,6)

func _tyre(_variant:int):
	_loft([[-.174,0,0,.309,.309],[-.157,0,0,.383,.383],[-.127,0,0,.43,.43],
		[-.089,0,0,.449,.449],[.089,0,0,.449,.449],[.127,0,0,.43,.43],
		[.157,0,0,.383,.383],[.174,0,0,.309,.309]],TAR,32)
	for j in 34:
		var a:=j*TAU/34.
		for s in [-1,1]:
			var p:=Vector3(.444*sin(a),.019*s,.444*cos(a))
			var v:=Vector3(.429*sin(a+.069),.129*s,.429*cos(a+.069))
			_curve([p,v],[.017],TAR,5)

func _cushion(_variant:int):
	_loft([[-.47,.012,-.005,.389,.39,.037],[-.337,0,0,.47,.465,.023],
		[-.161,0,0,.486,.481,.024],[.031,0,0,.5,.5,.032],
		[.297,0,0,.483,.48,.034],[.423,.014,.014,.397,.41,.031],
		[.456,.009,.05,.245,.201,.031]],SACK,28,.37,.31)

# The sleeves are separate sweeps so the jacket still reads in silhouette.
const CANVAS=Color(.197,.292,.286,.2)
const TAPE=Color(.659,.589,.404,.2)
func _jacket(_variant:int):
	_loft([[-1.16,.031,0,.24,.124,.143,-.06,.68],[-1.099,.02,0,.244,.124,.117,-.057],
		[-.921,.015,0,.23,.123,.119,.042],[-.642,-.023,0,.21,.115,.129,.026],
		[-.589,-.01,0,.206,.118,.043,.031,.74],[-.55,-.007,0,.211,.119,.068,.017],
		[-.313,.003,.001,.244,.13,.073,-.019],[-.214,0,0,.256,.142,.054,.011],
		[-.144,0,0,.229,.127,.072,.012],[-.094,.008,0,.176,.117,.037],
		[-.051,.004,0,.095,.081,.027]],CANVAS,33,.033,.78)
	_loft([[-.176,0,.0,.157,.141,.029],[-.045,0,.016,.112,.104,.073],[.013,0,.027,.103,.096,.083,.012]],TAR,17,.03,.77,false)
	for s in [-1,1]:
		var arm:=[Vector3(.191*s,-.171,0),Vector3(.253*s,-.219,0),Vector3(.279*s,-.343,.012),Vector3(.298*s,-.532,.035),Vector3(.291*s,-.556,.029),Vector3(.295*s,-.598,.031),Vector3(.311*s,-.633,.019),Vector3(.334*s,-.879,.057)]
		_curve(arm,[.07,.089,.083,.074,.08,.063,.071,.063],CANVAS,11)
		var upper:Vector3=arm[2]
		_curve([upper,upper-Vector3.UP*.049],[.086,.084],TAPE,11)
		var sleeve:Vector3=arm[-1]
		_curve([sleeve,sleeve-Vector3.UP*.057],[.068,.064],TAR,11)
		var x:float=.105*s
		_loft([[-.49,x,.119,.081,.019],[-.377,x,.116,.085,.029],[-.342,x,.123,.093,.027]],CANVAS,13,.1,.33)
		_curve([Vector3(.01*s,-.325,.136),Vector3(.19*s,-.315,.141)],[.018],TAPE)
	_curve([Vector3(.012,-.127,.142),Vector3(0,-.339,.143),Vector3(-.011,-.573,.126),Vector3(.033,-.95,.143),Vector3(.025,-1.15,.146)],[.008],SEAM)
	for j in 8:
		_link(Vector3(.011*sin(j*1.1),-.235-.079*j,.151),.008,.007,.004,BRASS)

func _boot(_variant:int):
	_loft([[0,0,.044,.086,.181],[.037,0,.044,.089,.179],[.056,0,.043,.084,.173],[.096,0,.031,.081,.163],
		[.126,0,.013,.079,.135],[.149,0,-.014,.077,.111],[.182,0,-.046,.072,.086],
		[.215,0,-.049,.079,.088,.057],[.262,0,-.051,.074,.088,.042],
		[.347,0,-.049,.079,.093,.053],[.407,0,-.051,.089,.095,.013]],TAR,16,.21,.74,false)
	_loft([[.391,0,-.051,.088,.099],[.418,0,-.051,.092,.102]],SEAM,16,.28,.81,false)
	for j in 7:
		var z:=j*.047-.094
		_curve([Vector3(-.084,.019,z),Vector3(.084,.019,z)],[.019],SHADE,5)

func _shade(_variant:int):
	_loft([[0,0,0,.211,.192],[.017,0,0,.217,.196],[.033,0,0,.211,.187],
		[.067,0,0,.184,.174],[.125,0,-.01,.161,.14],[.175,0,-.02,.108,.103],
		[.191,0,-.03,.076,.073],[.209,0,-.03,.061,.061]],CANVAS,25)
	_loft([[.195,0,-.03,.047,.046],[.219,0,-.03,.071,.067],[.228,0,-.03,.065,.063]],BRASS,20)
	_curve([Vector3(0,.22,-.03),Vector3(0,.227,-.128),Vector3(0,.202,-.197),Vector3(0,.131,-.225),Vector3(0,.047,-.225)],[.027],BRASS,10)

func _pool(_variant:int):
	_loft([[-.46,.038,-.012,.261,.306,.23],[-.11,.011,-.004,.467,.49,.179],
		[.048,0,.0,.475,.47,.196],[.271,-.018,.027,.48,.461,.192],
		[.334,-.021,.034,.366,.383,.19],[.367,-.041,.041,.201,.233,.15]],OXIDE,19)

# An entire rotor, including swept blade tips with varying pitch and rolled
# leading edges, shares a single draw and the same front-facing XY axis.
func _rotor(_variant:int):
	for j in 7:
		var start:=_verts.size()
		for q in [[.072,.002,.025,.66],[.115,.003,.041,.69],[.208,.006,.064,.47],
				[.337,-.016,.081,.284],[.401,-.057,.074,.177],[.442,-.083,.062,.141],[.452,-.099,.041,.109]]:
			for k in 10:
				var a:=k*TAU/10.
				var u:float=q[2]*sin(a)
				var h:=cos(a)*(.0059+.002*sin(a))+.043*pow(sin(a),2.)
				var p:=Vector3(u,0,h*.32).rotated(Vector3.UP,q[3])+Vector3(q[1],q[0],0)
				_vertex(p.rotated(Vector3.BACK,j*TAU/7.),STEEL)
			if _verts.size()>start+10:_bridge(_verts.size()-20,_verts.size()-10,10)
		_cap(start,10,false)
		_cap(_verts.size()-20,10,true)

# Forgings and machinery. The hook includes a safety catch on the inside
# curve and a thrust collar where the shank pivots in the winch housing.
func _hook(_variant:int):
	_loft([[.202,0,0,.086,.084],[.245,0,0,.103,.112],[.283,0,0,.139,.129],
		[.336,0,0,.135,.131],[.351,0,0,.106,.106],[.459,0,0,.091,.092]],STEEL,13)
	_curve([Vector3(0,.239,0),Vector3(-.003,.139,0),Vector3(-.046,.072,0),
		Vector3(-.162,-.042,0),Vector3(-.196,-.132,0),Vector3(-.184,-.189,0),
		Vector3(-.144,-.241,0),Vector3(-.072,-.279,0),Vector3(0,-.289,0),
		Vector3(.098,-.276,0),Vector3(.171,-.239,0),Vector3(.22,-.164,0),
		Vector3(.238,-.074,0),Vector3(.226,.003,0)],
		[.087,.089,.092,.098,.094,.093,.092,.081,.072,.062,.047,.039,.028,.009],STEEL,11)
	_curve([Vector3(.046,.124,.013),Vector3(.114,.071,.008),Vector3(.219,-.01,0.)],[.019,.025,.014],BRASS,8)
	_curve([Vector3(.032,.13,-.084),Vector3(.032,.13,.084)],[.027],TAR,6)
	_loft([[.288,0,0,.151,.149],[.321,0,0,.151,.149]],BRASS,14)

func _wheel(_variant:int):
	var path:=[]
	for j in 54:
		var a:=TAU*j/54.
		var r:=.447+.005*cos(18.*a)
		path.append(Vector3(r*sin(a),r*cos(a),0))
	_curve(path,[.044],OXIDE,9,true)
	for j in 5:
		var a:=TAU*j/5.
		var out:=Vector3(cos(a),sin(a),0.)
		var side:=Vector3(-sin(a),cos(a),0.)
		_curve([out*.031, out*.133+side*.012, out*.301+side*.058-Vector3.BACK*.034, out*.436+side*.071],
			[.049,.036,.027,.039],OXIDE,9)
	_curve([Vector3.FORWARD*.092,Vector3.BACK*.024,Vector3.BACK*.061],[.105,.098,.079],STEEL,16)
	_curve([Vector3.BACK*.057,Vector3.BACK*.091],[.062],BRASS,6)
	_curve([Vector3.BACK*.081,Vector3.BACK*.107],[.032],STEEL,10)
	_curve([Vector3(.044,.447,0),Vector3(.044,.447,.116),Vector3(.044,.447,.183)],[.024,.032,.029],TAR,11)
	_curve([Vector3(.044,.447,.177),Vector3(.044,.447,.207)],[.026,.018],BRASS,10)

func _vessel(_variant:int):
	_loft([[-.498,0,0,.297,.297],[-.475,0,0,.39,.39],[-.444,0,0,.46,.46],
		[-.391,0,0,.492,.492],[-.35,0,0,.5,.5],[.344,0,0,.5,.5],[.371,0,0,.494,.494],
		[.414,0,0,.476,.476],[.449,0,0,.408,.408],[.481,0,0,.306,.306],
		[.496,0,0,.163,.163]],STEEL,19)

func _drum(_variant:int):
	var rows:=[]
	for l in [[-.5,.49],[-.486,.5],[-.47,.485],[-.223,.483],[-.202,.497],[-.185,.497],[-.163,.483],[.163,.483],[.185,.5],[.205,.5],[.223,.483],[.47,.485],[.486,.5],[.5,.49]]:
		rows.append([l[0],0,0,l[1],l[1]])
	_loft(rows,STEEL,16)

func _ice(_variant:int):
	_loft([[-.5,.071,0,.027,.041],[-.379,.094,.008,.087,.121,.113,.039],
		[-.194,.01,-.02,.198,.226,.103,.062],[.144,-.098,.089,.265,.334,.089,.04],
		[.397,-.146,-.04,.398,.333,.104,.031],[.499,0,.0,.491,.5,.075]],STEEL,7)

func _glass(_variant:int):
	_loft([[-.491,0,0,.391,.391],[-.474,0,0,.476,.476],[-.451,0,0,.5,.5],
		[.093,0,0,.5,.5],[.128,0,0,.478,.478],[.191,0,0,.33,.33],
		[.251,0,0,.208,.208],[.311,0,0,.19,.19],[.417,0,0,.19,.19],
		[.432,0,0,.226,.226],[.466,0,0,.226,.226],[.479,0,0,.19,.19]],STEEL,14)

# Pressed case with radiused sides and rolled top lip.
func _case(_variant:int):
	_loft([[-.498,0,0,.43,.446],[-.451,0,0,.49,.492],[-.363,0,0,.5,.5],
		[.37,0,0,.498,.5],[.41,0,0,.474,.485],[.441,0,0,.49,.498],[.481,0,0,.474,.471],
		[.498,0,0,.413,.421]],STEEL,16,.0,.201)

# Frontal radiograph. The shafts curve forward around the lungs and narrow
# to their cartilaginous ends. Offset the clavicles and rotate the last ribs.
func _film(_variant:int):
	for j in 16:
		var y:=.551-j*.071
		var x:=.015*sin(y*5.)
		_loft([[y-.03,x,.0,.019,.004],[y-.021,x,.0,.036,.005],[y+.021,x,.0,.034,.005],
			[y+.031,x,.0,.026,.004]],TAPE,7)
	for s in [-1,1]:
		var f:=float(s)
		_curve([Vector3(.024*f,.376,0),Vector3(.124*f,.406,0),Vector3(.211*f,.438,0),
			Vector3(.28*f,.426,0),Vector3(.358*f,.434,0)],[.021,.013,.012,.017,.007],STEEL,6)
		for j in 11:
			var y:=.411-.076*j
			var width:=.213+.119*sin(.12+j*.298)
			var line:=[]
			var radii:=[]
			for k in 13:
				var u:=float(k)/12.
				var a:=lerpf(.089,2.52-maxf(0.,j-7.)*.212,u)
				line.append(Vector3(f*width*sin(a),y-.066*u+.114*(cos(a)-.61)+.065*sin(a)*u,.004))
				radii.append(.004+.007*sin(u*PI)+.002*cos(u*18.+.22*j))
			_curve(line,radii,SACK,5)

func _windfall(_variant:int):
	var sections:=[]
	for i in 23:
		var y:=float(i)*11.4/22.
		var r:=.385-.0233*y
		sections.append([y,.011*sin(i*.7),.018*cos(i*.83),r,r,.045])
	_loft(sections,SACK,18,.47)

# The weapon stock and ribbed fore-end are cut to the same axis. In the
# weapon they rotate a quarter turn around X, placing the grain down the gun.
func _stock(_variant:int):
	_loft([[.091,0,.007,.036,.041],[.123,0,.008,.038,.045],[.148,0,.026,.034,.042],
		[.18,0,.045,.031,.038],[.205,0,.054,.031,.031],[.23,0,.059,.033,.039],
		[.299,0,.063,.036,.052],[.4,0,.067,.041,.061],[.409,0,.068,.039,.058]],SACK,24,.23,.61)

func _foreend(_variant:int):
	var rows:=[[-.116,0,0,.033,.034],[-.11,0,0,.04,.039]]
	for j in 10:
		var p:float=-.1+j*.021
		for ridge in [[0.,.042],[.004,.042],[.009,.038],[.014,.038]]:
			rows.append([p+ridge[0],0,0,ridge[1],ridge[1]])
	rows.append([.113,0,0,.036,.035])
	_loft(rows,SACK,21,.23,.827)

func _guard(_variant:int):
	_curve([Vector3(0,-.024,-.029),Vector3(0,-.047,-.021),Vector3(0,-.061,-.012),
		Vector3(0,-.069,.004),Vector3(0,-.071,.052),Vector3(0,-.066,.072),Vector3(0,-.041,.083)],
		[.008,.007,.005,.005,.005,.007,.009],STEEL,9)
	_curve([Vector3(0,-.041,.028),Vector3(0,-.051,.026),Vector3(0,-.061,.033),Vector3(0,-.063,.041)],[.005,.0045,.0031,.001],BRASS,8)
	_curve([Vector3(-.012,-.082,.281),Vector3(-.012,-.104,.281),Vector3(-.012,-.132,.277),Vector3(.012,-.132,.277),Vector3(.012,-.083,.281)],[.0021],STEEL,6)
	# Rib extending from the receiver to the front sight.
	for j in 14:
		var z:=j*-.033-.117
		_curve([Vector3(-.006,.044,z),Vector3(.006,.044,z)],[.0048],STEEL,6)
	_curve([Vector3(0,.048,-.109),Vector3(0,.048,-.607)],[.0051],STEEL,7)

func _sleeve(_variant:int):
	_loft([[-.499,0,0,.389,.39],[-.464,0,0,.473,.469],[-.431,0,0,.5,.5],
		[.352,0,0,.5,.5],[.381,0,0,.448,.427],[.436,0,0,.47,.411],[.497,0,0,.389,.372]],STEEL,28,.0,.293)

func _fold(_variant:int):
	# A folded sleeve narrows at its cuff, with a reflective band and two
	# press studs. It lies along Z after being rotated onto the table.
	_loft([[-.312,0,0,.074,.052],[-.261,0,0,.079,.062,.059],
		[-.198,-.013,0,.096,.073,.12],[-.129,.003,.0,.118,.074,.101],
		[-.101,.021,.0,.114,.071,.089],[.025,.014,.017,.127,.097,.171],
		[.114,-.006,.012,.123,.097,.089],[.229,.009,.023,.121,.092,.132],
		[.298,.012,.01,.098,.067,.037]],CANVAS,21,.082,.647)
	_loft([[-.329,0,0,.081,.061],[-.267,0,0,.082,.065]],TAR,17,.03,.77)
	_loft([[-.152,0,0,.123,.083],[-.107,.011,0,.124,.084]],TAPE,17,.03,.69)
	for x in [-.024,.019]:_curve([Vector3(x,-.3,-.069),Vector3(x,-.3,-.057)],[.009],BRASS)

func _sheet(_variant:int):
	# Soft wrinkles and overhanging selvedges at the long sides of each bed.
	var start:=_verts.size()
	for i in 41:
		for j in 35:
			var u:float=(float(j)-17.)/17.
			var v:float=(float(i)-20.)/20.
			var fold:=.012*sin(v*33.+1.9*sin(u*5.))+.015*cos(u*18.+v*13.)+.023*cos(u*3.4+v*5.)
			var drop:=smoothstep(.735,1.1,absf(u))
			_vertex(Vector3(.602*u-(.042+fold*.5)*u*drop,.068+fold-.281*pow(absf(u),11.),v*.71+.034*cos(u*7.)),SACK)
		if i:
			var b:=start+i*35
			for j in 34:
				var a:=b+j-35
				_faces.append_array([a,a+1,a+35,a+1,a+36,a+35])
