extends RefCounted
## All prices are whole dollars. Sand earnings accumulate at full precision
## until a sale. The same rules are used by the shop and the simulation tests.

const Sand := preload("res://src/world/sand.gd")
const Contract := preload("res://src/orbit/contract.gd")
enum Part { NOZZLE, BIN, MOTOR, BOOTS, PULSE }
const PARTS := ["Nozzle", "Bin", "Motor", "Boots", "Surge"]
const COSTS := [
	[15, 70, 235, 670, 1850, 4600, 9700, 18600, 32800],
	[12, 35, 90, 225, 540, 1170, 2490, 4970, 9100, 15000, 23000],
	[32, 155, 640, 2160, 7400],
	[95, 690, 3250, 10200],
	[290, 1450, 4900, 12500]
]
const TOOLS := ["Crumb Catcher", "Seat Sweeper", "Sock Thief", "Shop Vac", "Leaf Eater",
		"Pool Pump", "Dune Bug", "Sandstorm", "Jet Intake", "The Undertow"]
const RADII := [0.30, 0.365, 0.435, 0.52, 0.62, 0.745, 0.91, 1.115, 1.42, 2.10]
const CAPACITY := [1.8, 3.2, 5.6, 9.6, 16, 28, 47, 78, 130, 220, 375, 650]
const CADENCE := [0.38, 0.32, 0.27, 0.23, 0.19, 0.155]
const BOOTS := ["Flip-flops", "Springs", "Air jump", "Thrusters", "Free flight"]
const SURGE := [0.0, 1.68, 2.02, 2.45, 3.0]
const SOUVENIRS := 12
const FINAL_AT := 0.96
const SAND_NAMES := ["Dry sand","Amber sand","Red sand","Black sand"]
const RATES := [10.0,13.0,18.0,26.0]

var levels: Array[int] = [0,0,0,0,0]
var cash := 0
var sand_units := 0
var sand_value := 0.0
var bonus := 0
var sold := 0
var sales := 0
var finds := {}
var mascot := -1
var shades := false # Keep the souvenir upgrade across orbital replays.
var target := -1
var records: Array[int] = [0,0,0]
var stamps := {}
var elapsed := 0.0
var finished := false
var pool_shot := false
var best_load := 0
var bursts := 0
var orbit := Contract.new()


func has_hose() -> bool:
	return finished or levels.max()>0


func radius() -> float:
	return RADII[levels[Part.NOZZLE]]


func reach(nozzle: int = levels[Part.NOZZLE], motor: int = levels[Part.MOTOR]) -> float:
	return 4.12 + nozzle * 0.44 + motor * 0.49


func interval() -> float:
	return CADENCE[levels[Part.MOTOR]]


func capacity() -> float:
	return CAPACITY[levels[Part.BIN]]


func amount() -> float:
	return sand_units * Sand.PER_UNIT


func fullness() -> float:
	return minf(1.0, amount() / capacity())


func pulse_radius() -> float:
	return radius() * SURGE[levels[Part.PULSE]]


func recharge(tier: int = levels[Part.PULSE]) -> float:
	return 10.0 - tier


func price(part: int) -> int:
	if part < 0 or part >= PARTS.size() or levels[part] >= COSTS[part].size():
		return -1
	return COSTS[part][levels[part]]


func description(part: int) -> String:
	var i := levels[part]
	if price(part) < 0:
		return "Fully upgraded"
	match part:
		Part.NOZZLE:
			return "%s   ·   %d → %d cm cut" % [TOOLS[i+1], roundi(RADII[i]*200), roundi(RADII[i+1]*200)]
		Part.BIN:
			return "Carry %s → %s m³ per trip" % [str(CAPACITY[i]),str(CAPACITY[i+1])]
		Part.MOTOR:
			return "%d%% faster   ·   +0.5 m reach" % roundi((CADENCE[i]/CADENCE[i+1]-1)*100)
		Part.BOOTS:
			return ["Run, jump & warp back to your dig", "Jump again in the air", "Hold jump to lift off", "Fly without running out of thrust"][i]
		Part.PULSE:
			return ["Unlock a charged blast of suction","Double-width power surge","Wider blast with faster recharge","Triple-width power surge"][i]
	return ""


func buy(part: int) -> bool:
	var cost := price(part)
	if finished or cost < 0 or cash < cost:
		return false
	cash -= cost
	if target==part:
		target = -1
	levels[part] += 1
	return true


## Keep rounding from announcing the sweep (or an empty beach) early.
static func progress_text(ratio: float, digits := 1) -> String:
	var pct := clampf(ratio,0.0,1.0)*100.0
	if pct>0.0 and pct<.1:
		# The first handful can be smaller than one thousandth of a percent.
		# Keep the guide and the saved beach in step with the live counter.
		if pct<.0005:
			return "<0.001%"
		digits = maxi(digits,3)
	if ratio<1.0:
		var next := FINAL_AT if ratio<FINAL_AT else 1.0
		pct = minf(pct,next*100.0-pow(10.0,-digits))
	return "%.*f%%"%[digits,pct]


static func grade(depth: float) -> int:
	return 0 if depth < .75 else (1 if depth < 3.0 else (2 if depth < 7.0 else 3))


func add_sand(units: int, depth: float) -> void:
	var rate: float = RATES[grade(depth)]
	sand_units += units
	sand_value += units * Sand.PER_UNIT * rate


func appraise() -> int:
	return bonus + (maxi(1, roundi(sand_value)) if sand_units > 0 else 0)


func shortfall() -> int:
	return maxi(0,price(target)-cash-appraise()) if target>=0 else 0


func sell() -> int:
	var gain := appraise()
	if gain <= 0:
		return 0
	# A final scoop may crest the line. It is always paid for in full.
	cash += gain
	sales += 1
	best_load = maxi(best_load, gain)
	sold += sand_units
	sand_units = 0
	sand_value = 0.0
	bonus = 0
	return gain


func earnings() -> int:
	var total := cash
	for i in levels.size():
		for j in levels[i]:
			total += COSTS[i][j]
	return total


static func dollars(value: int) -> String:
	var s := str(value)
	var pos := s.length() - 3
	while pos > 0:
		s = s.insert(pos, ",")
		pos -= 3
	return "$" + s


func to_dict() -> Dictionary:
	return {
		"levels": levels.duplicate(), "cash": cash, "sand_units": sand_units,
		"sand_value": sand_value, "bonus": bonus, "sales": sales, "sold": sold,
		"finds": finds.duplicate(), "mascot": mascot, "target": target, "shades": shades,
		"records": records.duplicate(), "stamps": stamps.duplicate(), "elapsed": elapsed,
		"finished": finished, "pool_shot": pool_shot, "best_load": best_load, "bursts": bursts,
		"orbit": orbit.snapshot()
	}


func load_dict(data: Dictionary) -> bool:
	var ranks = data.get("levels")
	if not ranks is Array or ranks.size() != PARTS.size():
		return false
	for i in PARTS.size():
		if typeof(ranks[i]) != TYPE_INT or ranks[i] < 0 or ranks[i] > COSTS[i].size():
			return false
	for key in ["cash","sand_units","bonus","sales","sold","best_load","bursts"]:
		if typeof(data.get(key)) != TYPE_INT or data[key] < 0:
			return false
	for key in ["sand_value","elapsed"]:
		if typeof(data.get(key)) != TYPE_FLOAT or not is_finite(data[key]) or data[key] < 0:
			return false
	if typeof(data.get("finished")) != TYPE_BOOL or typeof(data.get("pool_shot",false)) != TYPE_BOOL:
		return false
	for key in ["finds","stamps"]:
		if not data.get(key) is Dictionary:
			return false
		for id in data[key]:
			if typeof(id) != TYPE_INT or typeof(data[key][id]) != TYPE_BOOL:
				return false
	var goal = data.get("target",-1)
	if typeof(goal)!=TYPE_INT or goal < -1 or goal>=PARTS.size():
		return false
	if goal>=0 and (data.finished or ranks[goal]>=COSTS[goal].size()):
		return false
	if typeof(data.get("shades",false)) != TYPE_BOOL:
		return false
	var fitted = data.get("mascot",-1)
	if typeof(fitted)!=TYPE_INT or fitted < -1 or fitted>=SOUVENIRS or (fitted>=0 and not data.finds.has(fitted)):
		return false
	var scores = data.get("records",[0,0,0])
	if not scores is Array or scores.size()!=3:
		return false
	for score in scores:
		if typeof(score)!=TYPE_INT or score<0 or (score>0 and not data.finished):
			return false
	# Old saves predate the orbital route. A new beach always gets a
	# fresh contract, even if the previous slot had already left Earth.
	var contract := Contract.new()
	if data.has("orbit"):
		if not data.orbit is Dictionary or not contract.restore(data.orbit):
			return false
		if contract.entered and not data.finished and ranks.max()==0:
			return false
	orbit = contract
	levels.assign(ranks)
	records.assign(scores)
	for key in to_dict():
		if key not in ["levels","records","orbit"]:
			set(key, data.get(key,-1 if key in ["mascot","target"] else false))
	return true
