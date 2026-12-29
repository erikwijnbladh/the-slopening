## Run once with godot --headless -s tools/texture.gd if changing the procedural
## materials. A single seamless texture supplies large, small and grain noise.
extends SceneTree


func _initialize() -> void:
	var size := 512
	var soft := FastNoiseLite.new()
	soft.seed = 7386
	soft.frequency = 0.012
	soft.fractal_octaves = 5
	var mid := FastNoiseLite.new()
	mid.seed = 48112
	mid.frequency = 0.062
	mid.fractal_octaves = 3
	var first := soft.get_seamless_image(size, size, false, false, 0.16)
	var second := mid.get_seamless_image(size, size, false, false, 0.15)
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = 8812
	for y in size:
		for x in size:
			img.set_pixel(x, y, Color(first.get_pixel(x, y).r, second.get_pixel(x, y).r, random.randf()))
	var err := img.save_png("res://assets/noise.png")
	quit(err)
