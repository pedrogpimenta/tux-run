class_name RunnerGame
extends Node3D
## Endless runner: wires the player, track, input and HUD together and runs
## the ready -> running -> game over loop. The Ice Shelf world (sky, water,
## snow, scenery) is built procedurally from code, see IceShelfKit.

enum State { READY, RUNNING, GAME_OVER }

const START_SPEED := 11.0
const MAX_SPEED := 26.0
const SECONDS_TO_MAX_SPEED := 120.0
const COIN_SCORE := 10
const RESTART_DELAY := 0.8
const SAVE_PATH := "user://save.cfg"
const CAMERA_HEIGHT := 4.1
const CAMERA_DISTANCE := 6.8

var state := State.READY
var speed := START_SPEED
var distance := 0.0
var elapsed := 0.0
var best_score := 0

var player: RunnerPlayer
var track: Track
var swipe: SwipeInput
var camera: Camera3D

var _score_label: Label
var _coin_label: Label
var _message_label: Label
var _game_over_time := 0.0
var _shake := 0.0
var _sky_mat: ShaderMaterial
var _water_mat: ShaderMaterial
var _snow: CPUParticles3D


func _ready() -> void:
	best_score = _load_best()
	_build_world()
	_build_hud()
	_show_message("Swipe to run!\n\nSwipe left / right to change lane\nUp to jump, down to slide")


func _physics_process(delta: float) -> void:
	if state == State.RUNNING:
		elapsed += delta
		speed = lerpf(START_SPEED, MAX_SPEED, clampf(elapsed / SECONDS_TO_MAX_SPEED, 0.0, 1.0))
		track.difficulty = clampf(elapsed / SECONDS_TO_MAX_SPEED, 0.0, 1.0)
		var step := speed * delta
		distance += step
		track.advance(step, player)
		_update_score()
	_update_camera(delta)
	_water_mat.set_shader_parameter(&"scroll", distance)
	_snow.gravity = Vector3(0.0, -1.2, speed * 1.4 if state == State.RUNNING else 0.0)


func score() -> int:
	return int(distance) + track.coins() * COIN_SCORE


func start_run() -> void:
	state = State.RUNNING
	player.running = true
	_message_label.visible = false


func _on_swiped(direction: Vector2i) -> void:
	match state:
		State.READY:
			start_run()
		State.RUNNING:
			if direction.x != 0:
				player.move_lane(direction.x)
			elif direction.y < 0:
				player.jump()
			elif direction.y > 0:
				player.slide()
		State.GAME_OVER:
			_try_restart()


func _on_tapped() -> void:
	match state:
		State.READY:
			start_run()
		State.GAME_OVER:
			_try_restart()


func _on_player_hit(_kind: StringName) -> void:
	if state != State.RUNNING:
		return
	state = State.GAME_OVER
	_game_over_time = Time.get_ticks_msec() / 1000.0
	player.crash()
	_shake = 0.5
	var final_score := score()
	var new_best := final_score > best_score
	if new_best:
		best_score = final_score
		_save_best(best_score)
	_show_message("Bonk!\n\nScore %d%s\nBest %d\n\nTap to try again" % [
		final_score, "  (new best!)" if new_best else "", best_score])


func _on_coin_collected(_total: int) -> void:
	_update_score()


func _try_restart() -> void:
	if Time.get_ticks_msec() / 1000.0 - _game_over_time < RESTART_DELAY:
		return
	get_tree().reload_current_scene()


func _update_score() -> void:
	_score_label.text = "%d" % score()
	_coin_label.text = "Fish %d" % track.coins()


func _update_camera(delta: float) -> void:
	# Follow the player sideways a little and keep a slight lag on jumps.
	var target := Vector3(player.position.x * 0.6, CAMERA_HEIGHT + player.position.y * 0.3, CAMERA_DISTANCE)
	camera.position = camera.position.lerp(target, minf(1.0, 8.0 * delta))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake * 0.4


func _show_message(text: String) -> void:
	_message_label.text = text
	_message_label.visible = true


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = preload("res://assets/shaders/sky_zone.gdshader")
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	# Flat, bright ambient keeps the palette colours true; the toon ramp does the rest.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 1.0)
	env.ambient_light_energy = 0.4
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Depth fog melts the far track into the horizon colour.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.9, 0.95, 1.0)
	env.fog_density = 1.0
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 175.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_blur = 0.6
	add_child(sun)

	# Toon water under the ice bridge, scrolled to match the run.
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(260.0, 240.0)
	plane.subdivide_width = 26
	plane.subdivide_depth = 24
	water.mesh = plane
	water.position = Vector3(0.0, IceShelfKit.WATER_Y, -100.0)
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = preload("res://assets/shaders/water_toon.gdshader")
	water.material_override = _water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.coin_collected.connect(_on_coin_collected)
	track.player_hit.connect(_on_player_hit)

	player = RunnerPlayer.new()
	player.name = "Player"
	add_child(player)

	camera = Camera3D.new()
	camera.name = "Camera"
	# Portrait screen: lock the horizontal FOV so all three lanes always fit.
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 72.0
	camera.position = Vector3(0.0, CAMERA_HEIGHT, CAMERA_DISTANCE)
	camera.rotation_degrees = Vector3(-15.0, 0.0, 0.0)
	camera.far = 220.0
	add_child(camera)
	camera.make_current()

	_build_snow()

	swipe = SwipeInput.new()
	swipe.name = "SwipeInput"
	add_child(swipe)
	swipe.swiped.connect(_on_swiped)
	swipe.tapped.connect(_on_tapped)


## Gentle snowfall in front of the camera. Gravity gets the run speed
## each frame so flakes stream past as Tux speeds up.
func _build_snow() -> void:
	_snow = CPUParticles3D.new()
	_snow.name = "Snow"
	_snow.amount = 160
	_snow.lifetime = 3.0
	_snow.preprocess = 3.0
	var flake := SphereMesh.new()
	flake.radius = 0.045
	flake.height = 0.09
	flake.radial_segments = 4
	flake.rings = 2
	var flake_mat := StandardMaterial3D.new()
	flake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_mat.albedo_color = Color(1, 1, 1, 0.9)
	# Fade flakes that drift right up to the lens instead of drawing a big blob.
	flake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	flake_mat.distance_fade_min_distance = 2.0
	flake_mat.distance_fade_max_distance = 5.0
	flake.material = flake_mat
	_snow.mesh = flake
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(9.0, 4.0, 22.0)
	_snow.position = Vector3(0.0, 7.0, -16.0)
	_snow.direction = Vector3(0.3, -1.0, 0.0)
	_snow.spread = 25.0
	_snow.initial_velocity_min = 0.8
	_snow.initial_velocity_max = 1.6
	_snow.gravity = Vector3(0.0, -1.2, 0.0)
	_snow.scale_amount_min = 0.6
	_snow.scale_amount_max = 1.4
	_snow.local_coords = false
	add_child(_snow)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_score_label = _label(56, HORIZONTAL_ALIGNMENT_LEFT)
	_score_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_score_label.position = Vector2(32, 48)
	root.add_child(_score_label)

	_coin_label = _label(44, HORIZONTAL_ALIGNMENT_RIGHT)
	_coin_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_coin_label.offset_left = -320
	_coin_label.offset_right = -32
	_coin_label.offset_top = 56
	_coin_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	root.add_child(_coin_label)

	_message_label = _label(40, HORIZONTAL_ALIGNMENT_CENTER)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_message_label)

	_update_score()


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.12, 0.2))
	label.add_theme_constant_override("outline_size", 10)
	return label


func _load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("scores", "best", 0))


func _save_best(value: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("scores", "best", value)
	cfg.save(SAVE_PATH)
