extends Node3D
## Placeholder boot scene. Gameplay lives in res://scenes/game/ and will
## replace this as the main scene in project.godot.

@export var spin_speed := 1.2

@onready var _tux: Node3D = $Tux


func _process(delta: float) -> void:
	_tux.rotate_y(spin_speed * delta)
