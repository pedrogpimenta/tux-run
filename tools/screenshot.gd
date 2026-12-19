extends SceneTree
## Renders the game after a few seconds of running and saves a PNG.
##   godot --fixed-fps 60 -s res://tools/screenshot.gd -- out.png [seconds] [run|ready|jump|slide]
## Needs a real (or virtual) display, not --headless. Collisions are ignored.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://screenshot.png"
	var seconds := float(args[1]) if args.size() > 1 else 4.0
	var mode := args[2] if args.size() > 2 else "run"
	var main := load("res://scenes/game/main.tscn").instantiate() as RunnerGame
	root.add_child(main)
	for i in 10:
		await process_frame
	if mode != "ready":
		main.track.player_hit.disconnect(main._on_player_hit)
		main.start_run()
	for i in int(seconds * 60.0):
		await process_frame
	if mode == "showcase":
		_showcase(main)
		for i in 2:
			await process_frame
	if mode == "jump":
		main.player.jump()
	elif mode == "slide":
		main.player.slide()
	if mode in ["jump", "slide"]:
		for i in 14:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit(0)


## Clears the nearest items and lines up one of each obstacle plus fish.
func _showcase(main: RunnerGame) -> void:
	main.track.set_process(true)
	main.state = RunnerGame.State.READY
	main.player.running = false
	var placed := false
	for segment: Node3D in main.track._segments:
		if segment.position.z >= -9.0 and segment.position.z - Track.SEGMENT_LENGTH < -9.0 and not placed:
			var items := segment.get_node("Items")
			for child in items.get_children():
				child.free()
			var z := -9.0 - segment.position.z
			items.add_child(main.track._obstacle(&"wall", -1, z))
			items.add_child(main.track._obstacle(&"hurdle", 0, z + 2.5))
			items.add_child(main.track._obstacle(&"bar", 1, z))
			for i in 3:
				var fish := main.track._coin()
				fish.position = Vector3(0, 0.85, z - 2.0 - i * 2.0)
				items.add_child(fish)
			placed = true
