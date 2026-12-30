extends RefCounted
## The shack pays for a world in millions of dollars. Only the orbital
## machine takes those cheques. Each new job needs a much bigger tool.
## Damage, sales and tool purchases all use integers.

const Grid := preload("res://src/orbit/grid.gd")
const Cosmos := preload("res://src/orbit/cosmos.gd")
enum Body { EARTH, SATURN, SUN }
enum Part { NOZZLE, BIN, MOTOR, SURGE }

const NAMES := ["Earth","Saturn","Sun"]
const DIAMETERS := [12742,116460,1392700]
const PARTS := ["Wider nozzle","Bigger bin","Turbo motor","Power surge"]
const STRATA := 3
const RADII := [1.0,.805,.605,.40]
const TOTAL := Grid.COUNT*STRATA
const FINISH := 28883 # 94% of the shell. Skip hunting for the last few specks.
const RINGS := 80
const TIER_LIMIT := [5,4,3,2]
# Each new assignment includes a free adapter. Widths are kilometres.
const WIDTH := [
	[264,496,857,1130,1760,2830],
	[5070,6460,8870,12600,18300,26900],
	[69400,91000,117000,162000,243000,383000]
]
const CAPACITY := [36,83,164,338,640, 810,1050,1320,1570, 1870,2300,2850,3510]
const INTERVAL := [.33,.285,.237,.20, .178,.157,.14, .127,.112,.094]
const PULSE := [0.0,2.4,3.2, 3.85,4.35, 4.85,5.4]
const COSTS := [
	[36,268,1310,4110,15750, 64000,137000,320000,545000,810000,
			3780000,10600000,22300000,44700000,68500000],
	[29,164,840,7380, 38700,156000,282000,592000, 3210000,6550000,21700000,43500000],
	[75,925,8900, 80500,251000,723000, 6640000,19100000,55500000],
	[410,6500, 177000,563000, 14000000,39800000]
]
const REMAINS := ["Beach ball","Pool float","Rubber duck"]
const RATES := [[1,2,4],[73,173,358],[6200,14300,28800]]
const LAYERS := [
	["Seawater","Continental crust","Polar ice","Mantle","Molten gold"],
	["Cloud bands","Ammonia ice","Polar storm","Liquid hydrogen","Diamond rain"],
	["Sunshine","Sunspot","Solar flare","White heat","Star dust"]
]

var body := Body.EARTH
var depth := PackedByteArray()
var rings := PackedByteArray()
var ranks: Array[int] = [0,0,0,0]
var cash := 0
var cargo := 0
var pay := 0
var removed := 0
var sales := 0
var pulls := 0
var relics := 0
var elapsed := 0.0
var orientation := Quaternion.IDENTITY
var zoom := 0.0
var active := false
var entered := false
var charge := 1.0
var finished := false # All three solar contracts paid.
var cosmos := Cosmos.new()
var stage_time := 0.0
var times: Array[float] = []


func _init() -> void:
	_new_world()


func _new_world() -> void:
	depth.resize(Grid.COUNT)
	depth.fill(0)
	rings.resize(RINGS)
	rings.fill(0)
	removed = 0
	stage_time = 0.0
	zoom = 0.0
	charge = 1.0
	# Frame Africa and the Mediterranean, then the rings at a tilted angle.
	var spin := Basis(Vector3.UP,deg_to_rad([-12.0,61.0,163.0][body]))
	var tilt := Basis(Vector3.RIGHT,deg_to_rad([18.0,17.0,-7.0][body]))
	var bank := Basis(Vector3.BACK,deg_to_rad([-13.5,18.3,-17.0][body]))
	orientation = (bank*tilt*spin).get_rotation_quaternion()


func complete() -> bool:
	return cosmos.phase==Cosmos.Phase.CLEAN


func extend() -> bool:
	if not finished or not cosmos.next():
		return false
	zoom = 0.
	charge = 1.
	stage_time = 0.
	var tilt := Quaternion(Vector3.RIGHT,deg_to_rad(49.0 if cosmos.phase==Cosmos.Phase.MILKY_WAY else 13.))
	var spin := Quaternion(Vector3.BACK,-1.34 if cosmos.phase==Cosmos.Phase.MILKY_WAY else .0)
	orientation = (Quaternion(Vector3.BACK,deg_to_rad(17.5))*tilt*spin).normalized()
	return true


func menu_label() -> String:
	if complete():
		return "Orbital report"
	if cosmos.live():
		return "Resume deep space"
	if finished:
		return "Beyond the Sun"
	return "Resume orbit" if entered else "Launch into orbit"


func save_label() -> String:
	var minutes := int(elapsed/60.)
	if complete():
		return "Universe clean   ·   %d min in space"%minutes
	if cosmos.live():
		return "%s   ·   %s   ·   %d min in space"%[
				Cosmos.NAMES[cosmos.phase],progress_text(),minutes]
	if finished:
		return "Beyond the Sun   ·   %d min in space"%minutes
	return "%s   ·   %s   ·   %d min in space"%[NAMES[body],progress_text(),minutes]


func progress_text() -> String:
	# A single tile is 0.003% of Earth. Count the first few dozen cuts
	# individually, then shorten the label. Truncate so the display never
	# promises a final pull while the world is still below the threshold.
	var ratio := cosmos.progress() if cosmos.live() else progress()
	var digits := 3 if ratio<.001 and ratio>0. else (2 if ratio<.01 and ratio>0. else 1)
	var scale := pow(10.,digits)
	return "%.*f%%"%[digits,floorf(ratio*100.*scale)/scale]


func progress() -> float:
	return float(removed)/TOTAL


func final_pull() -> bool:
	return removed>=FINISH and not finished


func diameter(rank: int = ranks[Part.NOZZLE]) -> int:
	return WIDTH[body][maxi(0,rank-body*TIER_LIMIT[Part.NOZZLE])]


func interval() -> float:
	return INTERVAL[ranks[Part.MOTOR]]


func capacity() -> int:
	return CAPACITY[ranks[Part.BIN]]


func fullness() -> float:
	return minf(1.0,float(cargo)/capacity())


func radius() -> float:
	return float(diameter())/DIAMETERS[body]


func pulse() -> float:
	return PULSE[ranks[Part.SURGE]]


func recharge() -> float:
	return 8.0-.71*ranks[Part.SURGE]


func price(part: int) -> int:
	if finished or part<0 or part>=PARTS.size():
		return -1
	var rank := ranks[part]
	return -1 if rank>=(body+1)*TIER_LIMIT[part] else COSTS[part][rank]


func buy(part: int) -> bool:
	var amount := price(part)
	if amount<0 or cash<amount:
		return false
	ranks[part] += 1
	cash -= amount
	return true


func description(part: int) -> String:
	if price(part)<0:
		return "Fully upgraded" if body==Body.SUN else "Next size at "+NAMES[body+1]
	var i := ranks[part]+1
	match part:
		Part.NOZZLE:
			return "%s → %s km wide"%[commas(diameter()),commas(diameter(i))]
		Part.BIN:
			return "%s → %s pieces"%[commas(capacity()),commas(CAPACITY[i])]
		Part.MOTOR:
			return "%d%% faster suction"%roundi(100*(interval()/INTERVAL[i]-1.0))
		Part.SURGE:
			return "Unlock a burst of suction" if i==1 else "%.1f× width   ·   %.1fs charge"%[PULSE[i],8.0-.71*i]
	return ""


func next_upgrade() -> int:
	var lowest := -1
	for part in PARTS.size():
		var cost := price(part)
		if cost>0 and (lowest<0 or cost<lowest):
			lowest = cost
	return lowest


func auto_sell() -> int:
	# Leave the motor running through full bins between purchases. A
	# player ready to buy gets the usual prompt and picks the part.
	if finished or final_pull() or cargo<capacity():
		return 0
	var cost := next_upgrade()
	if cost>0 and cash+pay>=cost:
		return 0
	return sell()


func sell() -> int:
	var gain := pay
	if gain>0:
		cash += gain
		cargo = 0
		pay = 0
		sales += 1
	return gain


func take_tile(id: int, rarity: int) -> int:
	var layer := depth[id]
	if layer>=STRATA or finished:
		return 0
	var gain: int = RATES[body][layer]*rarity
	depth[id] = layer+1
	pay += gain
	cargo += 1
	removed += 1
	return gain


func take_ring(id: int) -> int:
	if body!=Body.SATURN or rings[id] or finished:
		return 0
	rings[id] = 1
	var gain := 1800
	pay += gain
	cargo += 1
	return gain


func settle() -> bool:
	if not final_pull():
		return false
	for id in Grid.COUNT:
		while depth[id]<STRATA:
			take_tile(id,1)
	if body==Body.SATURN:
		for id in RINGS:
			take_ring(id)
	sell()
	times.append(stage_time)
	relics += 1
	finished = body==Body.SUN
	if not finished:
		body += 1
		# A player who spent nothing can still keep up with the new scale.
		for i in PARTS.size():
			ranks[i] = body*TIER_LIMIT[i]
		_new_world()
	return true


static func commas(value: int) -> String:
	var s := str(value)
	var pos := s.length()-3
	while pos>0:
		s = s.insert(pos,",")
		pos -= 3
	return s


static func money(value: int) -> String:
	return "$"+commas(value)+"M" if value else "$0"


static func duration(seconds: float) -> String:
	return "%d:%02d"%[int(seconds)/60,int(seconds)%60]


func snapshot() -> Dictionary:
	return {
		"body":body, "depth":depth.duplicate(), "rings":rings.duplicate(),
		"ranks":ranks.duplicate(), "cash":cash, "cargo":cargo, "pay":pay,
		"sales":sales, "pulls":pulls, "elapsed":elapsed, "stage_time":stage_time,
		"times":times.duplicate(), "orientation":orientation, "zoom":zoom,
		"active":active, "entered":entered, "finished":finished, "charge":charge,
		"cosmos":cosmos.snapshot()
	}


func restore(data: Dictionary) -> bool:
	for key in ["body","cash","cargo","pay","sales","pulls"]:
		if typeof(data.get(key))!=TYPE_INT or data[key]<0 or data[key]>10000000000:
			return false
	for key in ["active","entered","finished"]:
		if typeof(data.get(key))!=TYPE_BOOL:
			return false
	if data.body>Body.SUN or (data.finished and data.body!=Body.SUN):
		return false
	if data.active and not data.entered:
		return false
	for key in ["elapsed","stage_time","zoom","charge"]:
		if not _valid_time(data.get(key)):
			return false
	if data.stage_time>data.elapsed or data.zoom>1.0 or data.charge>1.0:
		return false
	if not data.get("times") is Array or data.times.size()!=data.body+int(data.finished):
		return false
	for t in data.times:
		if not _valid_time(t):
			return false
	var q = data.get("orientation")
	if not q is Quaternion or not q.is_finite() or not q.is_normalized():
		return false
	if not data.get("ranks") is Array or data.ranks.size()!=PARTS.size():
		return false
	for i in PARTS.size():
		var grade = data.ranks[i]
		if not grade is int or grade<data.body*TIER_LIMIT[i] or grade>(data.body+1)*TIER_LIMIT[i]:
			return false
	if not data.get("depth") is PackedByteArray or data.depth.size()!=Grid.COUNT:
		return false
	if not data.get("rings") is PackedByteArray or data.rings.size()!=RINGS:
		return false
	var total := 0
	for d in data.depth:
		if d>STRATA:
			return false
		total += d
	var scooped := 0
	for r in data.rings:
		if r>1 or (r and data.body!=Body.SATURN):
			return false
		scooped += r
	if data.cargo>total+scooped or (data.cargo==0)!=(data.pay==0):
		return false
	if data.finished and (total!=TOTAL or data.cargo):
		return false
	var last := Cosmos.new()
	if data.has("cosmos"):
		if not data.cosmos is Dictionary or not last.restore(data.cosmos):
			return false
		if last.time>data.elapsed or (not data.finished and last.phase!=Cosmos.Phase.DOCKED):
			return false
	cosmos = last
	body = data.body
	depth = data.depth.duplicate()
	rings = data.rings.duplicate()
	ranks.assign(data.ranks)
	times.assign(data.times)
	relics = times.size()
	removed = total
	for key in ["cash","cargo","pay","sales","pulls","elapsed","stage_time","zoom",
			"orientation","active","entered","finished","charge"]:
		set(key,data[key])
	return true


static func _valid_time(value) -> bool:
	return typeof(value)==TYPE_FLOAT and is_finite(value) and value>=0.0 and value<1.0e10
