extends CharacterBody3D
## A soft, buoyant prop. It sees the same moving sand and solid walls as
## the player. The player can walk through it, so it cannot plug a tunnel.

signal bounced(strength: float)
signal dunked

const Art := preload("res://src/world/art.gd")
const Places := preload("res://src/world/locations.gd")
const STARTS := [Vector3(.32,.33,28.52), Vector3(-27.16,.33,8.21), Vector3(22.84,.33,-16.88)]
const RADIUS := .281
const LAYER := 8
var home: Vector3
var skin: MeshInstance3D
var spin := Vector3.ZERO
var tossed := false
var time := 0.0
var floating := false
var _sound_delay := 0.0


func build(index: int) -> void:
	home = STARTS[index]
	position = home
	time = index*2.7
	collision_layer = LAYER
	collision_mask = 3
	motion_mode = MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = RADIUS
	add_child(shape)
	skin = Art.add(self,"beach_ball")
	skin.rotation = Vector3(.3+index,.45+index*.8,.50)


func launch(direction: Vector3, level: int) -> void:
	tossed = true
	velocity = direction*(11.2+level*.76) + Vector3.UP*2.55
	spin = Vector3.UP.cross(direction)*6.7+Vector3.UP*2.2


func _water() -> bool:
	var relative: Vector3 = position - Places.POSITIONS[2]
	return absf(relative.x)<4.03 and absf(relative.z)<2.78 and position.y<1.17


func tick(dt: float, player: CharacterBody3D, target := Vector3.INF) -> void:
	time += dt
	_sound_delay = maxf(0.0,_sound_delay-dt)
	var held := target.is_finite()
	floating = not held and _water()
	if held:
		# Follow the muzzle with a short spring. Always sweep the collision
		# sphere, including when the player turns sharply around a corner.
		tossed = false
		velocity = velocity.lerp(((target-position)*16).limit_length(24),1-exp(-27*dt))
		spin = spin.lerp(Vector3(0,1.66,.47),1-exp(-6*dt))
	elif floating:
		if tossed:
			dunked.emit()
			tossed = false
		var level := 1.095+.035*sin(3.3*time)
		velocity *= exp(-dt*5.7)
		velocity.y += (level-position.y)*76.0*dt
	else:
		velocity *= exp(-dt*.36)
		velocity.y -= 11.6*dt
		if position.y<player.position.y+1.85 and position.y>player.position.y-.1:
			var delta := (position-player.position)*Vector3(1,0,1)
			if delta.length_squared()<.53*.53:
				var away := delta.normalized()
				var approach := player.velocity.dot(away)
				if approach>.65 and velocity.dot(away)<approach:
					velocity += away*(approach*1.17+1.2)+Vector3.UP*2.9
					_bounce(approach)
	var bump := move_and_collide(velocity*dt)
	if bump:
		var normal := bump.get_normal()
		var speed := -normal.dot(velocity)
		if speed>0:
			var flat := velocity.slide(normal)
			velocity = flat*exp(-dt*1.96)
			if not held and speed>1.0:
				velocity += normal*(speed*.67)
				_bounce(speed)
			if not held:
				spin = normal.cross(flat)/RADIUS
	if spin.length_squared()>.0001:
		skin.rotate(spin.normalized(),spin.length()*dt)
		spin *= exp(-dt*(1.9 if floating else .5))
	# A ball out to sea washes back up in its original spot.
	if not held and (position.y < -1.35 or Vector2(position.x,position.z).length() > 35.0):
		position = home
		velocity = Vector3.ZERO
		spin = Vector3.ZERO
		tossed = false


func _bounce(force: float) -> void:
	if force>1.5 and _sound_delay<=0:
		_sound_delay = .095
		bounced.emit(minf(force*.15,1.0))
