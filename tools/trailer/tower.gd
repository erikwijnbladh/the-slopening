## Keep the collapse centred on the remaining support in a tall frame.
extends "res://tools/trailer/park.gd"


func snap(key:String, frame:int) -> void:
	if key=="giant":
		lens.fov=55.0+12.0*smoothstep(0,42,frame)
		if frame>48:
			return
	elif key=="aim" or frame<12:
		player.hand.position=Vector3(-.113,-.145,-.232)
		player.camera.fov=80.0
	elif key=="duck-fall":
		lens.fov=70.0-6*smoothstep(24,62,frame)
		if frame>73:
			return
	await super.snap(key,frame)
