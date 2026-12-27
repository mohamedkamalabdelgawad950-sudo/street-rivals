extends RefCounted
class_name GameTextures
## Procedural textures generated at runtime (no image assets in the project).

static func _noise_tex(size: int, freq: float, seed_v: int, base: Color, contrast: float, repeat := Vector2(1, 1)) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = freq
	noise.fractal_octaves = 4
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var v := clampf(base.r + (n - 0.5) * contrast, 0.0, 1.0)
			var g := clampf(base.g + (n - 0.5) * contrast, 0.0, 1.0)
			var b := clampf(base.b + (n - 0.5) * contrast, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, g, b))
	return ImageTexture.create_from_image(img)


static func asphalt() -> ImageTexture:
	var t := _noise_tex(128, 0.06, 3, Color(0.22, 0.23, 0.25), 0.16)
	return t


static func concrete() -> ImageTexture:
	return _noise_tex(64, 0.05, 9, Color(0.55, 0.56, 0.6), 0.2)


static func windows() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.12
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var cell := 8
	for y in size:
		for x in size:
			var cx := int(x / cell)
			var cy := int(y / cell)
			var lit := noise.get_noise_2d(float(cx) * 3.0, float(cy) * 3.0)
			var in_window := (x % cell) > 1 and (x % cell) < cell - 2 and (y % cell) > 1 and (y % cell) < cell - 2
			if in_window and lit > 0.05:
				var warm := lit > 0.3
				img.set_pixel(x, y, Color(1.0, 0.86, 0.6) if warm else Color(0.6, 0.78, 1.0))
			else:
				img.set_pixel(x, y, Color(0.16, 0.17, 0.2))
	return ImageTexture.create_from_image(img)


static func puff(size := 64) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	var r := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c) / r
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
