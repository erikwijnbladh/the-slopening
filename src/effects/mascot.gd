extends Node3D
## A small spring-mounted copy of a souvenir. It shares the tool's compressed
## depth pass, so a nearby cave wall cannot cut through it.
const Art := preload("res://src/world/art.gd")
const Finds := preload("res://src/world/finds.gd")
const ANGLES := [
	Vector3(0,-71,-4),Vector3(72,-43,14),Vector3(70,-38,0),
	Vector3(0,-54,5),Vector3(-3,-34,5),Vector3(-4,-49,-8),
	Vector3(-9,-47,8),Vector3(0,-60,2),Vector3(62,-49,-8),
	Vector3(34,-29,2),Vector3(-8,-43,10),Vector3(5,-44,-2)
]
var spring := Node3D.new()
var model := MeshInstance3D.new()
var glasses := MeshInstance3D.new()
var current := -1
var tilt := Vector2.ZERO
var speed := Vector2.ZERO


func build(paint: ShaderMaterial) -> void:
	position = Vector3(-.004,.095,-.082)
	add_child(spring)
	spring.position.y = .009
	_disk(self,paint,.024,.01,.004,Vector3(.034,.060,.074))
	_disk(self,paint,.019,.005,.01,Vector3(.99,.53,.08))
	# Sink the pin into the underside, including toys with rounded bases.
	_disk(spring,paint,.005,.033,.017,Vector3(.1,.14,.16))
	for i in 3:
		_disk(spring,paint,.009,.003,.006+.006*i,Vector3(.56,.63,.61))
	spring.add_child(model)
	model.material_override = paint
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(glasses)
	fit_glasses(glasses,paint)
	glasses.hide()
	hide()


static func fit_glasses(part: MeshInstance3D, paint: ShaderMaterial) -> void:
	part.mesh = Art.mesh("find_glasses")
	part.material_override = paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = Vector3(0,.107,.157)
	part.rotation_degrees.x = -2.4
	part.scale = Vector3.ONE*.636


func _disk(at: Node3D, source: ShaderMaterial, radius: float, high: float, lift: float, color: Vector3) -> void:
	var part := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = high
	shape.radial_segments = 16
	shape.rings = 0
	part.mesh = shape
	part.position.y = lift
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var coating := source.duplicate() as ShaderMaterial
	coating.set_shader_parameter("paint_override",color)
	part.material_override = coating
	at.add_child(part)


func fit(id: int, shades := false) -> void:
	current = id
	glasses.visible = id==0 and shades
	visible = id>=0
	tilt = Vector2.ZERO
	speed = Vector2.ZERO
	spring.rotation = Vector3.ZERO
	if not visible:
		return
	model.mesh = Art.mesh("find_"+Finds.MODELS[id])
	model.transform = Transform3D.IDENTITY
	model.rotation_degrees = Vector3(5,-41,-2) if glasses.visible else ANGLES[id]
	var bounds := model.get_aabb()
	model.scale = Vector3.ONE*(.091/bounds.size[bounds.size.max_axis_index()])
	bounds = model.transform*bounds
	model.position = Vector3(-bounds.get_center().x,.018-bounds.position.y,-bounds.get_center().z)


func tick(dt: float, motion: float, kick: float, sway: Vector2, stride: float) -> void:
	if not visible:
		return
	var target := Vector2(kick*.31+sway.y*1.35,sway.x*1.7+.065*stride)
	# Damped spring, advanced on the same fixed clock as the vacuum.
	speed += ((target-tilt)*261.0-speed*9.5)*minf(.025,dt)
	tilt = (tilt+speed*minf(.025,dt)).limit_length(.37)
	spring.rotation = Vector3(tilt.x,0,tilt.y)*motion
