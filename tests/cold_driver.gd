extends RefCounted

const ROUTE:=[[-7,6],[-7,13],[-2,13],[7,20],[7,27],[-1,30],[-8,34],[-8,42],
	[-1.1,47.55],[4.5,47.45],[4.5,56],[0,56],[-1.9,63.9],[-7,65],[-7,72],[-3,73],
	[6.8,73],[7,91],[1,94],[0,107],[0,121],[0,134],[-8,142],[-8,150],[8,158],
	[8,165],[0,174],[0,181],[-8,189],[-8,196],[8,204],[8,213],[0,224],[0,235]]
var index:=0
var wiped:=false
func tick(g,_dt:float):
	var room=g.world
	var d:float=-g.pos.z
	var low:bool=(room.phase==room.Phase.STORE and room.cycle>room.CUT-.26) or absf(d-87.)<2.1 or absf(d-178.)<2.8
	g._hold(0,low)
	g._hold(1,low)
	g.sprint_held=room.pursuit
	g.movement=Vector2.UP
	var goal:=Vector3(ROUTE[index][0],0.,-ROUTE[index][1])
	var delta:Vector3=goal-g.pos
	if delta.length()<.23:
		if index==8 and room.release<3.2:
			g.movement=Vector2.ZERO
			var offset:Vector3=room.BRAKE-g.pos-Vector3.UP*g.eye_height
			g.yaw=atan2(-offset.x,-offset.z)
			g.pitch=asin(offset.normalized().y)
			if room.release<0.:
				g._press(0,2)
				g._press(1,2)
			return
		index=mini(index+1,ROUTE.size()-1)
		return
	g.yaw=atan2(-delta.x,-delta.z)
	g.pitch=-.068
	if room.resource>50. and not wiped:
		g._press(0,1)
		g._press(1,1)
		wiped=true
	for gate in [146.,208.]:
		if d<gate-1.6 and d>gate-(3.14 if g.sprinting else 2.3) and g.jumps<=0.:
			g._press(0,3)
			g._press(1,3)
