extends RefCounted

# Negative world Z leads deeper into the plant. Lane gates are solid on
# one side only. A duct has a climbable lip and a lowered ceiling.
const TITLES=["FORSTSTRASSE","PRESSWERK","LÜFTUNG","GIESSEREI","WERKSCHUTZ"]
const LENGTH=[164.,172.,154.,162.,38.]
const START_LINES=[
	"Der Transporter ist verunglückt. Zwei Stimmen im Kopf. Etwas im Wald.",
	"Das Tor hält nicht lange. Folgt den grünen Leuchten durch die Halle.",
	"Die Türen sind verschweißt. Durch die Lüftung kommt ihr nach oben.",
	"Auf dem Boden liegen Hülsen. Der Werkschutz muss hier irgendwo sein.",
	"Die letzte Wache hat es bis hier geschafft. Ihre Waffe liegt noch da."
]
const HAZARDS=[
	[[25,"jump"],[45,"left"],[61,"duck"],[84,"jump"],[102,"right"],[118,"duck"],[137,"jump"]],
	[[16,"right"],[30,"jump"],[45,"duck"],[62,"left"],[73,"jump"],[87,"jump"],[105,"right"],[119,"duck"],[132,"left"],[145,"jump"],[157,"duck"]],
	[[15,"duct",43],[57,"right"],[67,"jump"],[81,"duct",108],[118,"left"],[130,"duck"],[140,"jump"]],
	[[13,"jump"],[23,"left"],[36,"duck"],[49,"right"],[60,"jump"],[73,"duck"],[86,"jump"],[101,"duct",121],[132,"right"],[142,"left"],[151,"jump"]],
	[]
]
const LABELS={"jump":"SPRINGEN","duck":"DUCKEN","left":"LINKS VORBEI","right":"RECHTS VORBEI","duct":"HOCHKLETTERN"}
const HEIGHT:=.88
const DURATION:=.87
const BELT_START:=91
const BELT_END:=104
const BELT_SPEED:=2.35

static func on_belt(index:int,d:float)->bool:
	return index==1 and d>=BELT_START and d<BELT_END

static func route(index:int,d:float)->float:
	var f:=smoothstep(3.,16.,d)*(1.-smoothstep(LENGTH[index]-28.,LENGTH[index]-6.,d))
	match index:
		1: return (6.2*sin(d*.112)+2.5*cos(d*.184))*f
		2: return (4.4*sin(d*.123)+1.62*sin(d*.29))*f
		3: return (5.5*sin(d*.15)-1.4*cos(d*.257))*f
	return 0.

static func duct_at(index:int,d:float)->Array:
	for h in HAZARDS[index]:
		if h[1]=="duct" and d>=h[0]-.35 and d<=h[2]+.35: return h
	return []

static func upcoming(index:int,d:float)->Array:
	for h in HAZARDS[index]:
		if d<float(h[0])+.38: return h
	return []

static func obstacles(w,index:int):
	for h in HAZARDS[index]:
		var d:=float(h[0])
		w.root=Transform3D(Basis.IDENTITY,w.trail(d))
		var forest:=index==0
		var thick:=3.7 if forest else 4.1
		match h[1]:
			"jump":
				if forest:
					for k in 2:
						w.pipe(Vector3(0,.21+.37*k,0),.43,7.8,"pine",1)
					for x in [-2.4,-1.8,1.8,2.4]:
						w.pipe(Vector3(x,.58,0),.45,.16,"dim",1)
				else:
					w.box(Vector3(0,.354,0),Vector3(8.2,.7,.54),"rust")
					w.box(Vector3(0,.63,.3),Vector3(8.2,.18,.11),"stripe")
					for x in [-3,-1,1,3]:
						w.box(Vector3(x,.39,.35),Vector3(.1,.76,.14),"steel")
			"duck":
				for s in [-1,1]:
					w.box(Vector3(s*thick,.99,0),Vector3(.29,2.24,.5),"rust")
				if forest:
					w.pipe(Vector3(0,1.51,0),.82,8.35,"pine",1)
					for x in [-2.85,-1.88,.5,2.3]:
						w.limb(Vector3(x,1.63,0),Vector3(x+.68,2.74,.44),.17,"pine")
				else:
					for j in 3: w.pipe(Vector3(0,1.43+j*.55,0),.62,8.26,"red",1)
				w.box(Vector3(0,1.23,.38),Vector3(7.86,.18,.07),"stripe")
			"left","right":
				var signum:float=1 if h[1]=="left" else -1
				var x:=signum*(thick-.38)*.5
				w.box(Vector3(x,1.61,0),Vector3(thick+.38,3.21,.66),"steel")
				for k in 9:
					w.box(Vector3(x, .18+k*.36,.35),Vector3(thick+.36,.18,.085),"rust")
				w.box(Vector3(x,1.5,.41),Vector3(thick+.33,1.14,.08),"rubber")
				w.label(Vector3(x,1.5,.47),"<  <  <" if signum>0 else ">  >  >",.71,w.SAFE)
				w.box(Vector3(-signum*.36,1.5,.48),Vector3(.13,2.86,.07),"safe")
				w.light(Vector3(-signum*.67,1.35,.67),w.SAFE,.86,2.6)
			"duct":
				w.duct(d,float(h[2]))
	w.root=Transform3D.IDENTITY
