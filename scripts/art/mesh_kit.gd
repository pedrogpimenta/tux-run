class_name MeshKit
extends RefCounted
## Builds one merged ArrayMesh out of many primitive shapes. Every shape
## takes its colour from a palette swatch (UVs collapse onto the swatch
## centre) and gets a soft bottom-to-top AO gradient in vertex colour, as
## docs/art-direction.md describes. Merging keeps draw calls low: a whole
## scenery chunk becomes one or two surfaces.

## Surface 0 uses the plain toon material, surface 1 the glowing one.
enum Surface { SOLID, GLOW }

const SWATCHES := {
	&"ink": Vector2i(0, 0), &"snow": Vector2i(1, 0), &"beak": Vector2i(2, 0),
	&"red": Vector2i(3, 0), &"magenta": Vector2i(4, 0), &"cyan": Vector2i(5, 0),
	&"mint": Vector2i(6, 0), &"green": Vector2i(7, 0), &"track": Vector2i(8, 0),
	&"orange": Vector2i(9, 0), &"white": Vector2i(10, 0), &"pupil": Vector2i(11, 0),
	&"blush": Vector2i(12, 0), &"gold": Vector2i(13, 0), &"wood": Vector2i(14, 0),
	&"steel": Vector2i(15, 0),
	&"ink_shade": Vector2i(0, 1), &"red_shade": Vector2i(3, 1), &"magenta_shade": Vector2i(4, 1),
	&"wood_shade": Vector2i(14, 1), &"orange_shade": Vector2i(9, 1), &"steel_shade": Vector2i(15, 1),
	&"gold_shade": Vector2i(13, 1), &"beak_shade": Vector2i(2, 1), &"mint_shade": Vector2i(6, 1),
	&"red_light": Vector2i(3, 2), &"wood_light": Vector2i(14, 2), &"orange_light": Vector2i(9, 2),
	&"sky_deep": Vector2i(0, 10), &"water": Vector2i(1, 10), &"water_deep": Vector2i(2, 10),
	&"ice": Vector2i(3, 10), &"ice_shade": Vector2i(4, 10), &"pine": Vector2i(5, 10),
	&"pine_dark": Vector2i(6, 10), &"snow_shadow": Vector2i(7, 10), &"lantern": Vector2i(8, 10),
	&"hut_red": Vector2i(9, 10), &"rock": Vector2i(10, 10), &"ice_glow": Vector2i(11, 10),
	&"cloud": Vector2i(12, 10), &"deck": Vector2i(13, 10), &"plank": Vector2i(14, 10),
	&"scarf": Vector2i(15, 10),
}

static var _primitives := {}

var _verts: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _normals: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _uvs: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
var _colors: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray()]
var _indices: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]


static func uv_of(swatch: StringName) -> Vector2:
	var cell: Vector2i = SWATCHES[swatch]
	return (Vector2(cell) + Vector2(0.5, 0.5)) / 16.0


## Low-poly primitives, shared so building many chunks stays cheap.
static func box() -> PrimitiveMesh:
	return _shared(&"box", func() -> PrimitiveMesh: return BoxMesh.new())


static func sphere(detail := 1) -> PrimitiveMesh:
	return _shared(StringName("sphere%d" % detail), func() -> PrimitiveMesh:
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 8 + detail * 6
		m.rings = 5 + detail * 3
		return m)


static func cylinder(sides := 10, top := 0.5, bottom := 0.5) -> PrimitiveMesh:
	return _shared(StringName("cyl%d_%s_%s" % [sides, top, bottom]), func() -> PrimitiveMesh:
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = 1.0
		m.radial_segments = sides
		m.rings = 1
		return m)


static func cone(sides := 8) -> PrimitiveMesh:
	return cylinder(sides, 0.0, 0.5)


static func torus(sides := 16, thickness := 0.2) -> PrimitiveMesh:
	return _shared(StringName("torus%d_%s" % [sides, thickness]), func() -> PrimitiveMesh:
		var m := TorusMesh.new()
		m.inner_radius = 0.5 - thickness
		m.outer_radius = 0.5
		m.rings = sides
		m.ring_segments = 8
		return m)


static func prism() -> PrimitiveMesh:
	return _shared(&"prism", func() -> PrimitiveMesh: return PrismMesh.new())


static func _shared(key: StringName, make: Callable) -> PrimitiveMesh:
	if not _primitives.has(key):
		_primitives[key] = make.call()
	return _primitives[key]


## Adds a unit primitive placed at `pos`, scaled to `size` and rotated by
## `rot` (Euler, radians). `ao` is how dark the bottom of the shape gets.
func add(mesh: PrimitiveMesh, pos: Vector3, size: Vector3, swatch: StringName,
		rot := Vector3.ZERO, ao := 0.82, surface := Surface.SOLID) -> void:
	var basis := Basis.from_euler(rot) * Basis.from_scale(size)
	add_xform(mesh, Transform3D(basis, pos), swatch, ao, surface)


func add_xform(mesh: PrimitiveMesh, xform: Transform3D, swatch: StringName,
		ao := 0.82, surface := Surface.SOLID) -> void:
	var arrays := mesh.get_mesh_arrays()
	var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var src_i: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normal_basis := xform.basis.inverse().transposed()
	var uv := uv_of(swatch)
	var min_y := INF
	var max_y := -INF
	for v in src_v:
		min_y = minf(min_y, v.y)
		max_y = maxf(max_y, v.y)
	var span := maxf(max_y - min_y, 0.0001)
	var base := _verts[surface].size()
	for i in src_v.size():
		var v := src_v[i]
		_verts[surface].append(xform * v)
		_normals[surface].append((normal_basis * src_n[i]).normalized())
		_uvs[surface].append(uv)
		var shade := lerpf(ao, 1.0, (v.y - min_y) / span)
		_colors[surface].append(Color(shade, shade, shade))
	for idx in src_i:
		_indices[surface].append(base + idx)


## Merges another kit's geometry in, moved by `xform`.
func append_kit(other: MeshKit, xform := Transform3D.IDENTITY) -> void:
	var normal_basis := xform.basis.inverse().transposed()
	for s in 2:
		var base := _verts[s].size()
		for i in other._verts[s].size():
			_verts[s].append(xform * other._verts[s][i])
			_normals[s].append((normal_basis * other._normals[s][i]).normalized())
		_uvs[s].append_array(other._uvs[s])
		_colors[s].append_array(other._colors[s])
		for idx in other._indices[s]:
			_indices[s].append(base + idx)


func is_empty() -> bool:
	return _verts[0].is_empty() and _verts[1].is_empty()


func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in 2:
		if _verts[s].is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _verts[s]
		arrays[Mesh.ARRAY_NORMAL] = _normals[s]
		arrays[Mesh.ARRAY_TEX_UV] = _uvs[s]
		arrays[Mesh.ARRAY_COLOR] = _colors[s]
		arrays[Mesh.ARRAY_INDEX] = _indices[s]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1,
			ToonMaterials.glow() if s == Surface.GLOW else ToonMaterials.solid())
	return mesh
