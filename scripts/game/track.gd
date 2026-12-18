class_name Track
extends Node3D
## Endless track made of a fixed pool of segments. The player stays at
## z = 0; segments scroll towards +z and, once behind the camera, jump to
## the far end and get a fresh layout of obstacles and coins.

signal coin_collected(total: int)
signal player_hit(kind: StringName)

const SEGMENT_LENGTH := 30.0
const SEGMENT_COUNT := 8
const LANE_WIDTH := RunnerPlayer.LANE_WIDTH
const RECYCLE_Z := 14.0 ## A segment whose far end passes this z is recycled.
const SAFE_SEGMENTS := 2 ## Segments at the start with no obstacles.

## Obstacle rows inside a segment (local z). Coins sit in the gaps.
const ROW_OFFSETS: Array[float] = [-7.5, -22.5]
const COIN_SPACING := 2.0
const COIN_RADIUS := 0.6

## Obstacle shapes: size and the y of their bottom edge.
## hurdle = jump over, bar = slide under, wall = change lanes.
const OBSTACLES := {
	&"hurdle": {"size": Vector3(1.7, 0.7, 0.4), "bottom": 0.0, "color": Color(1.0, 0.55, 0.25)},
	&"bar": {"size": Vector3(1.7, 1.4, 0.4), "bottom": 0.95, "color": Color(0.35, 0.65, 1.0)},
	&"wall": {"size": Vector3(1.8, 2.4, 1.6), "bottom": 0.0, "color": Color(0.85, 0.3, 0.45)},
}

var difficulty := 0.0 ## 0..1, raised by the game over time.

var _segments: Array[Node3D] = []
var _segments_spawned := 0
var _coins := 0
var _rng := RandomNumberGenerator.new()
var _mesh_cache := {}
var _material_cache := {}


func _ready() -> void:
	_rng.randomize()
	for i in SEGMENT_COUNT:
		var segment := _create_segment()
		segment.position.z = 12.0 - i * SEGMENT_LENGTH
		_segments.append(segment)
		_populate(segment)


## Scrolls the world and checks the player against nearby items.
func advance(distance: float, player: RunnerPlayer) -> void:
	for segment in _segments:
		segment.position.z += distance
	for segment in _segments:
		if segment.position.z - SEGMENT_LENGTH > RECYCLE_Z:
			segment.position.z = _furthest_z() - SEGMENT_LENGTH
			_populate(segment)
	_check_collisions(player)


func coins() -> int:
	return _coins


func _furthest_z() -> float:
	var z := INF
	for segment in _segments:
		z = minf(z, segment.position.z)
	return z


func _check_collisions(player: RunnerPlayer) -> void:
	if not player.alive:
		return
	var box := player.hitbox()
	var player_center := box.get_center()
	for segment in _segments:
		# Only segments overlapping z = 0 can touch the player.
		if segment.position.z < -1.0 or segment.position.z - SEGMENT_LENGTH > 1.0:
			continue
		for item: Node3D in segment.get_node("Items").get_children():
			if not item.visible:
				continue
			var item_pos := item.position + segment.position
			var kind: StringName = item.get_meta("kind")
			if kind == &"coin":
				if item_pos.distance_to(player_center) < COIN_RADIUS + RunnerPlayer.HALF_WIDTH + 0.2:
					item.visible = false
					_coins += 1
					coin_collected.emit(_coins)
			else:
				var size: Vector3 = OBSTACLES[kind]["size"]
				var item_box := AABB(item_pos - Vector3(size.x * 0.5, 0.0, size.z * 0.5), size)
				if box.intersects(item_box):
					player_hit.emit(kind)
					return


func _create_segment() -> Node3D:
	var segment := Node3D.new()
	segment.name = "Segment%d" % _segments.size()
	add_child(segment)

	var shade := 0.82 if _segments.size() % 2 == 0 else 0.76
	var ground := _box(Vector3(LANE_WIDTH * 3.0 + 1.0, 0.4, SEGMENT_LENGTH), Color(shade, shade, shade * 1.04))
	ground.position = Vector3(0.0, -0.2, -SEGMENT_LENGTH * 0.5)
	segment.add_child(ground)

	# Lane dividers.
	for x in [-LANE_WIDTH * 0.5, LANE_WIDTH * 0.5]:
		var line := _box(Vector3(0.06, 0.02, SEGMENT_LENGTH), Color(0.62, 0.62, 0.68))
		line.position = Vector3(x, 0.01, -SEGMENT_LENGTH * 0.5)
		segment.add_child(line)

	# Low kerbs at the track edges.
	for side in [-1.0, 1.0]:
		var kerb := _box(Vector3(0.5, 0.5, SEGMENT_LENGTH), Color(0.55, 0.58, 0.68))
		kerb.position = Vector3(side * (LANE_WIDTH * 1.5 + 0.75), 0.05, -SEGMENT_LENGTH * 0.5)
		segment.add_child(kerb)

	# Scenery placeholder: random pillars on each side for a sense of speed.
	for side in [-1.0, 1.0]:
		for j in 3:
			var h := _rng.randf_range(1.5, 6.0)
			var pillar := _box(Vector3(1.2, h, 1.2), Color(0.6, 0.66, 0.8))
			pillar.position = Vector3(side * _rng.randf_range(5.5, 9.0), h * 0.5, -SEGMENT_LENGTH * (j + 0.5) / 3.0)
			segment.add_child(pillar)

	var items := Node3D.new()
	items.name = "Items"
	segment.add_child(items)
	return segment


func _populate(segment: Node3D) -> void:
	var items := segment.get_node("Items")
	for child in items.get_children():
		child.queue_free()

	_segments_spawned += 1
	var safe := _segments_spawned <= SAFE_SEGMENTS

	for row_index in ROW_OFFSETS.size():
		var row_z := ROW_OFFSETS[row_index]
		if not safe and _rng.randf() < lerpf(0.55, 0.95, difficulty):
			_spawn_obstacle_row(items, row_z)

		# Coins in the gap after this row.
		if _rng.randf() < 0.7:
			var lane := _rng.randi_range(-1, 1)
			var gap_start := row_z - 3.0
			var gap_length := SEGMENT_LENGTH * 0.5 - 6.0
			var count := int(gap_length / COIN_SPACING) + 1
			for c in count:
				var coin := _coin()
				coin.position = Vector3(lane * LANE_WIDTH, 0.8, gap_start - c * COIN_SPACING)
				items.add_child(coin)


func _spawn_obstacle_row(items: Node3D, row_z: float) -> void:
	var lanes: Array[int] = [-1, 0, 1]
	lanes.shuffle()
	var blocked := 1 if _rng.randf() > lerpf(0.2, 0.7, difficulty) else 2
	if _rng.randf() < difficulty * 0.35:
		blocked = 3
	var walls := 0
	for i in blocked:
		var kind: StringName = [&"hurdle", &"bar", &"wall"][_rng.randi_range(0, 2)]
		# Always leave a way through: never wall off all three lanes.
		if kind == &"wall":
			if walls >= 2 or (blocked == 3 and walls >= 1):
				kind = &"hurdle" if _rng.randf() < 0.5 else &"bar"
			else:
				walls += 1
		items.add_child(_obstacle(kind, lanes[i], row_z))


func _obstacle(kind: StringName, lane: int, z: float) -> Node3D:
	var data: Dictionary = OBSTACLES[kind]
	var size: Vector3 = data["size"]
	var root := Node3D.new()
	root.set_meta("kind", kind)
	root.position = Vector3(lane * LANE_WIDTH, data["bottom"], z)

	var block := _box(size, data["color"])
	block.position.y = size.y * 0.5
	root.add_child(block)

	if kind == &"bar":
		# Posts make the overhead bar read as a gate. They sit outside the
		# player's hitbox so they are only visual.
		var post_height: float = data["bottom"]
		for side in [-1.0, 1.0]:
			var post := _box(Vector3(0.12, post_height, 0.12), Color(0.3, 0.32, 0.4))
			post.position = Vector3(side * (size.x * 0.5 - 0.06), -post_height * 0.5, 0.0)
			root.add_child(post)
	return root


func _coin() -> Node3D:
	var coin := MeshInstance3D.new()
	coin.set_meta("kind", &"coin")
	if not _mesh_cache.has(&"coin"):
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.32
		mesh.bottom_radius = 0.32
		mesh.height = 0.08
		_mesh_cache[&"coin"] = mesh
	coin.mesh = _mesh_cache[&"coin"]
	coin.rotation.x = PI * 0.5
	coin.material_override = _material(Color(1.0, 0.82, 0.2), 0.6)
	coin.add_to_group(&"coins")
	return coin


func _process(delta: float) -> void:
	for coin in get_tree().get_nodes_in_group(&"coins"):
		(coin as Node3D).rotate_y(delta * 3.0)


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var key := "box_%s" % size
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = _mesh_cache[key]
	instance.material_override = _material(color)
	return instance


func _material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var key := "%s_%s" % [color, emission]
	if not _material_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		if emission > 0.0:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = emission
		_material_cache[key] = mat
	return _material_cache[key]
