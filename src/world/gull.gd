extends Node3D
## Independent wing tips lag behind the shoulders. Long glides separate
## the short strokes as the birds follow banking arcs above the surf.
const Art := preload("res://src/world/art.gd")
var arms: Array[Node3D] = []
var tips: Array[Node3D] = []
var radius := 0.0
var height := 0.0
var speed := 0.0
var offset := 0.0
var time := 0.0


func build(index: int, config: Array) -> void:
	radius = config[0]
	height = config[1]
	speed = config[2]/radius
	offset = config[3]
	time = index*2.311
	var body := Art.add(self,"gull")
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var s := -1 if i==0 else 1
		var side := "left" if i==0 else "right"
		var arm := Art.add(self,"gull_arm_"+side,Vector3(.085*s,.062,-.073))
		var tip := Art.add(arm,"gull_wing_"+side,Vector3(.338*s,.094,-.061))
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arms.append(arm)
		tips.append(tip)
	fly(0)


func _path(angle: float) -> Vector3:
	var h := height+1.86*sin(angle*3.0+time*.11)+.53*cos(time*1.1)
	var r := radius+3.46*sin(angle*2.0+time*.05)
	return Vector3(r*sin(angle),h,r*cos(angle))


func fly(t: float) -> void:
	var a := offset+t*speed
	var wings := time+t
	position = _path(a)
	look_at(_path(a+speed*.28))
	rotate_object_local(Vector3.FORWARD,signf(speed)*.17+.12*sin(wings*1.47))
	var flap := smoothstep(-.05,.48,sin(wings*1.41))
	for i in 2:
		var s := -1 if i==0 else 1
		arms[i].rotation.z = s*(.015+.05*cos(wings*3)+.58*flap*sin(wings*14.24))
		tips[i].rotation.z = s*(.19+.45*flap*sin(wings*14.24-1.42))
