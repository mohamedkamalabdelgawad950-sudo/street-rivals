extends RefCounted
class_name Assets
## Loads the CC0 PBR texture sets (Poly Haven) from res://textures at runtime.

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := "res://textures/" + name
	# load() resolves the import remap, so the same code works whether the
	# texture sits in the project folder or inside a mounted .pck
	var t: Texture2D = load(path)
	if t == null:
		push_warning("bad texture " + path)
		return null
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
