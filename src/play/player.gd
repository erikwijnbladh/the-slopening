extends CharacterBody3D

signal stepped
signal landed(speed: float)

const STAND := 1.80
const LOW := 1.15
const WIDTH := 0.31
const THRUST_BURN := .52
const SPAWN := Vector3(-2.44, 0.072, 27.79)
var camera := Camera3D.new()
var hand := Node3D.new()
var light := SpotLight3D.new()
var collider := CollisionShape3D.new()
var sensitivity := 1.0
var invert_y := false
var bob := 1.0
var boots := 0
var thrust := 1.0
var can_double := false
var flying := false
var move_speed := 4.65
var jump_speed := 6.6
var travel := 0.0
var crouched := false
var _air := 0.0
var _jump_buffer := 0.0
var _height := STAND
var _pitch := 0.0
var _step := 0
var _step_amp := 0.0


static func walking_speed(tier: int) -> float:
	return 4.65 + tier * .62


func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.46
	floor_constant_speed = true
	var shape := CapsuleShape3D.new()
	shape.radius = WIDTH
	shape.height = STAND
	collider.shape = shape
	collider.position.y = STAND * 0.5
	add_child(collider)
	camera.fov = 73.0
	camera.near = 0.035
	camera.far = 450.0
	camera.position.y = STAND - 0.15
	camera.current = true
	add_child(camera)
	camera.add_child(hand)
	light.position.y = -0.07
	light.spot_range = 13.0
	light.spot_angle = 33.0
	light.spot_angle_attenuation = 0.85
	light.light_energy = 3.2
	light.light_color = Color("fff3dc")
	light.visible = false
	camera.add_child(light)
	warp(SPAWN, -42.5, -10.0)


## Keep the hand at a comfortable size as the world FOV changes. This
## transform also moves the end point used by the suction particles.
func set_view_angle(degrees: float) -> void:
	camera.fov = degrees
	var factor := tan(deg_to_rad(degrees*.5))/tan(deg_to_rad(73*.5))
	hand.scale = Vector3(factor,factor,1.0)


func pose() -> Dictionary:
	return {"position":position, "yaw":rotation_degrees.y, "pitch":camera.rotation_degrees.x, "low":crouched}


func restore_pose(mark: Dictionary) -> void:
	warp(mark.position,mark.yaw,mark.pitch,mark.get("low",false))


func _stance(low: bool) -> void:
	crouched = low
	var height := LOW if low else STAND
	(collider.shape as CapsuleShape3D).height = height
	collider.position.y = height*.5


func warp(to: Vector3, yaw: float, pitch: float, low := false) -> void:
	_stance(low)
	_height = LOW if low else STAND
	camera.position = Vector3(0,_height-.15,0)
	position = to
	velocity = Vector3.ZERO
	flying = false
	can_double = false
	thrust = 1.0
	rotation.y = deg_to_rad(yaw)
	_pitch = deg_to_rad(pitch)
	camera.rotation.x = _pitch
	_air = 0.0
	_jump_buffer = 0.0


func look(delta: Vector2) -> void:
	rotation.y -= delta.x
	_pitch = clampf(_pitch - delta.y * (-1 if invert_y else 1), -1.55, 1.55)
	camera.rotation.x = _pitch


func move_player(dt: float) -> void:
	if Input.is_action_just_pressed("light"):
		light.visible = not light.visible
	if Input.get_connected_joypads().size():
		var id := Input.get_connected_joypads()[0]
		var stick := Vector2(Input.get_joy_axis(id,JOY_AXIS_RIGHT_X), Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y))
		if stick.length() > 0.16:
			look(stick.normalized() * pow(minf(1.0,(stick.length()-0.16)/0.84),1.6) * sensitivity * dt * 3.35)
	var wants_low := Input.is_action_pressed("crouch")
	if not wants_low and crouched:
		wants_low = test_move(global_transform, Vector3.UP * (STAND - LOW))
	if wants_low != crouched:
		_stance(wants_low)
	_height = move_toward(_height, LOW if crouched else STAND, dt * 5.3)
	var input := Input.get_vector("left", "right", "forward", "back")
	move_speed = walking_speed(boots)
	jump_speed = 6.6 if boots == 0 else 8.0
	var speed := move_speed * (0.52 if crouched else (1.55 if Input.is_action_pressed("sprint") else 1.0))
	var desired := transform.basis * Vector3(input.x, 0, input.y) * speed
	var accel := dt * (39.0 if is_on_floor() else 14.0)
	velocity.x = move_toward(velocity.x, desired.x, accel)
	velocity.z = move_toward(velocity.z, desired.z, accel)
	_air = 0.0 if is_on_floor() else _air + dt
	_jump_buffer = 0.13 if Input.is_action_just_pressed("jump") else _jump_buffer - dt
	if is_on_floor():
		can_double = boots >= 2
		thrust = minf(1.0,thrust+dt*1.65)
	flying = false
	if _jump_buffer > 0.0 and (_air < 0.12 or can_double):
		if _air >= 0.12:
			can_double = false
		velocity.y = jump_speed
		_air = 1.0
		_jump_buffer = 0.0
	elif boots >= 3 and Input.is_action_pressed("jump") and thrust > 0.0:
		flying = true
		if boots == 3:
			thrust = maxf(0.0,thrust-dt*THRUST_BURN)
		velocity.y = move_toward(velocity.y,6.45,dt*34.0)
	else:
		velocity.y = maxf(velocity.y - 20.0 * dt, -31.0)
	var was_falling := -velocity.y
	move_and_slide()
	if position.y > 28.0:
		position.y = 28.0
		velocity.y = minf(velocity.y,0.0)
	var dist := Vector2(position.x, position.z)
	if dist.length() > 31.7:
		dist = dist.limit_length(31.7)
		position.x = dist.x
		position.z = dist.y
	if position.y < -2.0:
		warp(SPAWN, -42.5, -10.0)
	var walking := is_on_floor() and input.length_squared() > 0.04
	if walking:
		travel += get_position_delta().length() * 1.86
		if floori(travel / PI) != _step:
			_step = floori(travel / PI)
			stepped.emit()
	if was_falling > 6 and is_on_floor():
		landed.emit(was_falling)
	_step_amp = move_toward(_step_amp, 1.0 if walking else 0.0, dt * 7.5)
	camera.position = Vector3(sin(travel) * 0.024 * _step_amp * bob, _height - 0.15 + cos(travel * 2.0) * 0.022 * _step_amp * bob, 0.0)


func aim(distance: float, mask := 3) -> Dictionary:
	var origin := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_basis.z * distance, mask)
	return get_world_3d().direct_space_state.intersect_ray(ray)
