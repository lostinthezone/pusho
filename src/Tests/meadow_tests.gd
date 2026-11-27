extends SceneTree

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)


func touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	Input.parse_input_event(event)


func _run() -> void:
	root.size = Vector2i(360, 640)
	var scene: PackedScene = load("res://Scenes/Level/Level.tscn")
	var level = scene.instantiate()
	root.add_child(level)
	level.set_physics_process(false)
	await process_frame
	await process_frame
	var ui = level.touch_controls
	check(ui.size.x >= 360 and ui.size.y >= 640, "HUD fills the viewport")
	check(ui.get_parent() is CanvasLayer, "HUD is camera independent")
	check(ui.pause_button.position.x > ui.size.x / 2, "Pause is on the right")
	check(ui.get_rect().has_point(ui.stick_center), "Joystick is in the viewport")
	check(ui.get_rect().has_point(ui.blow_center), "Blow button is in the viewport")
	check(level.ground.get_used_cells().size() == 540, "Real tilemap covers the level")
	check(level.tile_query.hazardous(Vector2(100, 1940)), "Thorn collision uses tile data")
	check(level.tile_query.blocks(Vector2(20, 2200), 0), "Rocks block movement")
	check(level.tile_query.wind_at(Vector2(180, 1220)).y < 0, "Wind reads the tilemap")
	check(level.world.y_sort_enabled and level.props.y_sort_enabled, "Actors and props are Y-sorted")
	check(level.wisp_visual.animator.has_animation("hover"), "Wisp has bone/keyframe hover animation")
	check(level.wisp_visual.animator.is_playing(), "Wisp hovers while idle")
	check(level.bubble_visual.body is Sprite2D and level.bubble_visual.seed is Sprite2D, "Bubble and seed use textured sprites")
	check(level.motes[0].body is Sprite2D and level.pool.body is Sprite2D, "Gems and pool use sprites")
	check(level.pool.z_index < level.bubble_visual.z_index, "Pool renders beneath the bubble")
	check(level.splash.gravity.y > 0 and level.splash.color.a == 1, "Water droplets use gravity and stay opaque")
	check(ui.stick_sprite is Sprite2D and ui.knob_sprite is Sprite2D, "Touch joystick uses sprites")
	check(level.wisp_visual.breath_ring is TextureProgressBar, "Breath ring uses a radial texture control")
	level.wisp_visual.progress = 0.5
	level.wisp_visual.refresh(0, level.WISP_HOVER_HEIGHT)
	check(is_equal_approx(level.wisp_visual.breath_ring.value, 50), "Sprite breath ring tracks breath")
	level.pop_visual.progress = 0
	level.pop_visual.refresh_pop()
	var pop_start: float = level.pop_visual.particles[0].position.length()
	level.pop_visual.progress = 0.5
	level.pop_visual.refresh_pop()
	check(level.pop_visual.particles[0].position.length() > pop_start and level.pop_visual.particles[0].modulate.a == 1, "Pop sprites expand and remain opaque")
	var distant_mote_phase: float = level.motes[4].phase
	var distant_enemy_phase: float = level.enemies[0].phase
	var distant_pool_phase: float = level.pool.phase
	var shrine_phase: float = level.shrines[0].phase
	var old_enemy_position: Vector2 = level.enemies[0].position
	level.ambient_phase += 1.0
	level.enemy_time += 1.0
	level._update_enemies()
	level._sync_visuals()
	check(level.enemies[0].position != old_enemy_position, "Off-screen enemies keep moving")
	check(level.enemies[0].phase == distant_enemy_phase, "Off-screen enemies skip visual refresh")
	check(level.motes[4].phase == distant_mote_phase and level.pool.phase == distant_pool_phase, "Off-screen gems and pool skip refresh")
	check(level.shrines[0].phase == shrine_phase, "Unchanged static shrine is not refreshed")
	level.collected_motes.append(0)
	level.motes[0].hide()
	var collected_phase: float = level.motes[0].phase
	level.ambient_phase += 1.0
	level._sync_visuals()
	check(level.motes[0].phase == collected_phase, "Collected gem is not refreshed")
	level.camera.position.y = 400
	level._sync_visuals()
	check(level.motes[4].phase == level.ambient_phase and level.pool.phase == level.ambient_phase, "Visuals refresh when entering the viewport")
	level.checkpoint_index = 1
	level._sync_visuals()
	check(level.shrines[1].static_dirty, "Off-screen shrine activation stays pending")
	level.camera.position.y = 1840
	level._sync_visuals()
	check(not level.shrines[1].static_dirty and level.shrines[1].active, "Activated shrine redraws when visible")
	level._reset_level()
	check(level.wisp_visual.sprite_root.get_node("Skeleton2D").get_child_count() == 1, "Wisp has only a body bone, no feet")
	level.wisp_visual.animator.advance(0.6)
	check(absf(level.wisp_visual.sprite_root.get_node("Skeleton2D/Body").position.y) > 1, "Hover animation visibly bobs the body")
	var initial_ui_height: float = ui.size.y
	root.size = Vector2i(360, 780)
	await process_frame
	await process_frame
	check(ui.size.y > initial_ui_height, "HUD expands on taller phones")
	check(is_equal_approx(ui.blow_center.y, ui.size.y - 86), "Touch buttons remain bottom-anchored after resize")
	check(level._view_rect().end.y <= level.LEVEL_HEIGHT + 0.1, "Tall-phone camera stays inside level")
	root.size = Vector2i(360, 640)
	await process_frame
	await process_frame

	touch(0, ui.stick_center + Vector2(35, 0), true)
	touch(1, ui.blow_center, true)
	await process_frame
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = ui.stick_center + Vector2(35, 0)
	Input.parse_input_event(drag)
	await process_frame
	check(level.touch_move.x > 0.5, "Touch stick moves immediately")
	check(level.touch_blow, "Blow works while moving")
	touch(0, ui.stick_center, false)
	await process_frame
	check(level.touch_move == Vector2.ZERO and level.touch_blow, "Releasing movement keeps blow held")
	touch(1, ui.blow_center, false)
	await process_frame
	check(not level.touch_blow, "Blow releases correctly")
	ui._touch(9, Vector2(110, 320), true)
	check(ui.stick_center == Vector2(110, 320) and level.touch_move == Vector2.ZERO, "Floating stick starts at the left-side touch")
	ui._stick(Vector2(112, 320))
	check(level.touch_move == Vector2.ZERO, "Joystick dead zone prevents tiny accidental movement")
	ui._stick(Vector2(210, 320))
	check(is_equal_approx(level.touch_move.x, 1), "Joystick reaches full speed beyond its rim")
	check(ui.stick_center == Vector2(110, 320), "Joystick center stays fixed beyond its rim")
	ui._stick(Vector2(110, 320))
	check(level.touch_move == Vector2.ZERO, "Returning to the original center stops movement")
	ui._stick(Vector2(80, 320))
	check(level.touch_move.x < 0, "Joystick reverses across the original center")
	ui._touch(9, Vector2(80, 320), false)
	check(level.touch_move == Vector2.ZERO and ui.stick_center == ui.stick_home, "Joystick release resets movement and visual position")

	var camera_before: Vector2 = level.camera.position
	touch(3, ui.pause_button.position + Vector2(20, 20), true)
	await process_frame
	check(level.paused and ui.overlay.visible, "Touch opens the pause menu")
	level._physics_process(1)
	check(level.camera.position == camera_before, "Pause freezes scrolling")
	check(level.touch_move == Vector2.ZERO and not level.touch_blow, "Pause clears held controls")
	level._set_paused(false)

	level.wisp_position = Vector2(-1000, -1000)
	level._clamp_player()
	var view: Rect2 = level._view_rect()
	check(view.has_point(level.wisp_position - Vector2(0, level.WISP_HOVER_HEIGHT + 48)), "Hovering head stays visible above the top edge")
	level.wisp_position = Vector2(1000, 10000)
	level._clamp_player()
	check(view.has_point(level.wisp_position + Vector2(0, 8)), "Shadow stays visible below the bottom edge")
	level.wisp_position = Vector2(100, 1940)
	level.camera.position.y = 1900
	level._clamp_player()
	check(level.wisp_position == Vector2(100, 1940), "Wisp may hover over thorns without snapping to a lane")
	level.wisp_position = Vector2(20, 1900)
	level.touch_move = Vector2(0, -1)
	level._update_wisp(0.1)
	check(level.wisp_position.y < 1900 and level.wisp_position.x == 20, "Wisp moves through rock tiles at the screen edge")

	level._reset_level()
	level.touch_blow = true
	level._update_bubble(0.1)
	check(level.camera_started and level.bubble_velocity.y < 0, "Blow starts upward travel")
	level.touch_blow = false
	var old_camera_y: float = level.camera.position.y
	level._update_camera(1)
	check(is_equal_approx(old_camera_y - level.camera.position.y, 24), "Default scroll is 24 pixels per second")
	level.bubble_position.y = old_camera_y + 100
	level._update_camera(1)
	check(level.camera.position.y <= old_camera_y, "Camera never follows downward")

	level.collected_motes.append(0)
	level.bubble_position = level.checkpoint_positions[1] + Vector2(0, -30)
	level._check_checkpoints()
	check(level.checkpoint_index == 1, "Bubble activates a shrine")
	level.collected_motes.append(1)
	level._start_pop("Test")
	check(not level.bubble_visual.visible and level.pop_visual.visible, "Pop hides bubble and shows sparkles")
	level._physics_process(0.3)
	check(level.pop_age >= 0, "Recovery waits for the pop effect")
	level._physics_process(0.3)
	check(level.pop_age < 0 and level.wisp_position == level.checkpoint_position + Vector2(0, 60), "Recovery places Wisp below the active shrine")
	check(level.bubble_position == level.checkpoint_position + Vector2(0, -18), "Bubble respawns at the shrine")
	check(level.collected_motes == [0], "Checkpoint restores pickups without duplication")
	check(level._view_rect().has_point(level.wisp_position), "Respawn is on-screen")

	level._reset_level()
	level.bubble_position = level.enemies[0].position
	level._update_bubble(0)
	check(level.pop_age == 0 and level.pop_count == 1, "Enemy contact pops bubble")
	level._reset_level()
	level.bubble_position = Vector2(100, 1940)
	level._update_bubble(0)
	check(level.pop_count == 1, "Thorn contact pops bubble")
	level._reset_level()
	level.bubble_position = Vector2(62, 2200)
	level.bubble_velocity = Vector2(-100, 0)
	level._update_bubble(0.1)
	check(level.bubble_velocity.x > 0 and level.pop_count == 0, "Rock walls bounce without popping")
	level._reset_level()
	level.bubble_position = level.wisp_position + Vector2(0, -60)
	level.touch_blow = true
	level._update_bubble(0.1)
	check(level.bubble_visual.height == 12, "Hovering player does not lift bubble")

	level._reset_level()
	level._set_paused(true)
	await process_frame
	await process_frame
	var restart_point: Vector2 = ui.restart_button.get_global_rect().get_center()
	touch(4, restart_point, true)
	await process_frame
	check(not level.paused and not ui.overlay.visible, "Touch restart closes pause menu")
	check(level.checkpoint_index == 0 and level.pop_count == 0 and level.collected_motes.is_empty(), "Restart resets all progress")

	var save_path: String = "user://meadow_progress.json"
	var existed: bool = FileAccess.file_exists(save_path)
	var old_save: String = FileAccess.get_file_as_string(save_path) if existed else ""
	level.bubble_position = level.pool.position
	level._check_goal()
	check(level.level_complete and not ui.overlay.visible, "Delivery delays the completion panel")
	await create_timer(1.7).timeout
	check(not level.bubble_visual.visible and level.seed_visual.visible, "Centered bubble pops and reveals the seed")
	check(level.seed_visual.z_index > level.pool.z_index, "Delivery seed renders above water")
	await create_timer(1.1).timeout
	check(not level.seed_visual.visible and not ui.overlay.visible, "Seed drops before results appear")
	check(level.splash.emitting, "Seed landing triggers the splash")
	await create_timer(2.0).timeout
	check(level.level_complete and ui.overlay.visible and not ui.resume_button.visible, "Delivery opens a completion panel")
	check(FileAccess.file_exists(save_path), "Delivery persists results")
	if existed:
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		file.store_string(old_save)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	level._reset_level()

	# Confirm a continuous bubble-width route through the authored tilemap.
	var reached: Dictionary = {Vector2i(4, 55): true}
	var queue: Array[Vector2i] = [Vector2i(4, 55)]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + direction
			if next.x < 1 or next.x > 7 or next.y < 4 or next.y > 55 or reached.has(next):
				continue
			if level._body_clear(Vector2(next * 40) + Vector2(20, 20), 22, 0):
				reached[next] = true
				queue.append(next)
	check(reached.has(Vector2i(4, 4)), "A bubble-width route exists from start to goal")

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--capture":
		# Show layers only for screenshots, preserving profiling visibility overrides.
		level.ground.show()
		level.props.show()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\meadow.png")
		level.camera.position.y = 1520
		level.wisp_position = Vector2(220, 1740)
		level.bubble_position = Vector2(220, 1660)
		level._sync_visuals()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\enemies.png")
		level._set_paused(true)
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\pause.png")
	print("Meadow MVP: %d checks, %d failures" % [checks, failures])
	level.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
