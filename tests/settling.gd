extends SceneTree

const Sand := preload("res://src/world/sand.gd")
const Suction := preload("res://src/effects/suction.gd")

func _initialize() -> void:
	var sand := Sand.new()
	sand.generate()
	var fixture := PackedByteArray()
	fixture.resize(Sand.COUNT)
	# A shelf of sand joined to the bed only by a narrow stem on one side.
	for x in range(94,103):
		for z in range(92,100):
			for y in range(8):
				if y>=5 or (x==94 and z==95):
					fixture[Sand.OFFSET + x + z*Sand.ROW + y*Sand.PLANE] = 255
	# Soft edge samples around the far end of the shelf have no visible
	# surface of their own once the shelf falls.
	var fringe := Sand.OFFSET+102+99*Sand.ROW+8*Sand.PLANE
	fixture[fringe] = 62
	fixture[fringe-Sand.PLANE+1] = 41
	assert(sand.restore(fixture))
	var start := sand.mass
	var p := Sand.ORIGIN + Vector3(94,2,95)*Sand.STEP
	var first := sand.scoop(p+Vector3.RIGHT*1.56,0.72)
	assert(sand.fallen.is_empty() and first==0)
	first = sand.scoop(p+Vector3(1.6,1.21,0),.36)
	assert(first>0 and sand.fallen.is_empty())
	var amount := sand.scoop(p,.38)
	assert(sand.fallen_units > 180*255)
	assert(sand.density[fringe]==0 and sand.density[fringe-Sand.PLANE+1]==0)
	assert(sand.fell_at(p+Vector3(1.34,1.44,.52)))
	assert(amount + first == start - sand.mass)
	var stream := Suction.new()
	stream._ready()
	stream.cave_in(sand)
	stream.tick(.16,p)
	assert(stream.multimesh.visible_instance_count>0 and stream.grains.size()<=172)
	stream.tick(1.2,p)
	assert(stream.grains.is_empty())
	stream.free()
	assert(sand.scoop(p,.38)==0 and sand.fallen.is_empty())
	print("Cantilever held. Support removed, whole shelf collected exactly once.")
	quit()
