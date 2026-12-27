extends RefCounted
class_name Assets
## Loads the CC0 PBR texture sets (Poly Haven) from res://textures at runtime.

static var _cache := {}


static func tex(name: String) -> ImageTexture:
	if _cache.has(name):
		return _cache[name]
	var path := "res://textures/" + name
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("missing texture " + path)
		return null
	var img := Image.new()
	var err := img.load_jpg_from_buffer(f.get_buffer(f.get_length()))
	if err != OK:
		push_warning("bad texture " + path)
		return null
	var t := ImageTexture.create_from_image(img)
	_cache[name] = t
	return t


static func pbr(mat: StandardMaterial3D, base: String, triplanar := false, scale := 1.0) -> void:
	var d := tex(base + "_diff.jpg")
	if d:
		mat.albedo_texture = d
	var n := tex(base + "_nor.jpg")
	if n:
		mat.normal_enabled = true
		mat.normal_texture = n
		mat.normal_scale = 1.0
	var a := tex(base + "_arm.jpg")
	if a:
		mat.orm_texture = a
	if triplanar:
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(scale, scale, scale)
