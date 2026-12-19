class_name IceShelfKit
extends RefCounted
## Procedural low-poly kit for the Ice Shelf zone: the ice bridge track,
## floes, pines, igloos, fishing huts, penguin spectators, icebergs,
## obstacles and the fish pickup. Everything is built from primitives
## into merged meshes (see MeshKit), so each track chunk is one or two
## draw calls. Built once at load; chunks are reused as the track loops.

const SEGMENT_LENGTH := 30.0
const DECK_HALF_WIDTH := 3.8
const WATER_Y := -2.6
const FLAG_COLOURS: Array[StringName] = [&"red", &"gold", &"mint", &"cyan", &"scarf"]
const SIGN_TEXTS: Array[String] = [
	"~/igloo", "/home/tux", "fish.tar.gz", "$ sudo jump", "cd ~/shore",
	"apt get fish", "uptime: 99%", "make snow", "chmod +x sled", "git pull --fish",
]

const M = preload("res://scripts/art/mesh_kit.gd") # Shorthand for primitive factories.


## A chunk variant: merged mesh plus up to two signs (Label3D specs).
class Chunk:
	var mesh: ArrayMesh
	var signs: Array[Dictionary] = []


static func build_chunks(count: int, seed_value: int) -> Array[Chunk]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var deck := _deck()
	var chunks: Array[Chunk] = []
	var styles := [&"shore", &"village", &"open", &"shore", &"floes", &"village", &"shore", &"open"]
	for i in count:
		var chunk := Chunk.new()
		var kit := MeshKit.new()
		kit.append_kit(deck)
		var style: StringName = styles[i % styles.size()]
		for side in [-1.0, 1.0]:
			_side(kit, rng, side, style, chunk)
		if i % 3 == 1:
			_arch(kit, rng, -SEGMENT_LENGTH * 0.5, chunk)
		chunk.mesh = kit.build()
		chunks.append(chunk)
	return chunks


# --- Track deck ------------------------------------------------------------

static func _deck() -> MeshKit:
	var k := MeshKit.new()
	var L := SEGMENT_LENGTH
	var zc := -L * 0.5
	# Ice deck paved with chunky snow tiles, one column per lane. The gaps
	# between tiles double as lane lines and stream past to sell speed.
	k.add(M.box(), Vector3(0, -0.3, zc), Vector3(DECK_HALF_WIDTH * 2.0, 0.6, L), &"ice_shade", Vector3.ZERO, 0.9)
	k.add(M.box(), Vector3(0, -1.0, zc), Vector3(DECK_HALF_WIDTH * 2.0 + 0.3, 0.9, L), &"ice", Vector3.ZERO, 0.75)
	for lane in [-1, 0, 1]:
		for i in 10:
			var colour: StringName = &"deck" if (i + lane) % 2 == 0 else &"snow_shadow"
			k.add(M.box(), Vector3(lane * 2.0, -0.02, -1.5 - i * 3.0), Vector3(1.84, 0.06, 2.84), colour, Vector3.ZERO, 1.0)
	for x in [-3.25, 3.25]:
		for i in 10:
			k.add(M.box(), Vector3(x, -0.02, -1.5 - i * 3.0), Vector3(0.9, 0.06, 2.84), &"snow_shadow", Vector3.ZERO, 1.0)
	# Soft snow banks along both edges.
	for side in [-1.0, 1.0]:
		for i in 25:
			var z := -0.6 - i * 1.2
			var w := 0.9 + 0.15 * sin(i * 1.7)
			k.add(M.sphere(0), Vector3(side * (DECK_HALF_WIDTH - 0.05), 0.0, z), Vector3(w, 0.6 + 0.12 * sin(i * 2.3), 1.55), &"snow", Vector3.ZERO, 0.88)
		# Icicles under the deck edge.
		for i in 15:
			var length := 0.35 + 0.45 * absf(sin(i * 2.1 + side))
			k.add(M.cone(5), Vector3(side * (DECK_HALF_WIDTH + 0.05), -1.45 - length * 0.5, -1.0 - i * 2.0),
				Vector3(0.22, length, 0.22), &"ice_glow", Vector3(PI, 0, 0), 1.0)
	# Ice pillars down into the water.
	for z in [-5.0, -20.0]:
		for x in [-2.4, 2.4]:
			k.add(M.cylinder(6), Vector3(x, -3.2, z), Vector3(1.6, 4.0, 1.6), &"ice_shade", Vector3.ZERO, 0.6)
			k.add(M.cylinder(6, 0.5, 0.62), Vector3(x, WATER_Y + 0.05, z), Vector3(2.2, 0.2, 2.2), &"snow", Vector3.ZERO, 1.0)
	# Lantern posts with bunting strung between them.
	var post_z := [-2.0, -17.0]
	for side in [-1.0, 1.0]:
		var x: float = side * (DECK_HALF_WIDTH + 0.45)
		for z: float in post_z:
			_lantern(k, Vector3(x, -0.1, z))
		for span in 2:
			var z0: float = post_z[span] if span == 0 else post_z[1]
			var z1: float = post_z[1] if span == 0 else post_z[0] - SEGMENT_LENGTH
			var flags := 13
			for f in flags:
				var t := (f + 1.0) / (flags + 1.0)
				var y := 2.55 - 0.7 * 4.0 * t * (1.0 - t)
				var colour: StringName = FLAG_COLOURS[f % FLAG_COLOURS.size()]
				k.add(M.prism(), Vector3(x, y - 0.17, lerpf(z0, z1, t)), Vector3(0.05, 0.34, 0.3), colour, Vector3(PI, 0, 0), 1.0)
	return k


static func _lantern(k: MeshKit, base: Vector3) -> void:
	k.add(M.cylinder(6), base + Vector3(0, 1.3, 0), Vector3(0.16, 2.6, 0.16), &"wood_shade", Vector3.ZERO, 0.7)
	k.add(M.cylinder(6), base + Vector3(0, 0.15, 0), Vector3(0.35, 0.3, 0.35), &"wood", Vector3.ZERO, 0.8)
	k.add(M.box(), base + Vector3(0, 2.75, 0), Vector3(0.42, 0.45, 0.42), &"lantern", Vector3.ZERO, 1.0, MeshKit.Surface.GLOW)
	k.add(M.cone(4), base + Vector3(0, 3.15, 0), Vector3(0.75, 0.38, 0.75), &"ink", Vector3(0, PI * 0.25, 0), 1.0)
	k.add(M.sphere(0), base + Vector3(0, 3.34, 0), Vector3(0.5, 0.16, 0.5), &"snow", Vector3.ZERO, 1.0)


# --- Side scenery ------------------------------------------------------------

static func _side(k: MeshKit, rng: RandomNumberGenerator, side: float, style: StringName, chunk: Chunk) -> void:
	var L := SEGMENT_LENGTH
	var floes: Array[Vector4] = [] # x, top y, z, radius
	match style:
		&"shore", &"village":
			# A shelf of overlapping floes running the length of the chunk.
			var z := 2.0
			while z > -L - 2.0:
				var r := rng.randf_range(4.0, 6.5)
				var x := side * (DECK_HALF_WIDTH + 1.4 + r + rng.randf_range(-0.6, 1.5))
				floes.append(Vector4(x, rng.randf_range(-0.1, 0.5), z - r * 0.5, r))
				# A second, further and higher row for depth.
				var r2 := rng.randf_range(5.0, 8.0)
				floes.append(Vector4(x + side * (r + r2 * 0.6), rng.randf_range(0.6, 1.8), z - r2 * 0.6, r2))
				z -= r * 1.2
		&"floes", &"open":
			for i in 4:
				var r := rng.randf_range(1.6, 3.2)
				floes.append(Vector4(side * rng.randf_range(DECK_HALF_WIDTH + 3.0, 16.0),
					WATER_Y + 0.6, rng.randf_range(-L + r, -r), r))
	for f in floes:
		_floe(k, rng, Vector3(f.x, f.y, f.z), f.w)

	# Props on the floes.
	match style:
		&"shore":
			for i in rng.randi_range(5, 8):
				_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _pine(k, rng, p, rng.randf_range(1.0, 2.0)))
			_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _igloo(k, p, side), 0.4)
			for i in rng.randi_range(1, 3):
				_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _penguin(k, rng, p, side), 0.6)
			_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _rock_pile(k, rng, p))
			if rng.randf() < 0.5:
				_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _frozen_floppy(k, rng, p), 0.5)
		&"village":
			_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _hut(k, rng, p, side), 0.35)
			_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _hut(k, rng, p, side), 0.35)
			for i in rng.randi_range(2, 3):
				_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _crate_stack(k, rng, p), 0.5)
			for i in rng.randi_range(2, 4):
				_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _penguin(k, rng, p, side), 0.5)
			for i in 3:
				_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _pine(k, rng, p, rng.randf_range(1.2, 2.2)))
			_on_floe(k, rng, floes, side, func(p: Vector3) -> void: _fish_rack(k, p), 0.4)
		&"floes", &"open":
			for i in floes.size():
				var f := floes[i]
				var p := Vector3(f.x, f.y, f.z)
				match i % 4:
					0: _penguin(k, rng, p, side)
					1: _pine(k, rng, p, 1.1)
					2: _crate_stack(k, rng, p)
					_: _frozen_floppy(k, rng, p)
			for i in 2:
				_iceberg(k, rng, Vector3(side * rng.randf_range(20.0, 34.0), WATER_Y, rng.randf_range(-L, 0.0)))

	# A signpost next to the track on some chunks.
	if style != &"open" and rng.randf() < 0.55:
		var z := rng.randf_range(-L + 3.0, -6.0)
		var x := side * (DECK_HALF_WIDTH + 1.7)
		var base := Vector3(x, _floe_height(floes, x, z, 0.0), z)
		_signpost(k, base)
		chunk.signs.append({"pos": base + Vector3(0, 2.05, 0.09), "text": SIGN_TEXTS[rng.randi() % SIGN_TEXTS.size()]})


static func _floe(k: MeshKit, rng: RandomNumberGenerator, top: Vector3, r: float) -> void:
	var sides := rng.randi_range(6, 9)
	var depth := top.y - WATER_Y + 0.6
	var yaw := rng.randf() * TAU
	k.add(M.cylinder(sides, 0.5, 0.56), top + Vector3(0, -depth * 0.5 - 0.3, 0), Vector3(r * 2.0, depth, r * 2.0), &"ice", Vector3(0, yaw, 0), 0.55)
	k.add(M.cylinder(sides, 0.47, 0.5), top + Vector3(0, -0.2, 0), Vector3(r * 2.05, 0.45, r * 2.05), &"snow", Vector3(0, yaw, 0), 0.85)


static func _floe_height(floes: Array[Vector4], x: float, z: float, fallback: float) -> float:
	var best := fallback
	var found := false
	for f in floes:
		if Vector2(x - f.x, z - f.z).length() < f.w * 0.9:
			best = f.y if not found else maxf(best, f.y)
			found = true
	return best


## Places a prop on a random floe, away from the track edge.
static func _on_floe(k: MeshKit, rng: RandomNumberGenerator, floes: Array[Vector4], side: float,
		place: Callable, inner := 0.75) -> void:
	if floes.is_empty():
		return
	for attempt in 6:
		var f := floes[rng.randi() % floes.size()]
		var a := rng.randf() * TAU
		var d := rng.randf() * f.w * inner
		var p := Vector3(f.x + cos(a) * d, f.y, f.z + sin(a) * d)
		if absf(p.x) > DECK_HALF_WIDTH + 1.8 and p.z < 1.0 and p.z > -SEGMENT_LENGTH - 1.0:
			p.y = _floe_height(floes, p.x, p.z, f.y)
			place.call(p)
			return


static func _pine(k: MeshKit, rng: RandomNumberGenerator, p: Vector3, s: float) -> void:
	k.add(M.cylinder(5), p + Vector3(0, 0.3 * s, 0), Vector3(0.35, 0.6, 0.35) * s, &"wood_shade", Vector3.ZERO, 0.7)
	var tiers := 3
	var yaw := rng.randf() * TAU
	for t in tiers:
		var w := (1.9 - t * 0.45) * s
		var h := (1.3 - t * 0.15) * s
		var y := (0.5 + t * 0.75) * s
		var colour: StringName = &"pine" if t % 2 == 0 else &"pine_dark"
		k.add(M.cone(7), p + Vector3(0, y + h * 0.5, 0), Vector3(w, h, w), colour, Vector3(0, yaw + t, 0), 0.75)
		# Snow dusting on each tier.
		k.add(M.cone(7), p + Vector3(0, y + h * 0.78, 0), Vector3(w * 0.45, h * 0.45, w * 0.45), &"snow", Vector3(0, yaw + t, 0), 0.95)


static func _igloo(k: MeshKit, p: Vector3, side: float) -> void:
	k.add(M.sphere(1), p, Vector3(3.2, 2.8, 3.2), &"snow", Vector3.ZERO, 0.8)
	# Block rows.
	for i in 3:
		var y := 0.35 + i * 0.38
		var r := sqrt(maxf(0.0, 1.0 - pow(y / 1.4, 2.0))) * 3.22
		k.add(M.torus(18, 0.04), p + Vector3(0, y, 0), Vector3(r, 0.5, r), &"snow_shadow", Vector3.ZERO, 1.0)
	# Entrance tunnel facing the track.
	var dir := Vector3(-side, 0, 0)
	k.add(M.cylinder(10), p + dir * 1.55 + Vector3(0, 0.45, 0), Vector3(1.3, 1.1, 1.3), &"snow", Vector3(0, 0, PI * 0.5), 0.85)
	k.add(M.cylinder(10), p + dir * 2.1 + Vector3(0, 0.42, 0), Vector3(0.95, 0.05, 0.95), &"ink", Vector3(0, 0, PI * 0.5), 1.0)
	k.add(M.box(), p + dir * 1.55 + Vector3(0, 1.05, 0), Vector3(0.6, 0.12, 0.8), &"snow", Vector3.ZERO, 1.0)


static func _penguin(k: MeshKit, rng: RandomNumberGenerator, p: Vector3, side: float) -> void:
	var s := rng.randf_range(0.55, 0.8)
	# Face the track, with a little random turn.
	var yaw := side * PI * 0.5 + rng.randf_range(-0.5, 0.5)
	var b := Basis(Vector3.UP, yaw)
	var t := func(v: Vector3) -> Vector3: return p + b * (v * s)
	k.add(M.sphere(0), t.call(Vector3(0, 0.7, 0)), Vector3(1.0, 1.35, 0.9) * s, &"ink", Vector3(0, yaw, 0), 0.75)
	k.add(M.sphere(0), t.call(Vector3(0, 0.65, -0.2)), Vector3(0.75, 1.0, 0.6) * s, &"snow", Vector3(0, yaw, 0), 0.9)
	for e in [-1.0, 1.0]:
		k.add(M.sphere(0), t.call(Vector3(e * 0.16, 1.07, -0.37)), Vector3(0.18, 0.2, 0.1) * s, &"white", Vector3.ZERO, 1.0)
		k.add(M.sphere(0), t.call(Vector3(e * 0.16, 1.06, -0.42)), Vector3(0.09, 0.11, 0.05) * s, &"pupil", Vector3.ZERO, 1.0)
		k.add(M.sphere(0), t.call(Vector3(e * 0.2, 0.04, -0.2)), Vector3(0.3, 0.1, 0.42) * s, &"beak", Vector3(0, yaw, 0), 1.0)
		# One flipper may be up in a wave.
		var wave: bool = e > 0.0 and rng.randf() < 0.5
		var flip_rot := Vector3(0, yaw, e * (2.4 if wave else 0.25))
		k.add(M.sphere(0), t.call(Vector3(e * 0.5, 0.95 if wave else 0.65, 0)), Vector3(0.14, 0.6, 0.3) * s, &"ink", flip_rot, 0.9)
	k.add(M.sphere(0), t.call(Vector3(0, 0.93, -0.5)), Vector3(0.18, 0.1, 0.26) * s, &"beak", Vector3(0, yaw, 0), 1.0)
	if rng.randf() < 0.4:
		k.add(M.torus(10, 0.25), t.call(Vector3(0, 0.98, 0)), Vector3(0.85, 0.7, 0.8) * s, &"scarf", Vector3.ZERO, 1.0)


static func _hut(k: MeshKit, rng: RandomNumberGenerator, p: Vector3, side: float) -> void:
	var yaw := rng.randf_range(-0.3, 0.3)
	var b := Basis(Vector3.UP, yaw)
	var w := rng.randf_range(2.2, 2.8)
	var d := rng.randf_range(2.0, 2.6)
	k.add(M.box(), p + Vector3(0, 0.9, 0), Vector3(w, 1.8, d), &"plank", Vector3(0, yaw, 0), 0.7)
	for i in 4:
		k.add(M.box(), p + b * Vector3(0, 0.3 + i * 0.45, d * 0.5 + 0.01), Vector3(w, 0.05, 0.04), &"wood_shade", Vector3(0, yaw, 0), 1.0)
	k.add(M.prism(), p + Vector3(0, 2.3, 0), Vector3(w + 0.5, 1.1, d + 0.4), &"hut_red", Vector3(0, yaw + PI * 0.5, 0), 0.8)
	k.add(M.prism(), p + Vector3(0, 2.62, 0), Vector3(w * 0.5, 0.48, d + 0.45), &"snow", Vector3(0, yaw + PI * 0.5, 0), 1.0)
	# Door on the track side and a warm window.
	var front := b * Vector3(-side, 0, 0)
	k.add(M.box(), p + front * (w * 0.5 + 0.02) + Vector3(0, 0.6, 0), Vector3(0.06, 1.2, 0.7), &"wood_shade", Vector3(0, yaw, 0), 1.0)
	k.add(M.box(), p + b * Vector3(0, 1.15, d * 0.5 + 0.04), Vector3(0.6, 0.5, 0.06), &"lantern", Vector3(0, yaw, 0), 1.0, MeshKit.Surface.GLOW)
	k.add(M.cylinder(6), p + b * Vector3(w * 0.25, 2.9, 0), Vector3(0.3, 0.8, 0.3), &"steel", Vector3.ZERO, 0.8)


static func _crate_stack(k: MeshKit, rng: RandomNumberGenerator, p: Vector3) -> void:
	var n := rng.randi_range(1, 3)
	for i in n:
		var s := rng.randf_range(0.6, 0.85)
		var off := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)) if i < 2 else Vector3(0, 0, 0)
		var y := s * 0.5 + (0.0 if i < 2 else 0.72)
		var yaw := rng.randf_range(-0.4, 0.4)
		var colour: StringName = &"wood" if rng.randf() < 0.6 else &"orange"
		k.add(M.box(), p + off + Vector3(0, y, 0), Vector3(s, s, s), colour, Vector3(0, yaw, 0), 0.75)
		k.add(M.box(), p + off + Vector3(0, y, 0), Vector3(s + 0.04, s * 0.18, s + 0.04), &"wood_shade" if colour == &"wood" else &"orange_shade", Vector3(0, yaw, 0), 1.0)
	# Fish peeking out of the top crate.
	k.add(M.sphere(0), p + Vector3(0.1, 0.95, 0), Vector3(0.45, 0.2, 0.15), &"gold", Vector3(0, 0, 0.5), 1.0, MeshKit.Surface.GLOW)


static func _rock_pile(k: MeshKit, rng: RandomNumberGenerator, p: Vector3) -> void:
	for i in 3:
		var s := rng.randf_range(0.6, 1.3)
		k.add(M.sphere(0), p + Vector3(rng.randf_range(-0.8, 0.8), s * 0.2, rng.randf_range(-0.8, 0.8)),
			Vector3(s * 1.3, s * 0.8, s), &"rock", Vector3(0, rng.randf() * TAU, 0), 0.7)
		k.add(M.sphere(0), p + Vector3(0, s * 0.5, 0), Vector3(s * 0.8, s * 0.25, s * 0.7), &"snow", Vector3.ZERO, 1.0)


static func _frozen_floppy(k: MeshKit, rng: RandomNumberGenerator, p: Vector3) -> void:
	var yaw := rng.randf() * TAU
	k.add(M.box(), p + Vector3(0, 0.55, 0), Vector3(1.2, 1.1, 1.2), &"ice", Vector3(0, yaw, 0.08), 0.8)
	var tilt := Vector3(0.3, yaw, 0.4)
	var b := Basis.from_euler(tilt)
	k.add(M.box(), p + Vector3(0, 1.15, 0), Vector3(0.9, 0.9, 0.1), &"sky_deep", tilt, 1.0)
	k.add(M.box(), p + Vector3(0, 1.15, 0) + b * Vector3(0, 0.25, 0.04), Vector3(0.5, 0.35, 0.04), &"steel", tilt, 1.0)
	k.add(M.box(), p + Vector3(0, 1.15, 0) + b * Vector3(0, -0.22, 0.04), Vector3(0.62, 0.36, 0.04), &"white", tilt, 1.0)


static func _fish_rack(k: MeshKit, p: Vector3) -> void:
	for x in [-0.9, 0.9]:
		k.add(M.cylinder(5), p + Vector3(x, 0.9, 0), Vector3(0.12, 1.8, 0.12), &"wood_shade", Vector3.ZERO, 0.8)
	k.add(M.cylinder(5), p + Vector3(0, 1.75, 0), Vector3(0.08, 2.0, 0.08), &"wood", Vector3(0, 0, PI * 0.5), 1.0)
	for i in 4:
		k.add(M.sphere(0), p + Vector3(-0.6 + i * 0.4, 1.45, 0), Vector3(0.18, 0.5, 0.1), &"gold", Vector3.ZERO, 1.0, MeshKit.Surface.GLOW)


static func _iceberg(k: MeshKit, rng: RandomNumberGenerator, p: Vector3) -> void:
	var h := rng.randf_range(5.0, 11.0)
	var w := rng.randf_range(5.0, 9.0)
	k.add(M.cylinder(6, 0.25, 0.5), p + Vector3(0, h * 0.5, 0), Vector3(w, h, w * 0.8), &"ice", Vector3(0, rng.randf() * TAU, 0), 0.55)
	k.add(M.cone(5), p + Vector3(w * 0.15, h + h * 0.2, 0), Vector3(w * 0.55, h * 0.5, w * 0.5), &"snow", Vector3(0, rng.randf() * TAU, 0), 0.8)
	k.add(M.cone(6), p + Vector3(-w * 0.35, h * 0.35, w * 0.1), Vector3(w * 0.6, h * 0.7, w * 0.5), &"ice_shade", Vector3(0, rng.randf() * TAU, 0), 0.6)


static func _signpost(k: MeshKit, base: Vector3) -> void:
	k.add(M.cylinder(5), base + Vector3(0, 1.0, 0), Vector3(0.14, 2.0, 0.14), &"wood_shade", Vector3.ZERO, 0.75)
	k.add(M.box(), base + Vector3(0, 2.05, 0), Vector3(1.9, 0.6, 0.12), &"plank", Vector3(0, 0, 0.0), 0.85)
	k.add(M.box(), base + Vector3(0, 2.38, 0), Vector3(1.95, 0.12, 0.16), &"snow", Vector3.ZERO, 1.0)


static func _arch(k: MeshKit, rng: RandomNumberGenerator, z: float, chunk: Chunk) -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * (DECK_HALF_WIDTH + 1.0)
		k.add(M.cylinder(6, 0.42, 0.55), Vector3(x, 2.6, z), Vector3(1.3, 6.0, 1.3), &"ice", Vector3.ZERO, 0.6)
		k.add(M.sphere(0), Vector3(x, 5.75, z), Vector3(1.7, 0.7, 1.7), &"snow", Vector3.ZERO, 1.0)
	k.add(M.box(), Vector3(0, 6.3, z), Vector3(DECK_HALF_WIDTH * 2.0 + 3.6, 1.0, 1.2), &"ice", Vector3.ZERO, 0.7)
	k.add(M.box(), Vector3(0, 6.85, z), Vector3(DECK_HALF_WIDTH * 2.0 + 3.4, 0.3, 1.3), &"snow", Vector3.ZERO, 1.0)
	for i in 9:
		var length := 0.3 + 0.4 * absf(sin(i * 1.9))
		k.add(M.cone(5), Vector3(-4.4 + i * 1.1, 5.8 - length * 0.5, z + 0.3), Vector3(0.22, length, 0.22), &"ice_glow", Vector3(PI, 0, 0), 1.0)
	chunk.signs.append({"pos": Vector3(0, 6.3, z + 0.62), "text": ["~/home", "/home/tux", "~/fishing", "/srv/snow"][rng.randi() % 4], "size": 150})


# --- Obstacles and pickups --------------------------------------------------

## Builds the mesh for an obstacle kind. Origin is the bottom centre;
## sizes match Track.OBSTACLES so collisions line up with what you see.
static func obstacle_mesh(kind: StringName) -> ArrayMesh:
	var k := MeshKit.new()
	match kind:
		&"wall":
			# Kernel Panic block: tall red crate with a sad crashed screen.
			k.add(M.box(), Vector3(0, 1.15, 0), Vector3(1.7, 2.3, 1.5), &"red", Vector3.ZERO, 0.7)
			for x in [-0.82, 0.82]:
				for z in [-0.7, 0.7]:
					k.add(M.box(), Vector3(x, 1.2, z), Vector3(0.2, 2.4, 0.2), &"red_shade", Vector3.ZERO, 0.85)
			for y in [0.1, 2.3]:
				k.add(M.box(), Vector3(0, y, 0), Vector3(1.78, 0.2, 1.58), &"red_shade", Vector3.ZERO, 0.9)
			k.add(M.box(), Vector3(0, 1.4, 0.76), Vector3(1.25, 1.0, 0.06), &"ink", Vector3.ZERO, 1.0)
			for e in [-0.28, 0.28]:
				for r in [PI * 0.25, -PI * 0.25]:
					k.add(M.box(), Vector3(e, 1.55, 0.8), Vector3(0.28, 0.07, 0.03), &"white", Vector3(0, 0, r), 1.0, MeshKit.Surface.GLOW)
			k.add(M.box(), Vector3(-0.1, 1.15, 0.8), Vector3(0.24, 0.06, 0.03), &"white", Vector3(0, 0, 0.35), 1.0, MeshKit.Surface.GLOW)
			k.add(M.box(), Vector3(0.1, 1.15, 0.8), Vector3(0.24, 0.06, 0.03), &"white", Vector3(0, 0, -0.35), 1.0, MeshKit.Surface.GLOW)
			k.add(M.cylinder(8), Vector3(0, 2.5, 0), Vector3(0.4, 0.2, 0.4), &"steel", Vector3.ZERO, 0.9)
			k.add(M.sphere(0), Vector3(0, 2.62, 0), Vector3(0.36, 0.36, 0.36), &"red_light", Vector3.ZERO, 1.0, MeshKit.Surface.GLOW)
			k.add(M.sphere(), Vector3(0, 2.4, 0), Vector3(1.4, 0.3, 1.2), &"snow", Vector3.ZERO, 1.0)
		&"hurdle":
			# Broken dependency: two package crates and a snapped hazard barrier.
			for x in [-0.62, 0.62]:
				k.add(M.box(), Vector3(x, 0.34, 0), Vector3(0.5, 0.68, 0.5), &"orange", Vector3(0, x * 0.25, 0), 0.75)
				k.add(M.box(), Vector3(x, 0.34, 0), Vector3(0.52, 0.12, 0.52), &"orange_light", Vector3(0, x * 0.25, 0), 1.0)
				k.add(M.box(), Vector3(x, 0.34, 0), Vector3(0.12, 0.7, 0.52), &"orange_shade", Vector3(0, x * 0.25, 0), 1.0)
			# Striped barrier snapped in the middle: two halves sagging down.
			for half in [-1.0, 1.0]:
				for i in 3:
					var x: float = half * (0.12 + i * 0.16)
					var y := 0.42 + i * 0.05
					var colour: StringName = &"red" if i % 2 == 0 else &"white"
					k.add(M.box(), Vector3(x, y, 0.27), Vector3(0.17, 0.22, 0.1), colour, Vector3(0, 0, half * 0.3), 1.0)
			k.add(M.sphere(), Vector3(0, 0.0, 0), Vector3(1.9, 0.4, 0.8), &"snow", Vector3.ZERO, 0.9)
		&"bar":
			# Infinite loop: a glowing magenta coil spinning overhead (see Track).
			for x in [-0.95, 0.95]:
				k.add(M.cylinder(6), Vector3(x, 0.3, 0), Vector3(0.16, 2.5, 0.16), &"steel", Vector3.ZERO, 0.75)
				k.add(M.sphere(0), Vector3(x, 1.58, 0), Vector3(0.3, 0.3, 0.3), &"magenta_shade", Vector3.ZERO, 1.0)
				k.add(M.cylinder(8), Vector3(x, -0.9, 0), Vector3(0.45, 0.12, 0.45), &"steel_shade", Vector3.ZERO, 1.0)
		_:
			k.add(M.box(), Vector3(0, 0.5, 0), Vector3.ONE, &"red")
	return k.build()


## The spinning coil for the "bar" obstacle, centred on its own axis.
static func loop_coil_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	for i in 6:
		var x := -0.75 + i * 0.3
		k.add(M.torus(18, 0.18), Vector3(x, 0, 0), Vector3(1.2, 1.2, 1.2), &"magenta", Vector3(0.0, 0.0, PI * 0.5 + 0.25), 1.0, MeshKit.Surface.GLOW)
	k.add(M.cylinder(6), Vector3.ZERO, Vector3(0.1, 1.9, 0.1), &"magenta_shade", Vector3(0, 0, PI * 0.5), 1.0)
	return k.build()


## Gold fish pickup, side-on so it reads from behind.
static func fish_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	k.add(M.sphere(), Vector3(0.04, 0, 0), Vector3(0.62, 0.38, 0.2), &"gold", Vector3.ZERO, 0.85, MeshKit.Surface.GLOW)
	k.add(M.prism(), Vector3(-0.36, 0, 0), Vector3(0.3, 0.26, 0.08), &"gold_shade", Vector3(0, 0, PI * 0.5), 1.0, MeshKit.Surface.GLOW)
	k.add(M.prism(), Vector3(0.02, 0.2, 0), Vector3(0.22, 0.12, 0.06), &"gold_shade", Vector3.ZERO, 1.0, MeshKit.Surface.GLOW)
	for z in [-0.1, 0.1]:
		k.add(M.sphere(0), Vector3(0.2, 0.05, z), Vector3(0.1, 0.1, 0.04), &"white", Vector3.ZERO, 1.0)
		k.add(M.sphere(0), Vector3(0.22, 0.05, z * 1.15), Vector3(0.05, 0.06, 0.03), &"pupil", Vector3.ZERO, 1.0)
	return k.build()
