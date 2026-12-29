## Keep the crosshair free for every tool and field of view. Work in a
## projection normalized to the 900-unit height of the HUD.
extends SceneTree

const Game := preload("res://src/main.gd")


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var game := Game.new()
	game.testing = true
	root.add_child(game)
	await physics_frame
	var player := game.player
	var v := game.vacuum
	var center := root.get_visible_rect().size*.5
	var worst := INF
	var drift := 0.0
	for tier in 10:
		v.equip(tier,false)
		var base := Vector2.ZERO
		for fov in [55,73,91]:
			player.set_view_angle(fov)
			v.tick(.5,player,true,0)
			var screen := player.camera.unproject_position(v.mouth())-center
			if fov==55:
				base = screen
			else:
				drift = maxf(drift,base.distance_to(screen)*450.0/center.y)
			var vertices: PackedVector3Array = v.nozzle.mesh.surface_get_arrays(0)[0]
			for point in vertices:
				var pos := player.camera.unproject_position(v.nozzle.to_global(point))-center
				worst = minf(worst,pos.length()*450.0/center.y)
	var toy_clearance := INF
	for id in Game.Finds.SPECIAL_COUNT:
		v.mascot.fit(id)
		for tier in [0,5,9]:
			v.equip(tier,false)
			for fov in [55,91]:
				player.set_view_angle(fov)
				v.tick(.02,player,true,.5)
				var model := v.mascot.model
				for corner in 8:
					var pt := model.to_global(model.get_aabb().get_endpoint(corner))
					var offset := player.camera.unproject_position(pt)-center
					toy_clearance = minf(toy_clearance,offset.x*450.0/center.y)
	worst = minf(worst,toy_clearance)
	print("Tip projection drift %.1f px. Minimum reticle clearance %.1f px."%[drift,worst])
	quit(0 if worst>=32 and drift<7 else 1)
