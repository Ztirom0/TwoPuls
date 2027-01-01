extends RefCounted

# Run each corner on the service walk. Alternate paths exercise both
# shortcuts using the same movement, camera and two input edges as play.
var bypass_a:=false
var bypass_b:=false
var _path:Array[int]=[]
var _index:=0
var _world_id:=-1
var _age:=-1.

func _reset(g):
	var w=g.world
	_world_id=w.get_instance_id()
	_path.clear()
	_index=0
	for i in range(w.MID if g.checkpoint_m>0. else 0,w.EXIT+1):
		if bypass_a and i>7 and i<14:continue
		if bypass_b and i>55 and i<66:continue
		_path.append(i)
		if bypass_a and i==7:_path.append_array([73,74])
		if bypass_b and i==55:_path.append_array([75,76,77,78])

func tick(g,dt:float):
	var w=g.world
	if _world_id!=w.get_instance_id() or g.age<_age:_reset(g)
	_age=g.age
	var goal:Vector3=w._point(w._nodes[_path[_index]])
	if g.pos.distance_to(goal)<1.17 and _index<_path.size()-1:
		_index+=1
		goal=w._point(w._nodes[_path[_index]])
	if _path[_index]==w.EXIT:goal+=Vector3.FORWARD*2.88
	var diff:Vector3=goal-g.pos
	var heading:=atan2(-diff.x,-diff.z)
	g.yaw=rotate_toward(g.yaw,heading,dt*7.9)
	g.pitch=-.079
	g.movement=Vector2.UP if absf(angle_difference(heading,g.yaw))<.87 else Vector2.ZERO
	g.sprint_held=true
	var crouch:=false
	for j in range(maxi(0,_index-1),_index+1):
		var id:int=_path[j]
		if not w.BLOCK.has(id):continue
		var distance:float=g.pos.distance_to(w._point(w._nodes[id]))
		if w.BLOCK[id]==w.SLIDE and distance<2.8:crouch=true
		elif j==_index and distance<3.12 and g.jumps<=0 and w.BLOCK[id]==w.JUMP:
			g._press(0,3)
			g._press(1,3)
	g._hold(0,crouch)
	g._hold(1,crouch)
