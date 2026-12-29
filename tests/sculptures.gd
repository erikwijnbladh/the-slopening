## Verify the baked geometry, conservation of mass and repeatable cave-ins.
extends SceneTree

const Sand := preload("res://src/world/sand.gd")
const Cast := preload("res://src/world/sculpture.gd")
const SHAPES := ["castle","sundae","duck"]
var failed := 0


func _initialize() -> void:
	for key in SHAPES:
		check_cast(key)
	print("Sand sculptures: ",failed," failures.")
	quit(1 if failed>0 else 0)


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func check_cast(key: String) -> void:
	var model: Cast = load("res://assets/sculptures/"+key+".res")
	var field := model.pour()
	verify(field.density.size()==Sand.COUNT and field.columns.size()==Sand.PLANE and field.heights.size()==Sand.PLANE,"Dimensions match editable sand")
	var total := 0
	var bits := PackedInt64Array()
	bits.resize(Sand.PLANE)
	for i in field.density.size():
		var w := field.density[i]
		total += w
		if w>=128:
			bits[i%Sand.PLANE] |= 1<<(i/Sand.PLANE-1)
	verify(total==field.full and bits==field.columns,"Mass and columns match the stored grains")
	field._disconnected()
	verify(field.fallen_units==0,"No disconnected sand on arrival")
	field.mark_surface()
	verify(field.dirty.keys()==model.surface,"All surface chunks accounted for")
	# Pull out the supports, starting with three surges. Sweep through
	# the remaining ground contacts, leaving the unsupported roofs to fall.
	var removed := 0
	var count := 0
	var most := 0
	var longest := 0
	var centers := [Vector3(-10,.65,0),Vector3(10,.65,0),Vector3(0,.65,0)]
	for z in range(-16,17):
		for x in range(-19,20):
			if x%2==0 and z%2==0:
				centers.append(Vector3(x,.48,z))
	for i in centers.size():
		if field.mass==0:
			break
		var point: Vector3 = centers[i]
		var start := Time.get_ticks_usec()
		var amount := field.scoop(point,6.3 if i<3 else 2.1)
		longest = maxi(longest,Time.get_ticks_usec()-start)
		count += int(amount>0)
		most = maxi(most,field.fallen_units)
		removed += amount
		verify(field.mass+removed==total,"Every fall is counted exactly once")
	verify(field.mass==0 and most*Sand.PER_UNIT>100,"Undercutting brings down a large section")
	var again := model.pour()
	verify(again.full==again.mass and again.mass==total and again.columns==bits and again.density!=field.density,"Each round starts with a fresh copy")
	print("%s   %d cuts   %.1f%% clear   biggest fall %.2f m³   slowest cut %.1f ms"%[key,count,100*field.cleared(),most*Sand.PER_UNIT,longest*.001])
