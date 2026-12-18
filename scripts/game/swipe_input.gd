class_name SwipeInput
extends Node
## Turns touch swipes (and keyboard on desktop) into
## four-way swipe and tap signals. A swipe fires as soon as the finger
## travels far enough, so the game reacts mid-gesture instead of on release.
## Mouse drags work on desktop because project.godot enables
## pointing/emulate_touch_from_mouse, so we only listen to touch events.

signal swiped(direction: Vector2i) ## (-1,0) left, (1,0) right, (0,-1) up, (0,1) down
signal tapped

## Swipe threshold as a fraction of the shorter screen side.
@export var threshold_ratio := 0.05

var _start := Vector2.ZERO
var _tracking := false
var _fired := false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if event.pressed:
			_begin(event.position)
		else:
			_end()
	elif event is InputEventScreenDrag:
		if event.index == 0:
			_drag(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.physical_keycode)


func _begin(pos: Vector2) -> void:
	_start = pos
	_tracking = true
	_fired = false


func _drag(pos: Vector2) -> void:
	if not _tracking or _fired:
		return
	var delta := pos - _start
	var viewport_size := get_viewport().get_visible_rect().size
	var threshold := minf(viewport_size.x, viewport_size.y) * threshold_ratio
	if delta.length() < threshold:
		return
	_fired = true
	if absf(delta.x) > absf(delta.y):
		swiped.emit(Vector2i(signi(int(delta.x)), 0))
	else:
		swiped.emit(Vector2i(0, signi(int(delta.y))))


func _end() -> void:
	if _tracking and not _fired:
		tapped.emit()
	_tracking = false
	_fired = false


func _key(keycode: Key) -> void:
	match keycode:
		KEY_LEFT, KEY_A:
			swiped.emit(Vector2i(-1, 0))
		KEY_RIGHT, KEY_D:
			swiped.emit(Vector2i(1, 0))
		KEY_UP, KEY_W, KEY_SPACE:
			swiped.emit(Vector2i(0, -1))
		KEY_DOWN, KEY_S:
			swiped.emit(Vector2i(0, 1))
		KEY_ENTER, KEY_KP_ENTER:
			tapped.emit()
