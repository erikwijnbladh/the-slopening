extends Node

const Terrain := preload("res://src/world/terrain.gd")
const Island := preload("res://src/world/island.gd")
const TradingPost := preload("res://src/world/trading_post.gd")
const Vacuum := preload("res://src/effects/vacuum.gd")
const Player := preload("res://src/play/player.gd")
const Controls := preload("res://src/play/controls.gd")

var island := Island.new()
var terrain := Terrain.new()
var post := TradingPost.new()
var vacuum := Vacuum.new()
var player := Player.new()
var testing := false
var cooldown := 0.0


func _ready() -> void:
	Controls.setup()
	add_child(island)
	island.build()
	add_child(terrain)
	terrain.build()
	add_child(post)
	add_child(player)
	player.camera.add_child(vacuum)
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.look(event.screen_relative * player.sensitivity * 0.0021)
		vacuum.sway = (vacuum.sway + event.screen_relative * 0.001).limit_length(0.14)


func _physics_process(dt: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not testing:
		return
	player.move_player(dt)
	vacuum.tick(dt, player, Input.is_action_pressed("vacuum"), terrain.field.cleared() * 1000)
	cooldown -= dt
	if Input.is_action_pressed("vacuum") and cooldown <= 0.0:
		var hit := player.aim(3.65)
		if hit and hit.collider.collision_layer == Terrain.SAND_LAYER:
			terrain.field.scoop(hit.position - player.camera.global_basis.z * 0.06, 0.36)
			cooldown = 0.26
