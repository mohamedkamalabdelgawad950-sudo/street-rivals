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
		Color(0.88, 0.86, 0.81),   # whitewashed
		Color(0.78, 0.70, 0.55),   # sand beige
		Color(0.72, 0.57, 0.43),   # ochre
		Color(0.80, 0.64, 0.62),   # faded pink
	]
	var wall: Color = walls[variant % walls.size()]
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + variant
	# plaster: base colour with a fine mottle, so a flat wall is not one value
	var noise := FastNoiseLite.new()
	noise.seed = 900 + variant
	noise.frequency = 0.06
	for y in h:
		for x in w:
			var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			img.set_pixel(x, y, wall.darkened(rng.randf() * 0.05 + n * 0.07))
	# four floors of 64 px: window with a reveal, sill shadow, balcony, floor line
	for floor in 4:
		var fy := floor * 64
		# floor separator
		for x in w:
			img.set_pixel(x, fy + 62, wall.darkened(0.16))
			img.set_pixel(x, fy + 63, wall.darkened(0.05))
		for k in 2:
			var wx := 16 + k * 118
			var ww := 96
			var wh := 40
			# the recess: shadow on the left and top, light on the right
			for y in range(fy + 10, fy + 10 + wh):
				for x in range(wx, wx + ww):
					var d := float(x - wx) / float(ww)
					var glass := Color(0.05, 0.06, 0.08).lerp(Color(0.16, 0.19, 0.24), d)
					# a band of sky reflection in the upper third
					if y < fy + 24:
						glass = glass.lerp(Color(0.42, 0.52, 0.62), 0.45)
					img.set_pixel(x, y, glass)
			for y in range(fy + 10, fy + 10 + wh):
				img.set_pixel(wx - 1, y, wall.darkened(0.30))
				img.set_pixel(wx + ww, y, wall.lightened(0.12))
			for x in range(wx - 2, wx + ww + 2):
				img.set_pixel(x, fy + 8, wall.darkened(0.26))
				img.set_pixel(x, fy + 9, wall.lightened(0.10))
			# frame and mullion
			for y in range(fy + 10, fy + 10 + wh):
				for x in [wx + 47, wx + 48]:
					img.set_pixel(x, y, Color(0.80, 0.79, 0.75))
			# sill and the shadow it throws on the wall
			for x in range(wx - 4, wx + ww + 4):
				img.set_pixel(x, fy + 10 + wh, Color(0.90, 0.89, 0.85))
				img.set_pixel(x, fy + 11 + wh, wall.darkened(0.22))
			# shutters on alternate windows
			if (floor + k) % 3 == 0:
				for y in range(fy + 12, fy + 10 + wh - 4):
					for x in range(wx + 2, wx + 12):
						img.set_pixel(x, y, Color(0.30, 0.36, 0.30))
					for x in range(wx + ww - 12, wx + ww - 2):
						img.set_pixel(x, y, Color(0.30, 0.36, 0.30))
		# balcony slab across the floor, with a railing of vertical bars
		for x in w:
			img.set_pixel(x, fy + 54, Color(0.62, 0.61, 0.57))
			img.set_pixel(x, fy + 55, Color(0.44, 0.43, 0.40))
			img.set_pixel(x, fy + 56, wall.darkened(0.10))
		for x in range(6, w - 6, 7):
			for y in range(fy + 44, fy + 54):
				img.set_pixel(x, y, Color(0.34, 0.34, 0.32))
		for x in range(6, w - 6):
			img.set_pixel(x, fy + 43, Color(0.34, 0.34, 0.32))
		# an AC unit under alternate windows
		if floor % 2 == 1:
			for y in range(fy + 34, fy + 50):
				for x in range(216, 244):
					img.set_pixel(x, y, Color(0.82, 0.82, 0.80))
			for x in range(218, 242, 3):
				for y in range(fy + 36, fy + 48):
					img.set_pixel(x, y, Color(0.62, 0.62, 0.60))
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


## A palm frond: leaflets along a rachis, alpha everywhere else. Scissor-tested
## so it sorts with the rest of the foliage and stays cheap.
static func frond() -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in w:
		var u := float(x) / float(w - 1)
		var env := pow(sin(PI * clampf(u * 0.94 + 0.03, 0.0, 1.0)), 0.55)
		var half := env * 0.47
		for y in h:
			var v := float(y) / float(h - 1)
			var dv := absf(v - 0.5)
			if dv > half:
				continue
			var band := fposmod(u * 13.0, 1.0)
			var gap := 0.16 + 0.10 * env
			if dv > 0.10 and (band < gap * 0.5 or band > 1.0 - gap * 0.5):
				continue
			var shade := 0.72 + 0.28 * (1.0 - dv / maxf(half, 0.001))
			img.set_pixel(x, y, Color(0.10 + 0.10 * shade, 0.30 + 0.16 * shade, 0.09 + 0.06 * shade, 1.0))
	for x in w:
		for y in range(h / 2 - 1, h / 2 + 2):
			img.set_pixel(x, y, Color(0.34, 0.30, 0.18, 1.0))
	return ImageTexture.create_from_image(img)


static func sand() -> ImageTexture:
	return _noise_tex(256, 0.09, 21, Color(0.70, 0.62, 0.45), 0.13)


## Soft contact shadow: a dark blob that fades out, laid flat under a car so the
## car reads as touching the road even when the sun is low and the cast shadow
## is thrown far to one side.
static func contact_shadow() -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.5)
	for y in sz:
		for x in sz:
			var d := Vector2(x - c.x, y - c.y).length() / (sz * 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * 0.78
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
	return ImageTexture.create_from_image(img)
