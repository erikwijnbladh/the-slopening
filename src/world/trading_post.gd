extends StaticBody3D

const Art := preload("res://src/world/art.gd")
const LOCATION := Vector3(6.6, 0, 24.7)
const ANGLE := -64.0

func _ready() -> void:
	position = LOCATION
	rotation_degrees.y = ANGLE
	Art.add(self, "cash_shack")
	Art.box(self, Vector3(0,0.08,0.27), Vector3(4.93,0.18,3.66))
	Art.box(self, Vector3(0,1.53,0), Vector3(4.48,2.77,2.78))
	Art.box(self, Vector3(-0.9,0.84,1.64), Vector3(1.23,1.43,0.86))
	Art.box(self, Vector3(0,3.57,1.62), Vector3(4.55,0.84,0.17))


func nearby(p: Vector3) -> bool:
	var local := to_local(p)
	return absf(local.x) < 3.32 and local.z > 0.7 and local.z < 4.65 and local.y < 1.85
