extends Node3D
## Deterministic placements. Store only collected IDs in a save. Nearby cells
## materialize 3D models as the surrounding sand recedes.

signal picked_up(kind: int, value: int)

const Places := preload("res://src/world/locations.gd")
const Art := preload("res://src/world/art.gd")
const Career := preload("res://src/play/career.gd")
const Sand := preload("res://src/world/sand.gd")
const NAMES := [
	"Duck on duty", "Left flip-flop", "Room key 404", "X-ray shades",
	"Point & shoot", "SPF 9000", "Eternal ice pop", "Hollow pineapple",
	"Golden scallop", "Front desk phone", "Tiny shark tooth", "Service bell",
	"Scallop", "Sea star", "Coin", "Bottle", "Pearl", "Sea glass", "Treasure chest"
]
const MODELS := [
	"duck","sandal","key","glasses","camera","lotion","popsicle","pineapple",
	"gold_shell","phone","tooth","bell","shell","star","coin","bottle","pearl","crystal","chest"
]
const VALUES := [6,14,26,38,64,100,140,175,250,450,330,750,2,3,4,5,9,16,75]
const SPECIAL := [
	Vector3(-0.15,1.005,25.11),Vector3(-1.72,0.42,22.58),
	Vector3(-9.24,2.51,16.0),Vector3(-12.2,0.64,14.61),
	Vector3(-9.66,1.14,6.65),Vector3(-14.53,2.51,1.89),
	Vector3(11.45,3.8,11.59),Vector3(14.69,0.81,10.14),
	Vector3(3.77,2.6,-16.31),Vector3(-3.48,1.35,0.46),
	Vector3(9.26,0.82,-14.53),Vector3(0.06,1.61,-2.16)
]
# After opening day the grounds crew sets any unclaimed souvenirs in
# accessible spots at their original sites. Keep their stable save IDs.
const LOST := [
	Vector3(-.15,.16,25.11),Vector3(-1.72,.05,22.58),
	Vector3(-9.24,.05,16.0),Vector3(-12.2,.10,14.61),
	Vector3(-9.66,.14,6.65),Vector3(-16.13,1.32,1.89),
	Vector3(11.45,.31,12.41),Vector3(14.69,.24,11.56),
	Vector3(3.77,.08,-14.38),Vector3(-3.48,.21,.46),
	Vector3(9.26,.24,-14.53),Vector3(.06,1.45,-5.24)
]
const NOTES := [
	"Employee of the month. Every month since the flood.",
	"The matching right one is still on holiday.",
	"The room was officially never here.",
	"See straight through the sun. Instructions missing.",
	"Twenty-seven photos of somebody's thumb.",
	"Apply once every seven summers.",
	"Best before 1997. Still perfectly frozen.",
	"Contains a tiny paper umbrella and a large bar tab.",
	"The old menu says these came with fries.",
	"One missed call from the sand supplier.",
	"The shark is apparently much bigger now.",
	"Finally, something that gets management's attention."
]
const SPECIAL_COUNT := Career.SOUVENIRS
const BLOCK := 4.0
const TUFT := 19
const SIZES := [1.0,1.0,1.1,1.1,1.0,1.0,1.0,1.0,1.6,1.1,1.25,1.0,0.94,1.0,1.0,1.0,1.0,1.0,1.0,0.82]

var field: Sand
var book: Career
var positions := PackedVector3Array()
var kinds := PackedByteArray()
var surface := PackedByteArray()
var angles := PackedVector3Array()
var bins: Dictionary[Vector3i,Array] = {}
var shown: Dictionary[int,MeshInstance3D] = {}
var in_flight: Array[Flight] = []
var last_viewer := Vector3.INF
var refresh := 0.0
var leaves: Material


class Flight:
	var node: MeshInstance3D
	var origin: Vector3
	var initial_scale: float
	var t := 0.0
	var rate := 2.45
	var lift := 0.8


func build(career: Career, volume: Sand, wind: Material) -> void:
	book = career
	field = volume
	leaves = wind
	if book.finished:
		open_resort()
		return
	for i in SPECIAL_COUNT:
		_place(SPECIAL[i],i,false,Vector3(0,-0.65,0))
	# A handful of finds lead the eye from the first little bite up the beach.
	for v in [[-0.7,25.64,12],[-2.26,25.01,13],[0.65,24.38,14],[-1.88,23.54,15],
			[-3.13,25.54,19],[-2.66,24.2,19],[-0.31,23.47,19],[0.9,22.83,19],
			[-1.12,26.24,14],[-0.34,24.31,13],[-2.85,22.93,12]]:
		_surface(v[0],v[1],v[2],v[0]*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929225
	for i in 550:
		var x := rng.randf_range(-27,27)
		var z := rng.randf_range(-27,27)
		if Sand.height(x,z) < 0.34 or (absf(x)<3.7 and z>22.0):
			continue
		var type := TUFT if i%3==0 else rng.randi_range(12,15)
		_surface(x,z,type,rng.randf()*TAU)
	for i in 3200:
		var x := rng.randf_range(-25.5,25.5)
		var z := rng.randf_range(-25.5,25.5)
		var ceiling := Sand.height(x,z)
		if ceiling<1.4:
			continue
		var y := rng.randf_range(0.22,ceiling-0.45)
		if Places.in_wall(Vector3(x,y,z)):
			continue
		var deep := ceiling-y
		var type := rng.randi_range(12,15) if deep<1.32 else rng.randi_range(14,17)
		if deep>3.5 and rng.randf()<0.061:
			type = 18
		_place(Vector3(x,y,z),type,false,Vector3(rng.randf(),rng.randf()*TAU,rng.randf()))


func open_resort() -> void:
	for node in shown.values():
		node.queue_free()
	for f in in_flight:
		f.node.queue_free()
	in_flight.clear()
	shown.clear()
	bins.clear()
	positions.clear()
	kinds.clear()
	angles.clear()
	surface.clear()
	for i in SPECIAL_COUNT:
		_place(LOST[i],i,true,Vector3(0,-.52,0))
	last_viewer = Vector3.INF


func _surface(x: float,z: float,type: int,spin: float) -> void:
	var p := Vector3(x,Sand.height(x,z),z)
	var normal := Vector3(Sand.height(x-.1,z)-Sand.height(x+.1,z),.2,
		Sand.height(x,z-.1)-Sand.height(x,z+.1)).normalized()
	var basis := Basis(Quaternion(Vector3.UP,normal)) * Basis(Vector3.UP,spin)
	p.y += 0.025 if type!=TUFT else -0.035
	_place(p,type,true,basis.get_euler())


func _place(p: Vector3, type: int, at_surface: bool, rotation_at: Vector3) -> void:
	var key := Vector3i((p / BLOCK).floor())
	if not bins.has(key):
		bins[key] = []
	bins[key].append(positions.size())
	positions.append(p)
	kinds.append(type)
	surface.append(int(at_surface))
	angles.append(rotation_at)


func count_special() -> int:
	var n := 0
	for i in SPECIAL_COUNT:
		if book.finds.has(i):
			n += 1
	return n


func _model(id: int) -> MeshInstance3D:
	if shown.has(id):
		return shown[id]
	var kind := kinds[id]
	var key: String = "beach_grass" if kind == TUFT else "find_"+MODELS[kind]
	var node := Art.add(self,key,positions[id],0,SIZES[kind])
	node.rotation = angles[id]
	if kind == TUFT:
		node.material_override = leaves
	if kind >= SPECIAL_COUNT:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown[id] = node
	return node


func _show_if_exposed(id: int) -> void:
	if shown.has(id) or book.finds.has(id):
		return
	var p := positions[id]
	if surface[id] or field.value_at(p)<165 or field.value_at(p+Vector3.UP*.15)<135:
		_model(id)


## A shell lying on the boardwalk may have no sand left behind it. The
## main crosshair ray also limits the pickup reach at the first solid wall.
func target(origin: Vector3, direction: Vector3, reach: float, width: float) -> int:
	var best := -1
	var closest := reach+.01
	var tolerance := minf(.48,.12+.28*width)
	for id in shown:
		if kinds[id]==TUFT:
			continue
		var v := positions[id]-origin
		var distance := direction.dot(v)
		if distance<=.02 or distance>=closest:
			continue
		if (v-distance*direction).length_squared()>tolerance*tolerance:
			continue
		if surface[id]==0 and field.value_at(positions[id])>189:
			continue
		best = id
		closest = distance
	return best


func take_visible(id: int) -> void:
	if shown.has(id) and not book.finds.has(id):
		_take(id)


func sweep(point: Vector3, radius: float) -> void:
	var extent := radius+.57
	var lo := Vector3i(((point-Vector3.ONE*extent)/BLOCK).floor())
	var hi := Vector3i(((point+Vector3.ONE*extent)/BLOCK).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.z,hi.z+1):
			for y in range(lo.y,hi.y+1):
				var key := Vector3i(x,y,z)
				if not bins.has(key):
					continue
				for id: int in bins[key]:
					if book.finds.has(id):
						continue
					var p := positions[id]
					var distance := point.distance_to(p)
					if distance>extent:
						continue
					if distance < radius+0.21 and (surface[id] or distance<radius or field.value_at(p)<145):
						_take(id)
					else:
						_show_if_exposed(id)


func collapsed() -> void:
	for i in positions.size():
		if not book.finds.has(i) and field.fell_at(positions[i]):
			_take(i)


func _take(id: int) -> void:
	var kind := kinds[id]
	book.finds[id] = true
	if kind != TUFT:
		if book.finished:
			book.cash += VALUES[kind]
		else:
			book.bonus += VALUES[kind]
		picked_up.emit(kind,VALUES[kind])
	if in_flight.size()>=26 and kind>=SPECIAL_COUNT:
		if shown.has(id):
			shown[id].queue_free()
			shown.erase(id)
		return
	var item := _model(id)
	shown.erase(id)
	var f := Flight.new()
	f.node = item
	f.origin = positions[id]
	f.initial_scale = item.scale.x
	if kind < SPECIAL_COUNT:
		f.rate = 1.24
		f.lift = 1.2
	in_flight.append(f)


func update_nearby(viewer: Vector3, force := false) -> void:
	if not force and last_viewer.distance_squared_to(viewer) < 0.66:
		return
	last_viewer = viewer
	for id in shown.keys():
		if positions[id].distance_squared_to(viewer)>289:
			shown[id].queue_free()
			shown.erase(id)
	for key in bins:
		if (Vector3(key)*BLOCK + Vector3.ONE*2.0).distance_squared_to(viewer)>342.25:
			continue
		for id: int in bins[key]:
			if positions[id].distance_squared_to(viewer)<225:
				_show_if_exposed(id)


func tick(dt: float, eye: Vector3, nozzle: Vector3) -> void:
	refresh -= dt
	if refresh <= 0.0:
		refresh = .18
		update_nearby(eye)
	for i in range(in_flight.size()-1,-1,-1):
		var f := in_flight[i]
		f.t += dt*f.rate
		if f.t>=1:
			f.node.queue_free()
			in_flight.remove_at(i)
		else:
			f.node.rotate_y(dt*6.86)
			f.node.position = f.origin.lerp(nozzle,f.t*f.t) + Vector3.UP*f.lift*sin(f.t*PI)
			f.node.scale = Vector3.ONE * f.initial_scale * (1.0 - pow(f.t,3.0))
