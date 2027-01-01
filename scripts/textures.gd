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


## Facade for the Egyptian coastal blocks: a flat wall colour, a row of
## windows with frames, a balcony band with a railing, and an AC unit here and
## there. variant picks the wall colour so the street is not one grey mass.
static func facade(variant: int) -> ImageTexture:
	var walls := [
		Color(0.86, 0.84, 0.79),   # whitewashed
		Color(0.76, 0.68, 0.53),   # sand beige
		Color(0.70, 0.55, 0.41),   # ochre
		Color(0.78, 0.62, 0.60),   # faded pink
	]
	var wall: Color = walls[variant % walls.size()]
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + variant
	for y in h:
		for x in w:
			img.set_pixel(x, y, wall.darkened(rng.randf() * 0.06))
	# one floor = 32 px: windows on the left, balcony on the right
	for floor in 4:
		var fy := floor * 32
		# window openings
		for k in 3:
			var wx := 6 + k * 20
			for y in range(fy + 6, fy + 22):
				for x in range(wx, wx + 14):
					var shade := 0.06 + 0.04 * float((x + y) % 3)
					img.set_pixel(x, y, Color(shade, shade * 1.15, shade * 1.35))
			# frame
			for x in range(wx - 1, wx + 15):
				img.set_pixel(x, fy + 5, wall.darkened(0.35))
				img.set_pixel(x, fy + 22, wall.darkened(0.35))
		# balcony slab + railing
		for x in w:
			img.set_pixel(x, fy + 24, wall.darkened(0.45))
			img.set_pixel(x, fy + 25, wall.darkened(0.25))
		for x in range(0, w, 3):
			img.set_pixel(x, fy + 21, wall.darkened(0.3))
		# an AC unit on some floors
		if floor % 2 == 0:
			for y in range(fy + 10, fy + 18):
				for x in range(96, 110):
					img.set_pixel(x, y, Color(0.78, 0.78, 0.76))
	return ImageTexture.create_from_image(img)


## Pavement / sidewalk slab pattern.
static func pavement() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for y in size:
		for x in size:
			var g := 0.52 + rng.randf() * 0.05
			if x % 16 == 0 or y % 16 == 0:
				g = 0.44
			img.set_pixel(x, y, Color(g, g * 0.98, g * 0.94))
	return ImageTexture.create_from_image(img)
