extends Node3D
## Separate geometry for the rig, interchangeable intake and live analogue dial.

const Art := preload("res://src/world/art.gd")
const Mascot := preload("res://src/effects/mascot.gd")
const Player := preload("res://src/play/player.gd")
const REST := Vector3(0.294, -0.195, -0.502)
const AIM := Vector3(0.064, 0.318, -0.076)
const MOUTH := Vector3(0, 0, -0.548)

var motor: MeshInstance3D
var nozzle: MeshInstance3D
var needle := Node3D.new()
var mascot := Mascot.new()
var paint := ShaderMaterial.new()
var elapsed := 0.0
var speed := 0.0
var kick := 0.0
var sway := Vector2.ZERO
var power := 0.0
var swap := 0.0
var fluid := 0.0
var lowered := false
var _lift := 0.0
var _angle := 0.0
var _offset := Vector3.ZERO


func _ready() -> void:
	position = REST
	rotation = AIM
	paint.shader = preload("res://assets/shaders/vacuum.gdshader")
	paint.set_shader_parameter("noise_tex", preload("res://assets/noise.png"))
	motor = Art.add(self, "motor_0")
	nozzle = Art.add(self, "mouth_0")
	for part in [motor,nozzle]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.material_override = paint
	add_child(mascot)
	mascot.build(paint)
	var gauge := Node3D.new()
	gauge.position = Vector3(0,0.079,0.047) + Vector3(0,0.762,0.648).normalized() * 0.0168
	gauge.rotation_degrees.x = -49.61
	add_child(gauge)
	gauge.add_child(needle)
	var hand := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(0.0045,0.043,0.0016)
	hand.mesh = shape
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.position.y = 0.018
	var red := paint.duplicate() as ShaderMaterial
	red.set_shader_parameter("paint_override", Vector3(0.81,0.014,0.006))
	hand.material_override = red
	needle.add_child(hand)
	needle.rotation_degrees.z = 115


func equip(tier: int, animate := true) -> void:
	# Leave working room between the reticle and the wider intakes.
	_offset = Vector3(.053,-.038,0)*smoothstep(2.0,9.0,tier)
	position = REST + _offset
	motor.mesh = Art.mesh("motor_%d" % ((tier+1) / 2))
	nozzle.mesh = Art.mesh("mouth_%d" % tier)
	if animate:
		swap = 1.0


func mouth() -> Vector3:
	return to_global(MOUTH)


func tick(dt: float, player: Player, active: bool, fill: float) -> void:
	elapsed += dt
	var motion := player.velocity
	var walk := Vector2(motion.x,motion.z).length() if player.is_on_floor() else 0.0
	speed = lerpf(speed, minf(walk / 5.0, 1.4), 1.0-exp(-9.0*dt))
	power = move_toward(power, 1.0 if active else 0.0, dt * 6.0)
	kick = move_toward(kick, 0.0, dt*5.2)
	swap = move_toward(swap, 0.0, dt*2.15)
	_lift = lerpf(_lift, 1.0 if lowered else 0.0, 1.0-exp(-10.0*dt))
	sway *= exp(-dt*12.0)
	fluid = lerpf(fluid, fill, 1.0-exp(-12.0*dt))
	needle.rotation_degrees.z = 115.0 - fluid*230.0 + 1.9*sin(elapsed*46)*power
	paint.set_shader_parameter("running", power)
	var bob := player.bob
	var travel := player.travel
	_angle = lerpf(_angle, clampf(motion.y * 0.007,-0.078,0.045),1.0-exp(-9.0*dt))
	mascot.tick(dt,bob,kick,sway,sin(travel)*speed)
	var vibration := Vector3(sin(elapsed*93.0),sin(elapsed*121.0),cos(elapsed*103.0))
	var cycle := Vector3(sin(travel)*0.019,cos(2*travel)*0.013,cos(travel)*0.007) * speed
	position = REST + _offset + bob * (cycle + Vector3(0,0.0034*sin(elapsed*2.1),0) + vibration * power * 0.0012)
	position += Vector3(-sway.x * 0.09 * bob, sway.y * 0.09 * bob - 0.29 * _lift - 0.242 * swap, 0)
	position += Vector3(-0.026,0.009,-0.014) * power
	position.z += 0.023 * kick * bob
	rotation = AIM + Vector3(_angle * bob + kick * 0.025 * bob - swap*0.68, sway.x * bob * .65, -0.24*swap)
