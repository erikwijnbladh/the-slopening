extends Resource
## Pre-baked sand, including the column masks and surface chunk list. Starting
## a round only needs a copy and a normal terrain rebuild. Sculptures can have
## arches and overhangs that would not fit a height map.
const Sand := preload("res://src/world/sand.gd")

@export var mass := 0
@export var samples := PackedByteArray()
@export var masks := PackedInt64Array()
@export var heights := PackedFloat32Array()
@export var surface: Array[Vector3i] = []


func pour() -> Sand:
	var field := Sand.new()
	field.full = mass
	field.mass = mass
	field.density = samples.duplicate()
	field.columns = masks.duplicate()
	field.heights = heights
	for i in masks.size():
		if masks[i] & (masks[i]+1):
			field.suspended[i] = true
	for key in surface:
		field.dirty[key] = true
	return field
