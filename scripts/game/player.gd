class_name RunnerPlayer
extends Node3D
## Greybox runner character. Stays at z = 0 while the world scrolls past.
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
	var target_scale_y := SLIDE_HEIGHT / STAND_HEIGHT if is_sliding() else 1.0
	var target_scale_xz := 1.25 if is_sliding() else 1.0
	_pivot.scale.y = lerpf(_pivot.scale.y, target_scale_y, minf(1.0, 18.0 * delta))
	_pivot.scale.x = lerpf(_pivot.scale.x, target_scale_xz, minf(1.0, 18.0 * delta))
	_pivot.scale.z = _pivot.scale.x

	# Lean into lane changes.
	var lean := clampf(-x_step / maxf(delta, 0.0001) * 0.04, -0.4, 0.4)
	_pivot.rotation.z = lerpf(_pivot.rotation.z, lean, minf(1.0, 12.0 * delta))

	# Little waddle while running on the ground.
	if running and is_grounded() and not is_sliding():
		_run_time += delta
		_pivot.rotation.y = sin(_run_time * 14.0) * 0.12
		_pivot.position.y = absf(sin(_run_time * 14.0)) * 0.08
	else:
		_pivot.rotation.y = lerpf(_pivot.rotation.y, 0.0, minf(1.0, 10.0 * delta))
		_pivot.position.y = 0.0


func _build_visuals() -> void:
	# Pivot sits at the feet so scaling Y squashes towards the ground.
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)

	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = STAND_HEIGHT
	body.mesh = capsule
	body.position.y = STAND_HEIGHT * 0.5
	body.material_override = _material(Color(0.16, 0.17, 0.22))
	_pivot.add_child(body)

	var belly := MeshInstance3D.new()
	var belly_mesh := SphereMesh.new()
	belly_mesh.radius = 0.33
	belly_mesh.height = 0.95
	belly.mesh = belly_mesh
	belly.position = Vector3(0.0, 0.7, -0.17)
	belly.material_override = _material(Color(0.96, 0.95, 0.9))
	_pivot.add_child(belly)

	var beak := MeshInstance3D.new()
	var beak_mesh := BoxMesh.new()
	beak_mesh.size = Vector3(0.22, 0.1, 0.22)
	beak.mesh = beak_mesh
	beak.position = Vector3(0.0, 1.22, -0.45)
	beak.material_override = _material(Color(1.0, 0.68, 0.1))
	_pivot.add_child(beak)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.07
		eye_mesh.height = 0.14
		eye.mesh = eye_mesh
		eye.position = Vector3(0.14 * side, 1.38, -0.37)
		eye.material_override = _material(Color.WHITE)
		_pivot.add_child(eye)

		var foot := MeshInstance3D.new()
		var foot_mesh := BoxMesh.new()
		foot_mesh.size = Vector3(0.22, 0.08, 0.32)
		foot.mesh = foot_mesh
		foot.position = Vector3(0.16 * side, 0.04, -0.12)
		foot.material_override = _material(Color(1.0, 0.68, 0.1))
		_pivot.add_child(foot)

	# Fake blob shadow so jumps read clearly without real-time shadows.
	var shadow := MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 0.45
	shadow_mesh.bottom_radius = 0.45
	shadow_mesh.height = 0.01
	shadow.mesh = shadow_mesh
	shadow.name = "BlobShadow"
	var shadow_mat := _material(Color(0, 0, 0, 0.3))
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override = shadow_mat
	add_child(shadow)


func _process(_delta: float) -> void:
	# Keep the blob shadow on the ground while the player is in the air.
	var shadow := get_node_or_null("BlobShadow") as Node3D
	if shadow:
		shadow.position.y = 0.02 - position.y
		var s := clampf(1.0 - position.y * 0.25, 0.4, 1.0)
		shadow.scale = Vector3(s, 1.0, s)


static func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	return mat
