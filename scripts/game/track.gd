class_name Track
extends Node3D
## Endless track made of a fixed pool of segments. The player stays at
## z = 0; segments scroll towards +z and, once behind the camera, jump to
## the far end and get a fresh layout of obstacles and coins, plus a
## random scenery chunk from IceShelfKit.

signal coin_collected(total: int)
signal player_hit(kind: StringName)

const SEGMENT_LENGTH := 30.0
const SEGMENT_COUNT := 8
const LANE_WIDTH := RunnerPlayer.LANE_WIDTH
const RECYCLE_Z := 14.0 ## A segment whose far end passes this z is recycled.
const SAFE_SEGMENTS := 2 ## Segments at the start with no obstacles.
const CHUNK_VARIANTS := 8 ## Pre-built scenery chunks the track cycles through.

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
var _time := 0.0
var _last_chunk := -1

## Scenery chunks and item meshes are built once and shared across restarts.
static var _chunks: Array[IceShelfKit.Chunk] = []
static var _mesh_cache := {}


func _ready() -> void:
	_rng.randomize()
	if _chunks.is_empty():
		_chunks = IceShelfKit.build_chunks(CHUNK_VARIANTS, 1987)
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

	var scenery := MeshInstance3D.new()
	scenery.name = "Scenery"
	segment.add_child(scenery)
	for i in 3:
		var sign := Label3D.new()
		sign.name = "Sign%d" % i
		sign.modulate = Color(0.12, 0.13, 0.19)
		sign.outline_size = 0
		sign.pixel_size = 0.004
		sign.font_size = 80
		sign.double_sided = false
		sign.visible = false
		segment.add_child(sign)

	var items := Node3D.new()
	items.name = "Items"
	segment.add_child(items)
	return segment


## Gives a segment a scenery chunk, never the same one twice in a row.
func _dress(segment: Node3D) -> void:
	var index := _rng.randi() % _chunks.size()
	if index == _last_chunk:
		index = (index + 1) % _chunks.size()
	_last_chunk = index
	var chunk: IceShelfKit.Chunk = _chunks[index]
	(segment.get_node("Scenery") as MeshInstance3D).mesh = chunk.mesh
	for i in 3:
		var sign := segment.get_node("Sign%d" % i) as Label3D
		sign.visible = i < chunk.signs.size()
		if sign.visible:
			var spec: Dictionary = chunk.signs[i]
			sign.text = spec["text"]
			sign.position = spec["pos"]
			var big: bool = spec.has("size")
			sign.font_size = spec.get("size", 80)
			sign.modulate = Color(0.12, 0.13, 0.19) if not big else Color(1.0, 1.0, 1.0)
			sign.outline_size = 0 if not big else 28
			sign.outline_modulate = Color(0.24, 0.5, 0.75)
			sign.pixel_size = 0.004 if not big else 0.008


func _populate(segment: Node3D) -> void:
	var items := segment.get_node("Items")
	for child in items.get_children():
		child.queue_free()

	_segments_spawned += 1
	_dress(segment)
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
	var root := Node3D.new()
	root.set_meta("kind", kind)
	root.position = Vector3(lane * LANE_WIDTH, data["bottom"], z)

	if not _mesh_cache.has(kind):
		_mesh_cache[kind] = IceShelfKit.obstacle_mesh(kind)
	var body := MeshInstance3D.new()
	body.mesh = _mesh_cache[kind]
	root.add_child(body)

	if kind == &"bar":
		# The infinite loop coil spins around the lane axis.
		if not _mesh_cache.has(&"coil"):
			_mesh_cache[&"coil"] = IceShelfKit.loop_coil_mesh()
		var coil := MeshInstance3D.new()
		coil.mesh = _mesh_cache[&"coil"]
		coil.position.y = 0.7
		coil.add_to_group(&"spinners")
		root.add_child(coil)
	return root


func _coin() -> Node3D:
	# Coins are gold fish in the Ice Shelf; the gameplay still calls them coins.
	var coin := MeshInstance3D.new()
	coin.set_meta("kind", &"coin")
	if not _mesh_cache.has(&"fish"):
		_mesh_cache[&"fish"] = IceShelfKit.fish_mesh()
	coin.mesh = _mesh_cache[&"fish"]
	coin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coin.add_to_group(&"coins")
	return coin


func _process(delta: float) -> void:
	_time += delta
	for coin in get_tree().get_nodes_in_group(&"coins"):
		var c := coin as Node3D
		c.rotate_y(delta * 2.5)
		c.position.y = 0.85 + sin(_time * 4.0 + c.position.z * 0.5) * 0.12
	for spinner in get_tree().get_nodes_in_group(&"spinners"):
		(spinner as Node3D).rotate_x(-delta * 5.0)
