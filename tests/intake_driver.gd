extends RefCounted

# World coordinates (x,z) and optional shared interaction.
const ROUTE=[
	[-.86,-5.24,106],[1.34,-5.25],[1.34,-10],[7,-10],[7,-14],
	[5.33,-14],[5.33,-18.05],[8.91,-18.45,101],[10,-18.43,107],
	[5.33,-18.05],[5.33,-14],[7,-14],[7,-10],[-7,-10],
	[-7,-17.03],[-7.96,-18.24,102],[-7.96,-18.24,103],
	[-7,-17.03],[-7,-10],[-11,-10],[-11,-4],[-6.28,-4],
	[-6.28,-5.66,104],[-6.28,-5.66,105],[-6.28,-4],[1.36,-4],
	[1.36,-12],[0,-15],[0,-28.3],[1.72,-28.49,100],[0,-28.7],[0,-31.37]
]
var index:=0
var rest:=0.

func tick(g,dt:float):
	g.movement=Vector2.ZERO
	rest-=dt
	if rest>0 or index>=ROUTE.size():return
	var p:Array=ROUTE[index]
	var diff:=Vector2(p[0]-g.pos.x,p[1]-g.pos.z)
	if diff.length()>.14:
		g.yaw=atan2(-diff.x,-diff.y)
		g.pitch=0.
		g.movement=Vector2.UP
		return
	if p.size()==3:
		var v:Vector3=g.world.points[p[2]]-g.pos-Vector3.UP*g.eye_height
		g.yaw=atan2(-v.x,-v.z)
		g.pitch=atan2(v.y,Vector2(v.x,v.z).length())
		if g._focus()!=p[2]:return
		var hand:int=g.world.hand(g)
		g._press(0,hand)
		g._press(1,hand)
		rest=.53
	index+=1
