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
	var settings_path: String = "user://presentation_settings.json"
	var had_settings: bool = FileAccess.file_exists(settings_path)
	var old_settings: String = FileAccess.get_file_as_string(settings_path) if had_settings else ""
	level._set_preferences(false, false)
	ui.set_preferences(false, false)
	check(ui.size.x >= 360 and ui.size.y >= 640, "HUD fills the viewport")
	check(ui.get_parent() is CanvasLayer, "HUD is camera independent")
	check(ui.ready_label.visible and ui.ready_label.text.begins_with("READY"), "Start displays a ready message")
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
	check(level.wisp_visual.body.hframes == 8, "Spirit has eight directional sprite poses")
	for direction_index in range(8):
		level.bubble_position = level.wisp_position + Vector2.from_angle(direction_index * PI / 4) * 80
		level._sync_visuals()
		check(level.wisp_visual.body.frame == direction_index, "Spirit faces the bubble in direction %d" % direction_index)
	level._reset_level()
	check(level.bubble_visual.body is Sprite2D and level.bubble_visual.seed is Sprite2D, "Bubble and seed use textured sprites")
	check(level.bubble_visual.seed.scale == Vector2.ONE * 1.6 and level.seed_visual.body.scale == level.bubble_visual.seed.scale, "Larger bubble seed keeps its size when revealed at delivery")
	var bubble = level.bubble_visual
	check(bubble.animator.has_animation("float"), "Bubble uses looping keyframe animation")
	var bubble_ground: Vector2 = level.bubble_position
	bubble.animator.seek(0, true)
	bubble.animator.advance(0.8)
	check(bubble.float_root.position.length() > 1 and bubble.shell.scale != Vector2.ONE, "Bubble keyframes float and wobble the shell")
	check(absf(bubble.highlights.rotation) > 0.1 and bubble.highlights.get_child_count() == 2, "Separate sprite highlights move around the rim")
	check(bubble.seed_sway.position.x > 1 and bubble.seed_sway.rotation > 0, "Seed and glow sway together")
	check(level.bubble_position == bubble_ground and bubble.seed.scale == Vector2.ONE * 1.6, "Animation preserves logical bubble position and seed size")
	bubble.pulse()
	bubble.accent.custom_step(0.1)
	check(bubble.cosmetic.scale.x > 1 and bubble.shell.scale != Vector2.ONE, "Pickup pulse and looping wobble use independent transforms")
	level._set_paused(true)
	var frozen_bubble_time: float = bubble.animator.current_animation_position
	await create_timer(0.1).timeout
	check(is_equal_approx(bubble.animator.current_animation_position, frozen_bubble_time), "Pause freezes bubble loop")
	level._set_paused(false)
	level._set_preferences(true, false)
	bubble.refresh(level.ambient_phase + 1, 12)
	check(bubble.float_root.position == Vector2.ZERO and bubble.shell.scale == Vector2.ONE and bubble.seed_sway.position == Vector2(0, 4) and bubble.highlights.rotation == 0, "Reduced motion restores neutral bubble poses")
	level._set_preferences(false, false)
	ui.set_preferences(false, false)
	level._reset_level()
	check(bubble.animator.current_animation_position == 0, "Recovery resets the bubble loop")
	var cull_camera: Vector2 = level.camera.position
	level.camera.position.y = 320
	level.ambient_phase += 1
	level._sync_visuals()
	check(bubble.animator.current_animation_position == 0, "Off-screen bubble animation does not advance")
	level.camera.position = cull_camera
	level._sync_visuals()
	check(bubble.animator.current_animation_position <= 0.05, "Returning bubble resumes without off-screen catch-up")
	level._reset_level()
	check(level.motes[0].body is Sprite2D and level.pool.body is Sprite2D, "Gems and pool use sprites")
	check(level.motes[0].body.scale == Vector2.ONE * 1.6, "Dew sprites are 60 percent larger")
	check(is_equal_approx(level.motes[0].shadow.scale.x * 28, level.motes[0].body.scale.x * 10), "Dew shadow matches the visible diamond width, excluding its glow")
	check(level.pool.z_index < level.bubble_visual.z_index, "Pool renders beneath the bubble")
	check(level.splash.gravity.y > 0 and level.splash.color.a == 1, "Water droplets use gravity and stay opaque")
	check(level.splash.initial_velocity_min == 100 and level.splash.initial_velocity_max == 150 and level.splash.lifetime == 1.4, "Seed splash launches higher and lasts through the droplets' fall")
	check(level.feedback.LIMIT + level.pool_magic.amount + level.splash.amount + level.pop_visual.particles.size() + level.blow_particles.size() + level.TRAIL_LIMIT <= 64, "Combined particle and flower budget remains capped")
	check(level.pool_magic.direction == Vector2.UP and level.pool_magic.spread == 0 and level.pool_magic.gravity == Vector2.ZERO, "Pool magic travels straight upward")
	check(level.pool_magic.color.a == 1 and not level.pool_magic.emitting, "Pool magic is opaque and skips off-screen emission")
	level._update_flower_trail()
	check(not level.trail_roots[0].visible, "Stationary bubble creates no flower trail")
	level.bubble_position += Vector2(0, -level.TRAIL_SPACING_MAX)
	level._update_flower_trail()
	check(level.trail_roots[0].visible and level.trail_roots[0].position.y > level.bubble_position.y, "Moving bubble leaves flowers behind it")
	check(level.trail_roots[0].get_parent() == level.world and level.trail_roots[0].z_index == level.bubble_visual.z_index and not level.trail_roots[0].y_sort_enabled, "Flower groups Y-sort at their ground origins with actors")
	check(level.trail_shadows[0].get_parent() == level.trail_roots[0] and level.trail_roots[0].get_child(0) == level.trail_shadows[0], "Sprite shadows render beneath their flowers in the same sorted group")
	check(level.trail_flowers[0].modulate.a == 1, "Trail flowers remain opaque")
	check(absf(level.trail_roots[0].position.x - level.bubble_position.x) <= level.BUBBLE_RADIUS, "Flowers scatter across the bubble width")
	check(level.trail_spacing >= level.TRAIL_SPACING_MIN and level.trail_spacing <= level.TRAIL_SPACING_MAX, "Random flower spacing stays within bounds")
	var flower_types: Dictionary = {}
	level.trail_tweens[0].custom_step(0.15)
	var flower_scale: Vector2 = level.trail_roots[0].scale
	level._set_paused(true)
	await create_timer(0.1).timeout
	check(level.trail_roots[0].scale == flower_scale, "Pause freezes flower blooming")
	level._set_paused(false)
	level.trail_tweens[0].custom_step(6)
	check(not level.trail_roots[0].visible and not level.trail_shadows[0].is_visible_in_tree(), "Trail flowers and shadows expire together")
	for index in range(30):
		level._bloom_trail_flower(level.bubble_position)
		var current: int = (level.trail_index + level.TRAIL_LIMIT - 1) % level.TRAIL_LIMIT
		flower_types[level.trail_flowers[current].texture.region.position.x] = true
	check(level.trail_flowers.size() == level.TRAIL_LIMIT, "Repeated flowers reuse a bounded sprite pool")
	check(level.trail_textures.size() == 4 and flower_types.size() > 1, "Trail mixes different flower shapes and palettes")
	level._reset_level()
	check(not level.trail_roots[0].visible and not level.trail_shadows[0].is_visible_in_tree() and level.trail_distance == 0, "Recovery clears flowers and shadows and resets spacing")
	for repeat in range(10):
		level.feedback.burst(level.wisp_position, Color(1, 1, 1, 0.2), 8)
	var active_particles: int = 0
	for particle in level.feedback.particles:
		if particle.visible:
			active_particles += 1
		check(particle.modulate.a == 1, "Decorative particle opacity stays at one")
	check(active_particles <= level.feedback.LIMIT, "Repeated effects cannot exceed pool capacity")
	var particle_position: Vector2 = level.feedback.particles[0].position
	level._set_paused(true)
	level.feedback._process(0.5)
	check(level.feedback.particles[0].position == particle_position, "Pause freezes feedback particles")
	check(level.splash.speed_scale == 0, "Pause freezes gravity splash")
	level._set_paused(false)
	level.feedback._process(0.1)
	check(level.feedback.particles[0].position != particle_position, "Resume continues feedback particles")
	level._set_preferences(true, true)
	check(level.feedback.muted and level.bubble_visual.reduced_motion, "Preferences reach sound and actor effects")
	level.feedback.clear()
	level.feedback.burst(level.wisp_position, Color.WHITE, 12)
	active_particles = 0
	for particle in level.feedback.particles:
		active_particles += int(particle.visible)
	check(active_particles == 4, "Reduced motion caps new bursts at four particles")
	level.feedback.clear()
	level._burst(Vector2(1000, -1000), Color.WHITE, 8)
	check(not level.feedback.particles[0].visible, "Off-screen rewards do not start new particles")
	level.bubble_visual.pulse()
	check(level.bubble_visual.cosmetic.scale == Vector2.ONE, "Reduced motion suppresses squash")
	level._camera_nudge()
	check(level.camera.offset == Vector2.ZERO, "Reduced motion suppresses camera nudge")
	level.feedback.unlocked = true
	level.feedback.play("pickup")
	check(not level.feedback.players[0].playing, "Muted feedback does not play audio")
	level._load_preferences()
	check(ui.reduced_motion and ui.muted, "Presentation settings persist")
	level._set_preferences(false, false)
	ui.set_preferences(false, false)
	level._reset_level()
	active_particles = 0
	for particle in level.feedback.particles:
		active_particles += int(particle.visible)
	check(active_particles <= 6, "Restart clears old particles before shrine formation")
	check(level.feedback.sounds.size() == 9, "Original lightweight sound palette is available")
	level.feedback.clear()
	level.feedback.unlocked = false
	level.feedback.play("blow")
	check(not level.feedback.players[0].playing, "Audio remains locked before interaction")
	level.feedback.unlocked = true
	level.feedback.clear()
	level.feedback.play("pickup")
	check(level.feedback.players[0].playing, "Unlocked audio plays an original cue")
	level.feedback.play("pickup")
	check(not level.feedback.players[1].playing, "Repeated cues are rate limited")
	level.feedback.set_frozen(true)
	check(level.feedback.players[0].stream_paused, "Backgrounding pauses active audio")
	level.feedback.set_frozen(false)
	level.feedback.clear()
	var logical_wisp: Vector2 = level.wisp_position
	var logical_view: Rect2 = level._view_rect()
	level._set_camera_offset(Vector2(0, 2))
	check(level.wisp_position == logical_wisp and level._view_rect() == logical_view, "Cosmetic camera offset does not change gameplay bounds or position")
	level._set_camera_offset(Vector2.ZERO)
	level.bubble_visual.pulse(1.04, 1)
	level.bubble_visual.accent.custom_step(0.1)
	check(level.bubble_visual.cosmetic.scale.x > 1 and level.bubble_visual.cosmetic.scale.y < 1, "Vertical collision squash follows the impact axis")
	level.bubble_visual.clear_accent()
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
	check(level.pool_magic.emitting and level.pool_magic.visible, "Pool emits magic when visible")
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
	await process_frame
	await process_frame
	check(ui.card.get_global_rect().end.y <= ui.size.y and ui.card.position.y >= 0, "Pause card fits portrait screen")
	ui._touch(20, ui.motion_toggle.get_global_rect().get_center(), true)
	check(ui.reduced_motion and level.reduced_motion, "Touch toggles reduced motion once")
	ui._touch(21, ui.sound_toggle.get_global_rect().get_center(), true)
	check(ui.muted and level.feedback.muted, "Touch toggles sound mute once")
	level._set_preferences(false, false)
	ui.set_preferences(false, false)
	level._set_paused(false)
	level.bubble_visual.pulse()
	level.bubble_visual.accent.custom_step(0.1)
	var paused_scale: Vector2 = level.bubble_visual.cosmetic.scale
	level._set_paused(true)
	await create_timer(0.1).timeout
	check(level.bubble_visual.cosmetic.scale == paused_scale, "Pause freezes cosmetic actor tween")
	level._set_paused(false)
	level.bubble_visual.clear_accent()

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
	level._update_effects()
	check(level.blow_line.visible and level.blow_line.scale.y > 2.5 and level.blow_particles[0].scale.x > 1, "Breath has a wider stream and larger sparkles")
	check(level.camera_started and level.bubble_velocity.y < 0, "Blow starts upward travel")
	check(ui.ready_tween != null and ui.ready_label.visible, "Blow starts fading the ready message")
	ui.ready_tween.custom_step(0.15)
	check(ui.ready_label.modulate.a > 0 and ui.ready_label.modulate.a < 1, "Ready message fades smoothly")
	ui.ready_tween.custom_step(0.3)
	check(not ui.ready_label.visible, "Ready message hides after fading")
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
	check(ui.ready_label.visible, "Restart displays ready message again")
	check(ui.ready_label.modulate.a == 1, "Restart restores ready message opacity")
	level.bubble_position = level.wisp_position + Vector2(0, -200)
	level.touch_blow = true
	level._update_bubble(0)
	check(not ui.ready_message, "Blow fades ready message even outside bubble range")
	level._reset_level()

	var save_path: String = "user://meadow_progress.json"
	var existed: bool = FileAccess.file_exists(save_path)
	var old_save: String = FileAccess.get_file_as_string(save_path) if existed else ""
	level.bubble_position = level.pool.position
	level._check_goal()
	check(level.level_complete and not ui.overlay.visible, "Delivery delays the completion panel")
	level._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(level.feedback.frozen and level.splash.speed_scale == 0, "Backgrounding freezes delivery effects")
	check(level.pool_magic.speed_scale == 0, "Backgrounding freezes rising pool magic")
	var delivery_elapsed: float = level.delivery_tween.get_total_elapsed_time()
	await create_timer(0.15).timeout
	check(is_equal_approx(level.delivery_tween.get_total_elapsed_time(), delivery_elapsed), "Finale timing does not advance while backgrounded")
	level._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not level.feedback.frozen and level.splash.speed_scale == 1, "Returning resumes delivery effects")
	await create_timer(1.7).timeout
	check(not level.bubble_visual.visible and level.seed_visual.visible, "Centered bubble pops and reveals the seed")
	check(not level.bubble_visual.shadow.is_visible_in_tree() and not level.pop_visual.shadow.is_visible_in_tree() and not level.seed_visual.shadow.is_visible_in_tree(), "Pool pop removes the bubble shadow without replacement shadows")
	check(level.seed_visual.z_index > level.pool.z_index, "Delivery seed renders above water")
	await create_timer(1.1).timeout
	check(not level.seed_visual.visible and not ui.overlay.visible, "Seed drops before results appear")
	check(level.splash.emitting, "Seed landing triggers the splash")
	await create_timer(2.0).timeout
	check(level.level_complete and ui.overlay.visible and not ui.resume_button.visible, "Delivery opens a completion panel")
	check(ui.star_row.visible, "Completion displays earned stars")
	await create_timer(0.85).timeout
	check(ui.stars[0].modulate == Color("#e5bb61") and ui.stars[1].modulate == Color("#e5bb61") and ui.stars[2].modulate == Color("#849889"), "Only earned stars turn gold")
	check(ui.card.get_global_rect().end.y <= ui.size.y, "Results card fits portrait screen")
	check(FileAccess.file_exists(save_path), "Delivery persists results")
	if existed:
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		file.store_string(old_save)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	level._reset_level()
	if had_settings:
		var settings_file := FileAccess.open(settings_path, FileAccess.WRITE)
		settings_file.store_string(old_settings)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))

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
		level.bubble_visual.animator.seek(0, true)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\bubble-neutral.png")
		level.bubble_visual.animator.advance(0.8)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\bubble-wobble.png")
		level.bubble_position = level.motes[0].position
		level._check_motes()
		level._sync_visuals()
		await create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\reward.png")
		level._start_pop("Take a breath. Try again")
		await create_timer(0.08).timeout
		level.pop_visual.progress = 0.35
		level.pop_visual.refresh_pop()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\recovery.png")
		level._reset_level()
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
		level._set_paused(false)
		level.camera.position.y = 320
		level.bubble_position = level.pool.position
		level._sync_visuals()
		# Avoid changing the user's result save while capturing the finale.
		var screenshot_save: String = FileAccess.get_file_as_string(save_path) if existed else ""
		level._check_goal()
		await create_timer(2.7).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\splash.png")
		await create_timer(2.9).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "\\results.png")
		if existed:
			var screenshot_file := FileAccess.open(save_path, FileAccess.WRITE)
			screenshot_file.store_string(screenshot_save)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Meadow MVP: %d checks, %d failures" % [checks, failures])
	level.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
