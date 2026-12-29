extends RefCounted

const Controls := preload("res://src/play/controls.gd")
const Storage := preload("res://src/play/storage.gd")
const NAMES := ["Music", "Sound effects", "Waves", "Look speed", "Invert vertical look",
		"Vacuum trigger", "Camera motion", "Field of view", "Shadows & smoothing", "Display"]
const MAXIMA := [20,20,20,24,1,1,2,12,2,1]
const DEFAULTS := [9,17,18,8,0,0,2,6,1,0]

var values: Array[int] = []
var keys := Controls.KEYS.duplicate()
var slot := 0
var path := Storage.directory.path_join("options.cfg")


func _init() -> void:
	values.assign(DEFAULTS)


func read() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var index = cfg.get_value("game","slot",0)
	if index is int:
		slot = clampi(index,0,2)
	for i in values.size():
		var v = cfg.get_value("settings",NAMES[i],DEFAULTS[i])
		if v is int:
			values[i] = clampi(v,0,MAXIMA[i])
	var saved := {}
	for action in Controls.KEYS:
		saved[action] = cfg.get_value("keys",action,Controls.KEYS[action])
	keys = saved if Controls.valid(saved) else Controls.KEYS.duplicate()


## A conflict swaps the two keys when both actions can still be used.
## Do not strand an essential action when assigning an optional trigger.
func bind(action: String, code: int) -> String:
	if not Controls.allowed(action,code):
		return "That key is reserved. Try a different one."
	if keys[action]==code:
		return ""
	if code:
		var other = keys.find_key(code)
		if other:
			if not Controls.allowed(other,keys[action]):
				return "Already used for %s. Choose another key."%Controls.LABELS[other].to_lower()
			keys[other] = keys[action]
	keys[action] = code
	return ""


func write() -> bool:
	var folder := DirAccess.open(path.get_base_dir())
	if not folder:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("game","slot",slot)
	for i in values.size():
		cfg.set_value("settings",NAMES[i],values[i])
	for action in keys:
		cfg.set_value("keys",action,keys[action])
	var name := path.get_file()
	if cfg.save(path+".tmp")!=OK:
		return false
	return folder.rename(name+".tmp",name)==OK


func label(i: int) -> String:
	match i:
		0,1,2:
			return "%d%%" % (values[i]*5)
		3:
			return "%d%%" % (20+values[i]*10)
		4:
			return "On" if values[i] else "Off"
		5:
			return "Toggle" if values[i] else "Hold"
		6:
			return ["Still","Reduced","Full"][values[i]]
		7:
			return "%d°"%(55+values[i]*3)
		8:
			return ["Low","Medium","High"][values[i]]
		9:
			return "Fullscreen" if values[i] else "Windowed"
	return ""


func adjust(index: int, step: int) -> void:
	var limit: int = MAXIMA[index]
	if limit<=2:
		values[index] = posmod(values[index]+step,limit+1)
	else:
		values[index] = clampi(values[index]+step,0,limit)


func apply_player(player) -> void:
	player.sensitivity = (20+values[3]*10)/100.0
	player.invert_y = values[4] != 0
	player.bob = [0.0,0.35,1.0][values[6]]
	player.set_view_angle(55+values[7]*3)


func apply(game, graphics := true, window := true) -> void:
	game.sound.music = values[0]/20.0
	game.sound.effects = values[1]/20.0
	game.sound.ambience = values[2]/20.0
	apply_player(game.player)
	game.shop.motion = game.player.bob
	if graphics:
		var quality := values[8]
		var viewport: Viewport = game.get_viewport()
		viewport.mesh_lod_threshold = [1.65,1.0,.8][quality]
		viewport.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
		game.island.sun.directional_shadow_mode = [
			DirectionalLight3D.SHADOW_ORTHOGONAL,
			DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][quality]
		game.island.sun.directional_shadow_max_distance = [25.0,40.0,58.0][quality]
		game.island.sun.directional_shadow_split_1 = .225 if quality==1 else .093
		game.island.sun.directional_shadow_blend_splits = quality>0
		RenderingServer.directional_shadow_atlas_set_size([1024,2048,4096][quality],true)
	if window and DisplayServer.get_name()!="headless":
		var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if full != bool(values[9]):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values[9] else DisplayServer.WINDOW_MODE_WINDOWED)
