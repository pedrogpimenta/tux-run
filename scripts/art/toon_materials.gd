class_name ToonMaterials
extends RefCounted
## Shared materials built on assets/shaders/toon_palette.gdshader. Every
## mesh uses one of these two so the whole scene batches into a handful
## of materials.

const PALETTE := preload("res://assets/art/palette/palette.png")
const TOON := preload("res://assets/shaders/toon_palette.gdshader")
const BLOB := preload("res://assets/shaders/blob_shadow.gdshader")

static var _solid: ShaderMaterial
static var _glow: ShaderMaterial
static var _blob: ShaderMaterial


static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = _make(0.0, 0.3)
	return _solid


static func glow() -> ShaderMaterial:
	if _glow == null:
		_glow = _make(0.9, 0.5)
	return _glow


static func blob_shadow() -> ShaderMaterial:
	if _blob == null:
		_blob = ShaderMaterial.new()
		_blob.shader = BLOB
	return _blob


static func _make(emission: float, rim: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter(&"palette", PALETTE)
	mat.set_shader_parameter(&"emission_strength", emission)
	mat.set_shader_parameter(&"rim_strength", rim)
	mat.set_shader_parameter(&"shadow_level", 0.7)
	mat.set_shader_parameter(&"shadow_tint", Color(0.72, 0.8, 1.0))
	return mat
