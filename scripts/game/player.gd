class_name RunnerPlayer
extends Node3D
## Tux, the runner. Stays at z = 0 while the world scrolls past.
## Handles lane switching, jumping and sliding, and exposes a simple
## axis-aligned hitbox that the track uses for collision checks.

const LANE_WIDTH := 2.0
const LANE_SWITCH_SPEED := 16.0
const JUMP_VELOCITY := 9.5
const GRAVITY := 30.0
const FAST_FALL_VELOCITY := -14.0
const SLIDE_TIME := 0.75
const STAND_HEIGHT := 1.6
const SLIDE_HEIGHT := 0.6
const HALF_WIDTH := 0.35
const HALF_DEPTH := 0.35

var lane := 0 ## -1 = left, 0 = middle, 1 = right
var vertical_velocity := 0.0
var slide_timer := 0.0
var alive := true
var running := false

var _pivot: Node3D
var _run_time := 0.0
var _flippers: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _scarf_tail: Node3D
var _was_grounded := true
var _squash := 0.0


func _ready() -> void:
	_build_visuals()


func move_lane(direction: int) -> bool:
	if not alive:
		return false
	var new_lane := clampi(lane + direction, -1, 1)
	if new_lane == lane:
		return false
	lane = new_lane
	return true


func jump() -> bool:
	if not alive or not is_grounded():
		return false
	vertical_velocity = JUMP_VELOCITY
	slide_timer = 0.0
	return true


func slide() -> void:
	if not alive:
		return
	slide_timer = SLIDE_TIME
	if not is_grounded():
		vertical_velocity = minf(vertical_velocity, FAST_FALL_VELOCITY)


func is_grounded() -> bool:
	return position.y <= 0.0 and vertical_velocity <= 0.0


func is_sliding() -> bool:
	return slide_timer > 0.0


func hitbox() -> AABB:
	var height := SLIDE_HEIGHT if is_sliding() else STAND_HEIGHT
	return AABB(
		Vector3(position.x - HALF_WIDTH, position.y, -HALF_DEPTH),
		Vector3(HALF_WIDTH * 2.0, height, HALF_DEPTH * 2.0)
	)


func crash() -> void:
	alive = false
	running = false
	var tween := create_tween()
	tween.tween_property(_pivot, "rotation:x", deg_to_rad(80.0), 0.35)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if not alive:
		return

	var target_x := lane * LANE_WIDTH
	var previous_x := position.x
	position.x = move_toward(position.x, target_x, LANE_SWITCH_SPEED * delta)

	if position.y > 0.0 or vertical_velocity > 0.0:
		vertical_velocity -= GRAVITY * delta
		position.y += vertical_velocity * delta
		if position.y <= 0.0:
			position.y = 0.0
			vertical_velocity = 0.0

	if slide_timer > 0.0:
		slide_timer -= delta

	_animate(delta, position.x - previous_x)


func _animate(delta: float, x_step: float) -> void:
	var k := minf(1.0, 14.0 * delta)
	var grounded := is_grounded()
	if grounded and not _was_grounded:
		_squash = 1.0
	_was_grounded = grounded
	_squash = maxf(0.0, _squash - delta * 5.0)

	# Belly-slide: tip forward onto the belly. Otherwise stand, with a
	# squash on landing and a stretch while rising.
	var sliding := is_sliding()
	var pitch := -1.35 if sliding else 0.0
	_pivot.rotation.x = lerpf(_pivot.rotation.x, pitch, minf(1.0, 18.0 * delta))
	var stretch := clampf(vertical_velocity * 0.02, -0.12, 0.15) if not grounded else -_squash * 0.22
	_pivot.scale = Vector3(1.0 - stretch * 0.6, 1.0 + stretch, 1.0 - stretch * 0.6)

	# Lean into lane changes.
	var lean := clampf(-x_step / maxf(delta, 0.0001) * 0.04, -0.4, 0.4)
	_pivot.rotation.z = lerpf(_pivot.rotation.z, lean, minf(1.0, 12.0 * delta))

	var step := 0.0
	var bob := 0.0
	if running and grounded and not sliding:
		_run_time += delta
		step = sin(_run_time * 16.0)
		bob = absf(step) * 0.07
		_pivot.rotation.y = step * 0.1
	else:
		_pivot.rotation.y = lerpf(_pivot.rotation.y, 0.0, k)
	_pivot.position.y = lerpf(_pivot.position.y, 0.42 if sliding else bob, minf(1.0, 18.0 * delta))

	# Waddling feet, flapping flippers, a scarf that streams behind.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_feet[i].position.z = -0.12 + step * side * 0.16
		_feet[i].position.y = 0.05 + maxf(0.0, step * side) * 0.08
		var flap := 0.25
		if not grounded:
			flap = 1.6 + sin(Time.get_ticks_msec() * 0.03) * 0.3
		elif sliding:
			flap = 1.2
		elif running:
			flap = 0.45 + step * side * 0.25
		_flippers[i].rotation.z = lerpf(_flippers[i].rotation.z, flap * side, k)
	var wind := 0.9 if running else 0.15
	_scarf_tail.rotation.x = lerpf(_scarf_tail.rotation.x, wind + sin(Time.get_ticks_msec() * 0.02) * 0.2 * wind, k)


func _build_visuals() -> void:
	# Pivot sits at the feet so scaling Y squashes towards the ground.
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)

	var body := MeshKit.new()
	body.add(MeshKit.sphere(2), Vector3(0, 0.62, 0.02), Vector3(0.96, 1.16, 0.86), &"ink", Vector3.ZERO, 0.6)
	body.add(MeshKit.sphere(2), Vector3(0, 1.24, 0.0), Vector3(0.74, 0.7, 0.7), &"ink", Vector3.ZERO, 0.85)
	body.add(MeshKit.sphere(2), Vector3(0, 0.58, -0.17), Vector3(0.74, 0.94, 0.6), &"snow", Vector3.ZERO, 0.8)
	for e in [-1.0, 1.0]:
		body.add(MeshKit.sphere(1), Vector3(e * 0.12, 1.29, -0.22), Vector3(0.3, 0.38, 0.28), &"snow", Vector3.ZERO, 1.0)
		body.add(MeshKit.sphere(1), Vector3(e * 0.12, 1.31, -0.33), Vector3(0.17, 0.23, 0.08), &"white", Vector3.ZERO, 1.0)
		body.add(MeshKit.sphere(0), Vector3(e * 0.11, 1.3, -0.37), Vector3(0.09, 0.12, 0.04), &"pupil", Vector3.ZERO, 1.0)
		body.add(MeshKit.sphere(0), Vector3(e * 0.1, 1.33, -0.39), Vector3(0.03, 0.04, 0.02), &"white", Vector3.ZERO, 1.0)
		body.add(MeshKit.sphere(0), Vector3(e * 0.25, 1.15, -0.25), Vector3(0.12, 0.07, 0.05), &"blush", Vector3(0, e * 0.6, 0), 1.0)
	body.add(MeshKit.sphere(1), Vector3(0, 1.17, -0.38), Vector3(0.32, 0.13, 0.28), &"beak", Vector3.ZERO, 1.0)
	body.add(MeshKit.sphere(1), Vector3(0, 1.11, -0.34), Vector3(0.24, 0.08, 0.2), &"beak_shade", Vector3.ZERO, 1.0)
	body.add(MeshKit.torus(20, 0.3), Vector3(0, 0.97, 0.0), Vector3(0.86, 0.62, 0.8), &"scarf", Vector3(-0.08, 0, 0), 0.85)
	body.add(MeshKit.cone(6), Vector3(0, 0.16, 0.42), Vector3(0.3, 0.3, 0.2), &"ink", Vector3(-1.9, 0, 0), 0.8)
	_pivot.add_child(_part(body, Vector3.ZERO))

	for e in [-1.0, 1.0]:
		var flipper := MeshKit.new()
		flipper.add(MeshKit.sphere(1), Vector3(0, -0.28, 0), Vector3(0.12, 0.62, 0.3), &"ink", Vector3.ZERO, 0.85)
		var f := _part(flipper, Vector3(e * 0.44, 0.92, 0.02))
		_pivot.add_child(f)
		_flippers.append(f)

		var foot := MeshKit.new()
		foot.add(MeshKit.sphere(1), Vector3(0, 0, -0.06), Vector3(0.3, 0.12, 0.46), &"beak", Vector3.ZERO, 0.85)
		var ft := _part(foot, Vector3(e * 0.19, 0.05, -0.12))
		_pivot.add_child(ft)
		_feet.append(ft)

	var tail := MeshKit.new()
	tail.add(MeshKit.box(), Vector3(0, -0.22, 0.03), Vector3(0.18, 0.46, 0.05), &"scarf", Vector3.ZERO, 0.8)
	tail.add(MeshKit.box(), Vector3(0, -0.46, 0.03), Vector3(0.2, 0.05, 0.06), &"snow", Vector3.ZERO, 1.0)
	_scarf_tail = _part(tail, Vector3(0.16, 1.0, 0.38))
	_pivot.add_child(_scarf_tail)

	# Soft blob shadow so jumps read clearly; Tux casts no real-time shadow.
	var shadow := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	quad.orientation = PlaneMesh.FACE_Y
	shadow.mesh = quad
	shadow.name = "BlobShadow"
	shadow.material_override = ToonMaterials.blob_shadow()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)


func _part(kit: MeshKit, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = kit.build()
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _process(_delta: float) -> void:
	# Keep the blob shadow on the ground while the player is in the air.
	var shadow := get_node_or_null("BlobShadow") as Node3D
	if shadow:
		shadow.position.y = 0.03 - position.y
		var s := clampf(1.0 - position.y * 0.25, 0.4, 1.0)
		shadow.scale = Vector3(s, 1.0, s)
