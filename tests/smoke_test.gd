extends SceneTree
## Headless gameplay smoke test. Run with:
##   godot --headless --fixed-fps 60 -s res://tests/smoke_test.gd
## Prints "SMOKE TEST PASSED" and exits 0 on success, exits 1 on failure.

var _failures: Array[String] = []
var _main: RunnerGame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_main = load("res://scenes/game/main.tscn").instantiate() as RunnerGame
	root.add_child(_main)
	await _frames(5)

	_check(_main.state == RunnerGame.State.READY, "starts in READY")

	# A tap starts the run.
	_tap()
	await _frames(2)
	_check(_main.state == RunnerGame.State.RUNNING, "tap starts the run")

	# Swipe right moves one lane over.
	_swipe(Vector2(360, 900), Vector2(560, 900))
	await _frames(30)
	_check(_main.player.lane == 1, "swipe right changes lane")
	_check(is_equal_approx(_main.player.position.x, 2.0), "player reaches right lane (x=%.2f)" % _main.player.position.x)
	_swipe(Vector2(360, 900), Vector2(160, 900))
	await _frames(30)
	_check(_main.player.lane == 0, "swipe left changes lane back")

	# Swipe up jumps and lands again.
	_swipe(Vector2(360, 900), Vector2(360, 700))
	await _frames(10)
	_check(_main.player.position.y > 0.5, "swipe up jumps (y=%.2f)" % _main.player.position.y)
	await _frames(50)
	_check(_main.player.is_grounded(), "player lands after a jump")

	# Swipe down slides with a shorter hitbox.
	_swipe(Vector2(360, 700), Vector2(360, 900))
	await _frames(2)
	_check(_main.player.is_sliding(), "swipe down slides")
	_check(_main.player.hitbox().size.y < 1.0, "slide shrinks the hitbox")
	await _frames(60)
	_check(not _main.player.is_sliding(), "slide ends")

	# Run for a while with collisions ignored to exercise recycling and coins.
	_main.track.player_hit.disconnect(_main._on_player_hit)
	var hits := [0]
	var count_hit := func(_kind: StringName) -> void: hits[0] += 1
	_main.track.player_hit.connect(count_hit)
	var start_distance: float = _main.distance
	await _frames(60 * 20)
	var travelled: float = _main.distance - start_distance
	_check(travelled > 200.0, "track scrolls (travelled %.1f)" % travelled)
	_check(hits[0] > 0, "obstacles spawn and can hit the player (%d hits)" % hits[0])
	_check(_main.speed > RunnerGame.START_SPEED, "speed ramps up (%.2f)" % _main.speed)
	print("coins collected while idling: %d, score %d" % [_main.track.coins(), _main.score()])
	_main.track.player_hit.disconnect(count_hit)
	_main.track.player_hit.connect(_main._on_player_hit)

	# Running into a wall ends the run.
	_place_wall_ahead()
	await _frames(60)
	_check(_main.state == RunnerGame.State.GAME_OVER, "hitting a wall ends the run")

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAILED: ", f)
		print("SMOKE TEST FAILED")
		quit(1)


func _place_wall_ahead() -> void:
	# Drop a wall into the player's lane a few metres ahead, in whichever
	# segment covers that spot.
	var target_z := -4.0
	for segment: Node3D in _main.track._segments:
		if segment.position.z >= target_z and segment.position.z - Track.SEGMENT_LENGTH < target_z:
			var items := segment.get_node("Items")
			for child in items.get_children():
				child.free()
			var wall: Node3D = _main.track._obstacle(&"wall", _main.player.lane, target_z - segment.position.z)
			items.add_child(wall)
			return
	_failures.append("could not find a segment to place a wall in")


func _check(condition: bool, label: String) -> void:
	print(("ok   " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _tap() -> void:
	_touch(Vector2(360, 640), true)
	_touch(Vector2(360, 640), false)


func _swipe(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = to
	drag.relative = to - from
	root.push_input(drag)
	_touch(to, false)


func _touch(pos: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = pos
	touch.pressed = pressed
	root.push_input(touch)
