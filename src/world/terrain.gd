extends Node3D
## Only the chunks around a cut are rebuilt. Each batch reads a frozen copy of
## the field so a second cut can happen safely before the first is rendered.

const Sand := preload("res://src/world/sand.gd")
const Net := preload("res://src/world/surface_net.gd")
const SAND_LAYER := 2

var field := Sand.new()
var chunks: Dictionary[Vector3i, StaticBody3D] = {}
var material := ShaderMaterial.new()
var _batch := -1
var _coords: Array[Vector3i] = []
var _outputs: Array[Array] = []
var _snapshot := PackedByteArray()


func prepare(sculpture := 0) -> void:
	material.shader = preload("res://assets/shaders/sand.gdshader")
	material.set_shader_parameter("noise_tex", preload("res://assets/noise.png"))
	material.set_shader_parameter("sculpture",sculpture)


func build(saved := PackedByteArray()) -> bool:
	prepare()
	field.generate()
	if not saved.is_empty() and not field.restore(saved):
		return false
	flush()
	return true


func _process(_delta: float) -> void:
	if _batch >= 0 and WorkerThreadPool.is_group_task_completed(_batch):
		_commit()
	if _batch < 0 and not field.dirty.is_empty():
		_dispatch()


func flush() -> void:
	if _batch >= 0:
		_commit()
	if not field.dirty.is_empty():
		_dispatch()
		_commit()


## Called once, at the end of the optional island-wide sweep. Finish any
## pending mesh writes before retiring every remaining collision shape.
func finish() -> int:
	flush()
	for chunk in chunks.values():
		_retire(chunk)
	chunks.clear()
	return field.clear_remaining()


## Hand off the render meshes of wholly unsupported chunks. Partial chunks
## still need a rebuild and are represented by the smaller clumps instead.
func detach() -> Array[Mesh]:
	if _batch>=0:
		_commit()
	var pieces: Array[Mesh] = []
	for key in field.dirty.keys():
		if not chunks.has(key) or not _vacated(key):
			continue
		var body := chunks[key]
		pieces.append((body.get_child(0) as MeshInstance3D).mesh)
		_retire(body)
		chunks.erase(key)
		field.dirty.erase(key)
	return pieces


func _vacated(key: Vector3i) -> bool:
	# Include the one-sample skirt read by surface nets at the chunk edges.
	var bottom := maxi(0,key.y-1)
	var mask := ((1<<(key.y+Sand.SIDE+1))-1) & ~((1<<bottom)-1)
	var found := false
	for z in range(key.z-1,key.z+Sand.SIDE+1):
		var index := (z+1)*Sand.ROW+key.x
		for i in range(index,index+Sand.SIDE+2):
			if field.columns[i]&mask:
				return false
			if not found and field.fallen.get(i,0)&mask:
				found = true
	return found


func _retire(chunk: StaticBody3D) -> void:
	# queue_free runs at frame end. Neither the renderer nor another
	# physics step should see the old wall in the meantime.
	chunk.hide()
	chunk.collision_layer = 0
	chunk.queue_free()


func _exit_tree() -> void:
	if _batch >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_batch)
		_batch = -1


func _dispatch() -> void:
	_snapshot = field.density.duplicate()
	_coords = field.dirty.keys()
	field.dirty.clear()
	_outputs.resize(_coords.size())
	_batch = WorkerThreadPool.add_group_task(_draw_chunk, _coords.size(), -1, true, "Shape sand")


func _draw_chunk(i: int) -> void:
	_outputs[i] = Net.polygonize(_coords[i], _snapshot, field.heights)


func _commit() -> void:
	WorkerThreadPool.wait_for_group_task_completion(_batch)
	_batch = -1
	for i in _coords.size():
		var key := _coords[i]
		var data := _outputs[i]
		if data.is_empty():
			if chunks.has(key):
				_retire(chunks[key])
				chunks.erase(key)
			continue
		if not chunks.has(key):
			var body := StaticBody3D.new()
			body.collision_layer = SAND_LAYER
			body.collision_mask = 0
			body.add_child(MeshInstance3D.new())
			body.add_child(CollisionShape3D.new())
			add_child(body)
			chunks[key] = body
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		m.surface_set_material(0, material)
		var chunk := chunks[key]
		(chunk.get_child(0) as MeshInstance3D).mesh = m
		(chunk.get_child(1) as CollisionShape3D).shape = m.create_trimesh_shape()
	_outputs.clear()
	_snapshot = PackedByteArray()
