## Editable density field. Positive density is cohesive sand. A one sample halo
## lets adjacent surface-net chunks share vertices without sharing any meshes.
extends RefCounted

const Places := preload("res://src/world/locations.gd")
const SIDE := 12
const NX := SIDE * 14
const NY := SIDE * 5
const NZ := NX
const STEP := 0.36
const HALF := NX * STEP * 0.5
const ORIGIN := Vector3(-HALF, 0.0, -HALF)
const ROW := NX + 3
const PLANE := ROW * (NZ + 3)
const COUNT := PLANE * (NY + 3)
const OFFSET := PLANE + ROW + 1
const PER_UNIT := STEP * STEP * STEP / 255.0
const UP_CHUNK := Vector3i(0, SIDE, 0)

var density := PackedByteArray()
var heights := PackedFloat32Array()
var full: int
var mass: int
var dirty: Dictionary[Vector3i, bool] = {}


## Four overlapping dunes with a gently scalloped shoreline. The boardwalk and
## the sell point sit on the south-east cutout and can never be buried.
static func height(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var edge := 27.1 - r + sin(x * 0.48 + z * 0.34) * 0.68 + sin(z * 0.76 - x * 0.19) * 0.45
	if edge < 0.0:
		return 0.0
	var h := 1.45 + edge * 0.14
	h += 11.6 * exp(-((x - 1.8) ** 2 / 160.0 + (z + 6.0) ** 2 / 124.0))
	h += 6.5 * exp(-((x + 12.5) ** 2 / 54.0 + (z - 4.0) ** 2 / 94.0))
	h += 5.3 * exp(-((x - 13.0) ** 2 / 60.0 + (z - 7.0) ** 2 / 84.0))
	h += 2.7 * exp(-((x + 3.0) ** 2 / 82.0 + (z - 16.0) ** 2 / 35.0))
	h += 0.28 * sin(z * 0.8 - x * 0.43 + 0.7 * sin(x * 0.72)) + 0.15 * sin(x * 1.35 + z * 0.25)
	h = minf(h, edge * 0.49 + 0.028 * pow(maxf(0.0, edge - 3.5), 2))
	var cutout := Vector2(maxf(absf(x - 6.8) - 4.5, 0.0), maxf(22.0 - z, 0.0)).length()
	var t := minf(1.0, absf(h - cutout * 0.72) / 1.15)
	return maxf(0.0, minf(h, cutout * 0.72) - 0.2875 * (1.0 - t) * (1.0 - t))


func generate() -> void:
	density.resize(COUNT)
	density.fill(0)
	heights.resize(PLANE)
	heights.fill(0)
	dirty.clear()
	full = 0
	for z in NZ:
		for x in NX:
			var h := height(x * STEP - HALF, z * STEP - HALF)
			if h <= 0.0:
				continue
			heights[ROW + 1 + x + z * ROW] = h
			var top := mini(NY - 2, ceili(h / STEP))
			var i := OFFSET + x + z * ROW
			for y in range(top + 1):
				var d := clampi(roundi(127.5 + (h / STEP - y) * 157.0), 0, 255)
				density[i] = d
				full += d
				i += PLANE
	# Rooms that cannot be entered contain no saleable sand. Leave a small
	# seam under the render mesh, so an uncovered wall never shows a gap.
	for room: AABB in Places.ROOMS:
		var a := Vector3i(((room.position+Places.POSITIONS[5]-ORIGIN+Vector3.ONE*.12)/STEP).ceil())
		var b := Vector3i(((room.end+Places.POSITIONS[5]-ORIGIN-Vector3.ONE*.12)/STEP).floor())
		for y in range(a.y,b.y+1):
			for z in range(a.z,b.z+1):
				for x in range(a.x,b.x+1):
					var index := OFFSET+x+y*PLANE+z*ROW
					full -= density[index]
					density[index] = 0
	mass = full
	mark_surface()


func restore(data: PackedByteArray) -> bool:
	if data.size() != COUNT:
		return false
	mass = 0
	for i in COUNT:
		if data[i] > density[i]:
			return false
		mass += data[i]
	density = data
	mark_surface()
	return true


func mark_surface() -> void:
	dirty.clear()
	for y in range(0, NY, SIDE):
		for z in range(0, NZ, SIDE):
			for x in range(0, NX, SIDE):
				var base := OFFSET + x + y * PLANE + z * ROW
				var mixed := false
				for dy in range(-1, SIDE + 1):
					for dz in range(-1, SIDE + 1):
						var i := base + dy * PLANE + dz * ROW
						for dx in range(-1, SIDE + 1):
							if (density[i + dx] >= 128) != (density[base] >= 128):
								mixed = true
								break
						if mixed:
							break
					if mixed:
						break
				if mixed:
					dirty[Vector3i(x, y, z)] = true


func cleared() -> float:
	return 1.0 - float(mass) / full


func initial_height(p: Vector3) -> float:
	var q := (p - ORIGIN) / STEP
	var col := ROW + 1 + clampi(roundi(q.x), 0, NX) + clampi(roundi(q.z), 0, NZ) * ROW
	return heights[col]


func value_at(p: Vector3) -> int:
	var q := Vector3i(((p - ORIGIN) / STEP).round())
	if q.x < 0 or q.y < 0 or q.z < 0 or q.x > NX or q.y > NY or q.z > NZ:
		return 0
	return density[OFFSET + q.x + q.z * ROW + q.y * PLANE]


## Smooth sphere subtraction. Return actual removed density, so a glancing pass
## on a rim earns less than a full bite and no sand can be sold twice.
func scoop(at: Vector3, radius: float) -> int:
	var q := (at - ORIGIN) / STEP
	var r := radius / STEP
	var reach := r + 0.82
	var lo := Vector3i((q - Vector3.ONE * reach).ceil()).max(Vector3i.ZERO)
	var hi := Vector3i((q + Vector3.ONE * reach).floor()).min(Vector3i(NX, NY, NZ))
	var delta := 0
	var low := hi
	var high := lo
	for y in range(lo.y, hi.y + 1):
		var yy := (y - q.y) * (y - q.y)
		for z in range(lo.z, hi.z + 1):
			var yz := yy + (z - q.z) * (z - q.z)
			if yz > reach * reach:
				continue
			var base := OFFSET + y * PLANE + z * ROW
			for x in range(lo.x, hi.x + 1):
				var i := base + x
				var old := density[i]
				if old == 0:
					continue
				var d := maxi(0, roundi(127.5 + (sqrt(yz + (x - q.x) * (x - q.x)) - r) * 157.0))
				if d < old:
					density[i] = d
					delta += old - d
					low = low.min(Vector3i(x, y, z))
					high = high.max(Vector3i(x, y, z))
	if delta > 0:
		mass -= delta
		_mark_box(low, high)
	return delta


func _mark_box(low: Vector3i, high: Vector3i) -> void:
	var a := ((low - Vector3i.ONE).max(Vector3i.ZERO) / SIDE) * SIDE
	var b := (high + Vector3i.ONE).min(Vector3i(NX - 1, NY - 1, NZ - 1))
	for y in range(a.y, b.y + 1, SIDE):
		for z in range(a.z, b.z + 1, SIDE):
			for x in range(a.x, b.x + 1, SIDE):
				dirty[Vector3i(x, y, z)] = true
