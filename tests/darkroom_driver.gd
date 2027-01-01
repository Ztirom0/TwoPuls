extends RefCounted

# A continuous walk to the pressure room via the west stacks, then to
# the lift via the east aisle, keeping the light on the pursuer.
const WAYPOINTS=[
	[-4.8,0.],[-4.8,-8.],[-3.,-10.],[-3.,-22.9],[1.8,-22.9],
	[1.8,-27.],[-1.95,-27.],[-1.95,-31.],[.3,-32.],[.3,-46.5],
	[-2.,-47.],[-2.,-51.2],[1.8,-51.2],[1.8,-56.],[0.,-61.37],
	[2.7,-56.],[2.7,-51.2],[-2.,-51.2],[-2.,-46.5],[1.,-46.5],[1.,-32.],
	[-1.9,-31.],[-1.9,-27.],[2.1,-27.],[2.1,-23.1],[9.,-23.1],
	[9.,-1.6],[0.,-1.6],[0.,-5.8]
]
var index:=0
func tick(g,_dt:float):
	if g.curtain>0:return
	var w=g.world
	var q:Array=WAYPOINTS[index]
	var diff:=Vector3(q[0],0.,q[1])-Vector3(g.pos)
	var aim:=diff
	if index==14:
		aim=w.WHEEL-g.pos-Vector3.UP*g.eye_height
	elif w.current and g.spacing<16.2:
		aim=g.monster-g.pos-Vector3.UP*.1
	g.yaw=atan2(-aim.x,-aim.z)
	g.pitch=atan2(aim.y,Vector2(aim.x,aim.z).length())
	g.sprint_held=w.current and g.spacing<6.2 and g.stun<=0
	var motion:=diff.rotated(Vector3.UP,-g.yaw)
	g.movement=Vector2(motion.x,motion.z).normalized()
	if diff.length()<.13:
		if index==14:
			g._press(0,2)
			g._press(1,2)
		index=mini(index+1,WAYPOINTS.size()-1)
