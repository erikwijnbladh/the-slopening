## A second vacuum ray in the same frame should reach the next wall, even
## while Godot is waiting to free a completely excavated chunk.
extends SceneTree

const Terrain := preload("res://src/world/terrain.gd")
const Sand := Terrain.Sand


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var land := Terrain.new()
	root.add_child(land)
	var blocks := PackedByteArray()
	blocks.resize(Sand.COUNT)
	for z in [4,16]:
		for x in range(15,18):
			for y in range(5):
				blocks[Sand.OFFSET+Sand.NX/2+x+y*Sand.PLANE+(z+Sand.NZ/2)*Sand.ROW] = 255
	if not land.build(blocks):
		push_error("Two test walls extend beyond the island")
		quit(1)
		return
	await physics_frame
	var space := land.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(5.76,1,9),Vector3(5.76,1,-1),Terrain.SAND_LAYER)
	var front := space.intersect_ray(ray)
	if not front or front.position.z<5.0:
		push_error("Missing front chunk")
		quit(1)
		return
	land.field.scoop(Vector3(5.76,.72,5.76),1.6)
	land.flush()
	var back := space.intersect_ray(ray)
	if not back or back.position.z>2.0 or front.collider.visible:
		push_error("A retired mesh still blocks the camera ray")
		quit(1)
		return
	land.field.scoop(Vector3(5.76,0,1.44),.43)
	land._process(.01)
	land.finish()
	if not space.intersect_ray(ray).is_empty() or land.field.mass or not land.chunks.is_empty():
		push_error("Closing the beach during a rebuild must retire all terrain")
		quit(1)
		return
	print("Camera sees through a retired chunk immediately.")
	quit()
