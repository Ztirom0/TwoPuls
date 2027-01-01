extends AudioStreamPlayer

const CHASE=preload("res://assets/foley/pursuit.wav")
var pressure:=0.
var level:=0.

func _ready():
	stream=CHASE
	volume_db=-65.

func mix_chase(running:bool,held:bool,nearby:float,impact:bool,dt:float):
	stream_paused=held
	if held:return
	var target:=clampf(nearby,0.,1.) if running else 0.
	pressure=lerpf(pressure,target,1.-exp(-dt*(4.7 if target>pressure else 1.65)))
	if running and not playing:
		volume_db=-65.
		pitch_scale=.95
		play()
	var peak:float=db_to_linear(lerpf(-12.,-4.9,pressure))
	var desired:=peak*(.32 if impact else 1.) if running else 0.
	var response:=13. if impact else (6.7 if running else 2.85)
	level=lerpf(level,desired,1.-exp(-dt*response))
	volume_db=linear_to_db(maxf(.0004,level))
	pitch_scale=.95+.171*pressure
	if not running and level<.001 and playing:stop()
