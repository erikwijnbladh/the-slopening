extends Node
## A small bank of real, layered sounds. Motor pitch follows the upgrades.
## Wind, sand and jets are faded loops so long holds have no repeating attack.
const MUSIC := ["checkout","sunburn","low_tide","stratosphere"]
const LOOPS := ["breakers","motor0","motor1","motor2","grains","rattle"]
const EVENTS := [
	"step0","step1","step2","step3","wood0","wood1","wood2","starter",
	"spill","launch","whistle","cash","duck","clack","zip","switch",
	"ratchet","crumble","bell","coin","bonus","pop","surge",
	"tap0","tap1","gulp","cave","ball","bump",
	"ignition","impact","gloop","plip","magma","ice","spark","plug","shutdown"
]
var silent := AudioServer.get_driver_name()=="Dummy" and not OS.has_feature("movie")
var sounds: Dictionary[String,AudioStream] = {}
var beds: Dictionary[String,AudioStreamPlayer] = {}
var pool: Array[AudioStreamPlayer] = []
var radio := AudioStreamPlayer.new()
var rng := RandomNumberGenerator.new()
var ambience := 0.9
var effects := 0.85
var music := 0.45
var _power := 0.0
var _grains := 0.0
var _jet := 0.0
var _whirl := 0.0
var _shore := 0.0
var _active := false
var _events := []
var _rpm := 0
var _fill := 0.0
var _motor_index := 0
var _pool_index := 0
var _track := 0
var _break := 0.0
var _quiet := 0.0
var _playing := false
var _trinket_delay := 0.0
var _last_step := 0
var _tap := 0
var _space := false
var _mute_surf := 0.0
var _previous_track := 0
var hush := false


func _ready() -> void:
	add_child(radio)
	rng.randomize()
	for key in MUSIC + LOOPS + EVENTS:
		sounds[key] = load("res://assets/audio/%s.ogg"%key)
	if silent:
		set_process(false)
		return
	if AudioServer.get_bus_effect_count(0)==0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(0,limit)
	for key in LOOPS:
		var b := AudioStreamPlayer.new()
		b.stream = sounds[key]
		(b.stream as AudioStreamOggVorbis).loop = true
		b.volume_db = -80.0
		add_child(b)
		beds[key] = b
	for i in 16:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		pool.append(voice)
	radio.finished.connect(_next)
	beds.breakers.play()
	_theme(0)


func _theme(track: int) -> void:
	_track = track
	radio.stream = sounds[MUSIC[_track]]
	radio.volume_db = -64
	radio.play()


func orbit(enabled: bool) -> void:
	if _space==enabled:
		return
	_space = enabled
	hush = false
	if silent:
		return
	_break = 0.0
	if _space:
		_previous_track = _track
		_theme(3)
	else:
		_theme(_previous_track)


func _next() -> void:
	_break = rng.randf_range(24.0,52.0) if _playing else 3.2


func _blend(key: String, gain: float, pitch := 1.0) -> void:
	var sound := beds[key]
	if gain <= .00013:
		if sound.playing:
			sound.stop()
		return
	sound.volume_linear = gain
	sound.pitch_scale = pitch
	if not sound.playing:
		sound.play()


func _process(dt: float) -> void:
	if _break>0:
		_break -= dt
		if _break<=0:
			_theme((_track+1)%(MUSIC.size() if _space else MUSIC.size()-1))
	_quiet = move_toward(_quiet,1.0 if _playing else 0.0,dt*1.6)
	for i in range(_events.size()-1,-1,-1):
		var cue: Array = _events[i]
		cue[3] -= dt
		if cue[3] <= 0.0:
			play(cue[0],cue[1],cue[2])
			_events.remove_at(i)
	_trinket_delay = maxf(0.0,_trinket_delay-dt)
	var output := music * lerpf(.8,.52,_quiet)*(1.0-_power*.17)
	radio.volume_linear = lerpf(radio.volume_linear,0.0 if hush else output,1.0-exp(-dt*(6.1 if hush else 2.7)))
	_mute_surf = move_toward(_mute_surf,1.0 if _space else 0.0,dt*1.35)
	_blend("breakers",ambience*lerpf(.26,.64,_shore)*(1.0-_power*.28)*(1.0-_mute_surf))
	_power = move_toward(_power,1.0 if _active else 0.0,dt*(6.4 if _active else 3.7))
	_grains = move_toward(_grains,0.0,dt*(2.85+.44*_rpm))
	_jet = move_toward(_jet,0.0,dt*3.1)
	_whirl = move_toward(_whirl,0.0,dt*.96)
	var pitch := 0.68 + _power * .26 + _rpm * .026 + _fill * .076 + _grains * .031
	var gain := effects*_power*(.27 if _motor_index==0 else .315)
	for i in 3:
		var volume := gain if i==_motor_index else 0.0
		var engine := pitch
		if i==2:
			volume += .47*_jet*effects + .38*_whirl*effects
			engine *= 1.0-_jet*.24+_whirl*.23
		_blend("motor%d"%i,volume,engine)
	var texture := (0.16+0.84*_grains)*_power*effects
	_blend("grains", texture*.59, 0.89+.31*_grains)
	_blend("rattle",effects*_grains*.55,.94+.15*_grains)


func drive(running: bool, tier: int, rpm: int, fullness: float, at: Vector3, flight: bool) -> void:
	_playing = true
	if running and not _active:
		play("starter",.43,1.08)
	_active = running
	_motor_index = 0 if tier<3 else (1 if tier<6 else 2)
	_rpm = rpm
	_fill = fullness
	_shore = smoothstep(13.0,30.5,Vector2(at.x,at.z).length())
	if flight:
		_jet = 1.0


func stop_tool() -> void:
	_playing = false
	_active = false


func play(key: String, gain := .46, pitch := 1.0, delay := 0.0) -> void:
	if silent:
		return
	if delay>0:
		_events.append([key,gain,pitch,delay])
		return
	if effects<=.001:
		return
	var speaker := pool[_pool_index]
	_pool_index = (_pool_index+1)%pool.size()
	speaker.stream = sounds[key]
	speaker.pitch_scale = pitch
	speaker.volume_linear = gain*effects
	speaker.play()


func cut(big: bool, dropped: float) -> void:
	_grains = 1.0
	if big:
		_whirl = 1.0
		play("surge",.81,.78)
		play("spill",.68,1.0,.07)
		play("gulp",.26,.94,.13)
	else:
		_tap = 1-_tap
		var strength := .21-.013*_rpm
		var pitch := rng.randf_range(.81,1.03)+.23*_fill-.083*_motor_index
		play("tap"+str(_tap),strength,pitch)
	if dropped > 0.35:
		play("crumble",.52,rng.randf_range(.85,1.12))
		play("cave",.34,rng.randf_range(.84,1.08))


func pickup(kind: int) -> void:
	if kind==0:
		play("duck",.29)
	elif kind<12 or kind==18:
		play("bell",.47,1.35)
		play("bonus",.4,1.15,.06)
	elif _trinket_delay<=0:
		_trinket_delay = .163
		play("coin" if kind==14 or kind>15 else "pop",.32,rng.randf_range(1.0,1.28))


func sale(value: int) -> void:
	stop_tool()
	if value>0:
		play("spill",.57,1.37)
		play("cash",.66,1.07,.15)
		play("bonus",.52,1.35,.27)
	else:
		play("switch",.39)


func upgrade() -> void:
	play("ratchet",.43,1.42)
	play("clack",.47,1.14,.28)
	play("bell",.27,1.6,.38)


func step(wood: bool, landing := false) -> void:
	_last_step = (_last_step + rng.randi_range(1,2)) % (3 if wood else 4)
	var key := ("wood" if wood else "step")+str(_last_step)
	play(key,.4 if landing else .25,rng.randf_range(.79,.91) if landing else rng.randf_range(.96,1.17))


func silence() -> void:
	set_process(false)
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	_events.clear()
