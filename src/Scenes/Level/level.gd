extends Node2D

const Query = preload("res://Scenes/Level/tile_query.gd")
const Visual = preload("res://Scenes/Level/actor_visual.gd")
const HUD = preload("res://Scenes/Level/touch_controls.gd")
const Feedback = preload("res://Scenes/Level/cozy_feedback.gd")
const TILE_SIZE: float = 40.0
const LEVEL_HEIGHT: float = 2400.0
const MOVE_SPEED: float = 220.0
const BLOW_RANGE: float = 175.0
const BLOW_ACCELERATION: float = 300.0
const BREATH_FULL: float = 5.0
const POP_DELAY: float = 0.6
const BUBBLE_RADIUS: float = 22.0
const SAMPLE_DIRECTIONS: Array[Vector2] = [
	Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
	Vector2(0.7071, 0.7071), Vector2(-0.7071, 0.7071),
	Vector2(0.7071, -0.7071), Vector2(-0.7071, -0.7071)
]

@onready var camera: Camera2D = $Camera2D
@onready var ground: TileMapLayer = $Ground
@onready var world: Node2D = $World
@onready var props: TileMapLayer = $World/Props

var tile_query: Query
var touch_controls: HUD
var wisp_visual: Visual
var bubble_visual: Visual
var pop_visual: Visual
var seed_visual: Visual
var delivery_tween: Tween
var splash: CPUParticles2D
var pool_magic: CPUParticles2D
var feedback: Feedback
var camera_tween: Tween
var shrine_tween: Tween
var ring_tween: Tween
var shrine_ring: Sprite2D
var reduced_motion: bool = false
var sfx_muted: bool = false
var was_blowing: bool = false
var warned_low: bool = false
var was_empty: bool = false
var backgrounded: bool = false
var blow_line: Sprite2D
var blow_particles: Array[Sprite2D] = []
var blow_effect: Node2D
var wisp_position := Vector2(180, 2280)
var wisp_velocity := Vector2.ZERO
const WISP_HOVER_HEIGHT: float = 10.0
var bubble_position := Vector2(180, 2200)
var bubble_velocity := Vector2.ZERO
var breath: float = BREATH_FULL
var breath_exhausted: bool = false
var close_blow_time: float = 0.0
var touch_move := Vector2.ZERO
var touch_blow: bool = false
var paused: bool = false
var level_complete: bool = false
var camera_started: bool = false
var pop_age: float = -1.0
var pop_count: int = 0
var checkpoint_index: int = 0
var checkpoint_position := Vector2(180, 2280)
var ambient_phase: float = 0.0
var enemy_time: float = 0.0
var message: String = "Stand below the bubble and hold Blow"
var checkpoint_positions: Array[Vector2] = [
	Vector2(180, 2280), Vector2(180, 1840), Vector2(180, 1400),
	Vector2(180, 960), Vector2(180, 520)
]
var shrines: Array[Visual] = []
var motes: Array[Visual] = []
var collected_motes: Array[int] = []
var checkpoint_motes: Array[int] = []
var enemies: Array[Visual] = []
var enemy_origins: Array[Vector2] = [Vector2(180, 1620), Vector2(180, 1160), Vector2(180, 720)]
var pool: Visual
const TRAIL_LIMIT: int = 12
const TRAIL_SPACING_MIN: float = 18.0
const TRAIL_SPACING_MAX: float = 42.0
const TRAIL_ATLAS = preload("res://Assets/Art/trail_flowers.svg")
var trail_textures: Array[AtlasTexture] = []
var trail_flowers: Array[Sprite2D] = []
var trail_roots: Array[Node2D] = []
var trail_shadows: Array[Sprite2D] = []
var trail_tweens: Array[Tween] = []
var trail_previous: Vector2
var trail_distance: float = 0.0
var trail_spacing: float = randf_range(TRAIL_SPACING_MIN, TRAIL_SPACING_MAX)
var trail_index: int = 0


func _ready() -> void:
	_build_map()
	_build_actors()
	_build_effects()
	_build_hud()
	_load_preferences()
	_add_input_bindings()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_sync_visuals()
	_update_effects()


func _build_map() -> void:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(40, 40)
	var fields: Array[String] = ["height", "hazard", "surface", "wind", "overhang"]
	var types: Array[int] = [TYPE_INT, TYPE_STRING, TYPE_STRING, TYPE_VECTOR2, TYPE_BOOL]
	for index in range(fields.size()):
		tiles.add_custom_data_layer()
		tiles.set_custom_data_layer_name(index, fields[index])
		tiles.set_custom_data_layer_type(index, types[index])
	var atlas := TileSetAtlasSource.new()
	atlas.texture = preload("res://Assets/Art/meadow_tiles.svg")
	atlas.texture_region_size = Vector2i(40, 40)
	tiles.add_source(atlas, 0)
	for index in range(5):
		var cell := Vector2i(index, 0)
		atlas.create_tile(cell)
		var data: TileData = atlas.get_tile_data(cell, 0)
		data.set_custom_data("height", 2 if index == 2 else (1 if index == 3 else 0))
		data.set_custom_data("hazard", "pop" if index == 3 else "none")
		data.set_custom_data("surface", "ground")
		data.set_custom_data("wind", Vector2(0, -35) if index == 4 else Vector2.ZERO)
		data.set_custom_data("overhang", false)
		data.y_sort_origin = 16
	ground.tile_set = tiles
	props.tile_set = tiles
	for row in range(60):
		for column in range(9):
			ground.set_cell(Vector2i(column, row), 0, Vector2i(1 if column >= 2 and column <= 6 else 0, 0))
			if column == 0 or column == 8:
				props.set_cell(Vector2i(column, row), 0, Vector2i(2, 0))
	# Each obstacle has a three-tile safe route and shrines sit in clearings.
	for row in [49, 48, 38, 37, 27, 26, 16, 15]:
		var left: bool = row >= 37
		for column in ([2, 3] if left else [5, 6]):
			props.set_cell(Vector2i(column, row), 0, Vector2i(3, 0))
	for row in range(29, 33):
		ground.set_cell(Vector2i(4, row), 0, Vector2i(4, 0))
	tile_query = Query.new()
	tile_query.layers = [props, ground]


func _actor(kind: String, point: Vector2) -> Visual:
	var visual := Visual.new()
	visual.kind = kind
	if kind == "shrine":
		visual.height = 0
	visual.position = point
	world.add_child(visual)
	return visual


func _build_actors() -> void:
	for point in checkpoint_positions:
		shrines.append(_actor("shrine", point))
	for point in [Vector2(240, 2080), Vector2(140, 1700), Vector2(180, 1300), Vector2(120, 850), Vector2(230, 400)]:
		motes.append(_actor("mote", point))
	for point in enemy_origins:
		enemies.append(_actor("bee", point))
	for row in range(4, 58, 3):
		for column in [1, 7]:
			_actor("flower", Vector2(column * 40 + 20, row * 40 + 20))
	pool = _actor("pool", Vector2(180, 180))
	pool.z_index = -1
	wisp_visual = _actor("wisp", wisp_position)
	bubble_visual = _actor("bubble", bubble_position)
	pop_visual = _actor("pop", bubble_position)
	pop_visual.visible = false
	seed_visual = _actor("seed", pool.position)
	seed_visual.hide()
	trail_previous = bubble_position
	for index in range(4):
		var texture := AtlasTexture.new()
		texture.atlas = TRAIL_ATLAS
		texture.region = Rect2(index * 32, 0, 32, 40)
		trail_textures.append(texture)
	for index in range(TRAIL_LIMIT):
		var root := Node2D.new()
		world.add_child(root)
		var shadow := Sprite2D.new()
		shadow.texture = Visual.texture(9)
		shadow.position = Vector2(1, 2)
		shadow.scale = Vector2(0.55, 0.65)
		root.add_child(shadow)
		var flower := Sprite2D.new()
		flower.texture = trail_textures[0]
		flower.offset.y = -14
		root.add_child(flower)
		root.hide()
		trail_roots.append(root)
		trail_shadows.append(shadow)
		trail_flowers.append(flower)
		trail_tweens.append(null)


func _build_hud() -> void:
	touch_controls = HUD.new()
	$HUD.add_child(touch_controls)
	touch_controls.move_changed.connect(func(value: Vector2) -> void: touch_move = value)
	touch_controls.blow_changed.connect(func(value: bool) -> void: touch_blow = value)
	touch_controls.pause_pressed.connect(_toggle_pause)
	touch_controls.reset_pressed.connect(_reset_level)
	touch_controls.interacted.connect(func() -> void: feedback.unlocked = true)
	touch_controls.preferences_changed.connect(_set_preferences)


func _build_effects() -> void:
	feedback = Feedback.new()
	add_child(feedback)
	shrine_ring = Sprite2D.new()
	shrine_ring.texture = Visual.texture(11)
	shrine_ring.modulate = Color("#fff1b5")
	shrine_ring.hide()
	add_child(shrine_ring)
	splash = CPUParticles2D.new()
	splash.name = "WaterSplash"
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 20
	splash.lifetime = 1.4
	splash.explosiveness = 1.0
	splash.direction = Vector2.UP
	splash.spread = 65
	splash.initial_velocity_min = 100
	splash.initial_velocity_max = 150
	splash.gravity = Vector2(0, 180)
	splash.scale_amount_min = 0.55
	splash.scale_amount_max = 1.0
	splash.texture = Visual.texture(10)
	splash.color = Color("#b7ecea")
	add_child(splash)
	pool_magic = CPUParticles2D.new()
	pool_magic.name = "PoolMagic"
	pool_magic.position = pool.position + Vector2(0, -8)
	pool_magic.amount = 8
	pool_magic.lifetime = 1.8
	pool_magic.direction = Vector2.UP
	pool_magic.spread = 0
	pool_magic.gravity = Vector2.ZERO
	pool_magic.initial_velocity_min = 22
	pool_magic.initial_velocity_max = 35
	pool_magic.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pool_magic.emission_rect_extents = Vector2(40, 5)
	pool_magic.texture = Visual.texture(10)
	pool_magic.color = Color("#d9fced")
	pool_magic.scale_amount_min = 0.3
	pool_magic.scale_amount_max = 0.6
	pool_magic.emitting = false
	add_child(pool_magic)
	blow_effect = Node2D.new()
	blow_effect.z_index = -1
	add_child(blow_effect)
	for origin in enemy_origins:
		var line := Sprite2D.new()
		line.texture = preload("res://Assets/Art/breath_line.svg")
		line.position = origin
		line.scale = Vector2(170.0 / 8.0, 2.0 / 3.0)
		line.modulate = Color(0.95, 0.78, 0.41, 0.45 / 0.65)
		blow_effect.add_child(line)
	blow_line = Sprite2D.new()
	blow_line.texture = preload("res://Assets/Art/breath_line.svg")
	blow_line.modulate = Color("#e2fff3")
	blow_effect.add_child(blow_line)
	for index in range(4):
		var particle := Sprite2D.new()
		particle.texture = Visual.texture(10)
		particle.scale = Vector2.ONE * (2.0 / 3.0)
		blow_effect.add_child(particle)
		blow_particles.append(particle)


func _update_effects() -> void:
	var emitting: bool = _blowing() and pop_age < 0 and not level_complete and bubble_position.distance_to(wisp_position) <= BLOW_RANGE
	blow_line.visible = emitting
	for particle in blow_particles:
		particle.visible = emitting
	if not emitting:
		return
	var aim: Vector2 = (bubble_position - wisp_position).normalized()
	var start := wisp_position - Vector2(0, WISP_HOVER_HEIGHT + 24) + aim * 10
	var end := bubble_position - Vector2(0, 12)
	blow_line.position = (start + end) / 2
	blow_line.rotation = (end - start).angle()
	blow_line.scale.x = start.distance_to(end) / 8.0
	blow_line.scale.y = 1.6 + breath / BREATH_FULL * 1.4
	for index in range(blow_particles.size()):
		var t: float = fposmod(ambient_phase * 1.8 + index * 0.25, 1)
		var spread: float = sin(ambient_phase * 5 + index * PI) * 3 * sin(t * PI)
		blow_particles[index].position = start.lerp(end, t) + (end - start).normalized().orthogonal() * spread
		blow_particles[index].scale = Vector2.ONE * (0.65 + breath / BREATH_FULL * 0.5)
		blow_particles[index].modulate = Color("#e2fff3")


func _add_input_bindings() -> void:
	for entry in [["move_left", KEY_LEFT], ["move_right", KEY_RIGHT], ["move_up", KEY_UP], ["move_down", KEY_DOWN], ["blow", KEY_SHIFT], ["pause", KEY_P]]:
		var event := InputEventKey.new()
		event.physical_keycode = entry[1]
		if not InputMap.action_has_event(entry[0], event):
			InputMap.action_add_event(entry[0], event)


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		feedback.unlocked = true
		_toggle_pause()
	if paused or level_complete:
		return
	ambient_phase += delta * 1.8
	if pop_age >= 0:
		pop_age += delta
		pop_visual.progress = minf(pop_age / POP_DELAY, 1)
		if _visual_on_screen(pop_visual):
			pop_visual.refresh_pop()
		if pop_age >= POP_DELAY:
			_respawn_at_checkpoint()
		return
	enemy_time += delta
	_update_enemies()
	_update_wisp(delta)
	_update_bubble(delta)
	if pop_age < 0:
		_update_flower_trail()
		_check_checkpoints()
		_check_motes()
		_check_goal()
		_update_camera(delta)
		_clamp_player()
	_sync_visuals()
	_update_effects()
	_update_breath_feedback()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed or event is InputEventMouseButton and event.pressed:
		feedback.unlocked = true


func _update_breath_feedback() -> void:
	var blowing: bool = _blowing()
	if blowing and not was_blowing and bubble_position.distance_to(wisp_position) < BLOW_RANGE:
		feedback.play("blow")
		_burst(wisp_position - Vector2(0, 34), Color("#d9fced"), 4)
	if breath < BREATH_FULL * 0.2 and not warned_low:
		feedback.play("warning")
		warned_low = true
	if breath < BREATH_FULL:
		was_empty = true
	elif was_empty:
		feedback.play("refill")
		_burst(wisp_position - Vector2(0, 34), Color("#d9fced"), 4)
		was_empty = false
		warned_low = false
	was_blowing = blowing


func _update_wisp(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_move.length_squared() > 0:
		input = touch_move
	wisp_velocity = wisp_velocity.move_toward(input * MOVE_SPEED, MOVE_SPEED * 12 * delta)
	wisp_position += wisp_velocity * delta
	_clamp_player()


func _view_rect() -> Rect2:
	var extent: Vector2 = get_viewport_rect().size / camera.zoom
	return Rect2(camera.position - extent / 2, extent)


func _on_viewport_resized() -> void:
	var half_height: float = _view_rect().size.y / 2
	camera.position.y = clampf(camera.position.y, half_height, maxf(half_height, LEVEL_HEIGHT - half_height))
	_clamp_player()


func _clamp_player() -> void:
	var view := _view_rect()
	wisp_position.x = clampf(wisp_position.x, view.position.x + 20, view.end.x - 20)
	wisp_position.y = clampf(wisp_position.y, view.position.y + WISP_HOVER_HEIGHT + 52, view.end.y - 16)


func _body_clear(point: Vector2, radius: float, clearance: float) -> bool:
	for direction in SAMPLE_DIRECTIONS:
		if tile_query.blocks(point + direction * radius, clearance):
			return false
	return true


func _blowing() -> bool:
	return (Input.is_action_pressed("blow") or touch_blow) and not breath_exhausted and breath > 0


func _update_bubble(delta: float) -> void:
	var direction := bubble_position - wisp_position
	var distance: float = direction.length()
	var held: bool = Input.is_action_pressed("blow") or touch_blow
	if held:
		touch_controls.show_ready(false)
	if _blowing():
		breath = maxf(0, breath - delta)
		if breath == 0:
			breath_exhausted = true
		if distance < BLOW_RANGE:
			camera_started = true
			bubble_velocity += direction.normalized() * BLOW_ACCELERATION * (1 - distance / BLOW_RANGE) * delta
			close_blow_time = close_blow_time + delta if distance < 20 else 0.0
			if close_blow_time > 0.25:
				feedback.play("warning")
			if close_blow_time >= 0.6:
				_start_pop("Too close! Give the bubble space")
				return
	else:
		close_blow_time = 0
		if not held:
			breath = minf(BREATH_FULL, breath + BREATH_FULL * delta)
			breath_exhausted = false
	bubble_velocity += tile_query.wind_at(bubble_position) * delta
	bubble_velocity *= exp(-0.45 * delta)
	bubble_velocity = bubble_velocity.limit_length(160)
	var movement := bubble_velocity * delta
	for axis in range(2):
		var next := bubble_position
		next[axis] += movement[axis]
		var hit: bool = false
		for sample in SAMPLE_DIRECTIONS:
			if tile_query.hazardous(next + sample * BUBBLE_RADIUS):
				_start_pop("Thorns popped the bubble")
				return
			if tile_query.blocks(next + sample * BUBBLE_RADIUS, 0):
				hit = true
		if hit:
			bubble_velocity[axis] *= -0.6
			if absf(movement[axis]) > 0.1:
				bubble_visual.pulse(1.04, axis)
		else:
			bubble_position = next
	bubble_position.y = clampf(bubble_position.y, 40, LEVEL_HEIGHT - BUBBLE_RADIUS)
	for bee in enemies:
		if bubble_position.distance_to(bee.position) < 32:
			_start_pop("Watch the bees' patrol paths")
			return
	if bubble_position.y - BUBBLE_RADIUS > _view_rect().end.y:
		_start_pop("The bubble drifted into the mist")


func _update_enemies() -> void:
	for index in range(enemies.size()):
		enemies[index].position = enemy_origins[index] + Vector2(sin(enemy_time * 0.8 + index * 2) * 85, 0)


func _check_checkpoints() -> void:
	for index in range(checkpoint_index + 1, shrines.size()):
		if bubble_position.distance_to(checkpoint_positions[index] + Vector2(0, -30)) < 62:
			checkpoint_index = index
			checkpoint_position = checkpoint_positions[index]
			checkpoint_motes = collected_motes.duplicate()
			message = "Checkpoint saved"
			if shrine_tween != null:
				shrine_tween.kill()
			for shrine in shrines:
				shrine.modulate = Color.WHITE
			shrine_tween = create_tween()
			shrine_tween.tween_property(shrines[index], "modulate", Color("#fff4b6"), 0.18)
			shrine_tween.tween_property(shrines[index], "modulate", Color.WHITE, 0.35)
			feedback.play("checkpoint")
			_burst(shrines[index].position - Vector2(0, 18), Color("#fff1b5"), 10)
			_shrine_ring(shrines[index].position)
			break


func _check_motes() -> void:
	for index in range(motes.size()):
		if not collected_motes.has(index) and bubble_position.distance_to(motes[index].position) < 29:
			collected_motes.append(index)
			motes[index].hide()
			message = "Dew collected"
			feedback.play("pickup")
			_burst(motes[index].position - Vector2(0, 12), Color("#fff1b5"), 8)
			touch_controls.pickup_tick()
			bubble_visual.pulse()


func _check_goal() -> void:
	if bubble_position.distance_to(pool.position) < 52:
		level_complete = true
		bubble_velocity = Vector2.ZERO
		world.process_mode = Node.PROCESS_MODE_DISABLED
		bubble_visual.clear_accent()
		bubble_visual.scale = Vector2.ONE
		# Arrival uses explicit layering rather than the pool's ground Y.
		bubble_visual.z_index = 1
		seed_visual.z_index = 1
		pop_visual.z_index = 1
		var stars: int = 1 + int(collected_motes.size() == motes.size()) + int(pop_count == 0)
		_save_result(stars)
		touch_controls.clear_input()
		_update_effects()
		var center: Vector2 = pool.position + Vector2(0, -8)
		delivery_tween = create_tween()
		delivery_tween.tween_method(func(point: Vector2) -> void:
			bubble_position = point
			bubble_visual.position = point
			wisp_visual.face_toward(point - wisp_position)
		, bubble_position, center, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		delivery_tween.tween_interval(0.4)
		delivery_tween.tween_callback(func() -> void:
			bubble_visual.hide()
			pop_visual.position = center - Vector2(0, 12)
			pop_visual.progress = 0
			pop_visual.refresh_pop()
			pop_visual.show()
			seed_visual.position = center - Vector2(0, 20)
			seed_visual.show()
		)
		delivery_tween.tween_method(func(value: float) -> void:
			pop_visual.progress = value
			if _visual_on_screen(pop_visual):
				pop_visual.refresh_pop()
			seed_visual.position = center - Vector2(0, 20 * (1 - value))
			seed_visual.scale = Vector2.ONE * (1 - value * 0.5)
		, 0.0, 1.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		delivery_tween.tween_callback(func() -> void:
			pop_visual.hide()
			seed_visual.hide()
			_splash_pool(center)
			feedback.play("splash")
			_burst(center, Color("#fff1b5"), 8)
		)
		delivery_tween.tween_interval(2.0)
		delivery_tween.tween_callback(func() -> void:
			feedback.play("delivery")
			touch_controls.set_paused(true, true, "%d / 3 stars   |   Dew %d / %d\n%d pops. Your seed is planted." % [stars, collected_motes.size(), motes.size(), pop_count], stars)
		)


func _splash_pool(center: Vector2) -> void:
	splash.position = center
	splash.restart()
	splash.emitting = true


func _save_result(stars: int) -> void:
	var best: int = stars
	if FileAccess.file_exists("user://meadow_progress.json"):
		var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://meadow_progress.json"))
		if stored is Dictionary and stored.get("stars") is float:
			best = maxi(stars, int(stored.stars))
		else:
			push_error("Meadow save is invalid; replacing it with this result.")
	var file := FileAccess.open("user://meadow_progress.json", FileAccess.WRITE)
	if file == null:
		push_error("Could not save Meadow progress: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"stars": best, "seed_planted": true}))


func _update_camera(delta: float) -> void:
	if not camera_started:
		return
	var half_height: float = _view_rect().size.y / 2
	var target: float = maxf(half_height, camera.position.y - 24 * delta)
	# Catch up only when the bubble reaches the top quarter, never scroll downward.
	target = minf(target, maxf(half_height, bubble_position.y + half_height - 145))
	camera.position.y = target


func _start_pop(reason: String) -> void:
	if pop_age >= 0 or level_complete:
		return
	pop_age = 0
	pop_count += 1
	bubble_visual.clear_accent()
	bubble_visual.scale = Vector2.ONE
	feedback.play("pop")
	_camera_nudge()
	bubble_velocity = Vector2.ZERO
	bubble_visual.hide()
	pop_visual.position = bubble_position - Vector2(0, 12)
	pop_visual.progress = 0
	pop_visual.refresh_pop()
	pop_visual.show()
	touch_controls.clear_input()
	message = reason
	touch_controls.update_status(collected_motes.size(), motes.size(), checkpoint_index, message)
	_update_effects()


func _respawn_at_checkpoint() -> void:
	_clear_feedback()
	pop_age = -1
	pop_visual.hide()
	bubble_visual.show()
	wisp_position = checkpoint_position
	wisp_velocity = Vector2.ZERO
	bubble_position = checkpoint_position + Vector2(0, -18)
	trail_previous = bubble_position
	wisp_position = checkpoint_position + Vector2(0, 60)
	bubble_velocity = Vector2.ZERO
	breath = BREATH_FULL
	breath_exhausted = false
	was_blowing = false
	warned_low = false
	was_empty = false
	close_blow_time = 0
	collected_motes = checkpoint_motes.duplicate()
	for index in range(motes.size()):
		motes[index].visible = not collected_motes.has(index)
	var half_height: float = _view_rect().size.y / 2
	camera.position.y = clampf(checkpoint_position.y - 160, half_height, LEVEL_HEIGHT - half_height)
	camera_started = false
	message = "Take a breath. Try again"
	_clamp_player()
	_sync_visuals()
	_update_effects()
	bubble_visual.pulse(1.06)
	_burst(checkpoint_position - Vector2(0, 18), Color("#d9fced"), 6)


func _toggle_pause() -> void:
	feedback.unlocked = true
	if not paused:
		feedback.play("tap")
	_set_paused(not paused)
	if not paused:
		feedback.play("tap")


func _set_paused(value: bool) -> void:
	if level_complete:
		return
	paused = value
	feedback.set_frozen(value)
	splash.speed_scale = 0.0 if value else 1.0
	pool_magic.speed_scale = 0.0 if value else 1.0
	for tween in [shrine_tween, ring_tween, camera_tween, touch_controls.counter_tween, touch_controls.ready_tween]:
		if tween != null and tween.is_valid():
			if value:
				tween.pause()
			else:
				tween.play()
	wisp_visual.freeze_accent(value)
	bubble_visual.freeze_accent(value)
	touch_controls.set_paused(value)
	world.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		backgrounded = true
		if not level_complete:
			_set_paused(true)
			_freeze_menu(true)
		else:
			_freeze_delivery(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and backgrounded:
		backgrounded = false
		if level_complete:
			_freeze_delivery(false)
		else:
			_freeze_menu(false)


func _freeze_menu(value: bool) -> void:
	for tween in [touch_controls.panel_tween, touch_controls.stars_tween]:
		if tween != null and tween.is_valid():
			if value:
				tween.pause()
			else:
				tween.play()


func _freeze_delivery(value: bool) -> void:
	feedback.set_frozen(value)
	splash.speed_scale = 0 if value else 1
	pool_magic.speed_scale = 0 if value else 1
	_freeze_menu(value)
	for tween in [delivery_tween, ring_tween, shrine_tween, camera_tween, touch_controls.counter_tween]:
		if tween != null and tween.is_valid():
			if value:
				tween.pause()
			else:
				tween.play()


func _clear_feedback() -> void:
	feedback.clear()
	for index in range(TRAIL_LIMIT):
		if trail_tweens[index] != null:
			trail_tweens[index].kill()
		trail_roots[index].hide()
	trail_distance = 0
	trail_spacing = randf_range(TRAIL_SPACING_MIN, TRAIL_SPACING_MAX)
	trail_index = 0
	for tween in [camera_tween, shrine_tween, ring_tween]:
		if tween != null:
			tween.kill()
	camera.offset = Vector2.ZERO
	shrine_ring.hide()
	wisp_visual.clear_accent()
	bubble_visual.clear_accent()
	for shrine in shrines:
		shrine.modulate = Color.WHITE
	if touch_controls.counter_tween != null:
		touch_controls.counter_tween.kill()
	touch_controls.header.modulate = Color.WHITE


func _reset_level() -> void:
	feedback.set_frozen(false)
	splash.speed_scale = 1
	pool_magic.speed_scale = 1
	pool_magic.restart()
	pool_magic.emitting = false
	splash.emitting = false
	splash.restart()
	splash.emitting = false
	bubble_visual.z_index = 0
	seed_visual.z_index = 0
	pop_visual.z_index = 0
	bubble_visual.scale = Vector2.ONE
	if delivery_tween != null:
		delivery_tween.kill()
	seed_visual.hide()
	seed_visual.scale = Vector2.ONE
	if touch_controls.panel_tween != null:
		touch_controls.panel_tween.kill()
	paused = false
	world.process_mode = Node.PROCESS_MODE_INHERIT
	level_complete = false
	checkpoint_index = 0
	checkpoint_position = checkpoint_positions[0]
	collected_motes.clear()
	checkpoint_motes.clear()
	pop_count = 0
	enemy_time = 0
	_update_enemies()
	touch_controls.set_paused(false)
	_respawn_at_checkpoint()
	touch_controls.show_ready(true)
	feedback.play("tap")
	message = "Stand below the bubble and hold Blow"
	_sync_visuals()


func _visual_on_screen(visual: Visual) -> bool:
	# Include sprite height, shadows and the pool's wide rim at screen edges.
	return visual.is_visible_in_tree() and _view_rect().grow(90).has_point(visual.global_position)


func _sync_visuals() -> void:
	wisp_visual.position = wisp_position
	wisp_visual.face_toward(bubble_position - wisp_position)
	wisp_visual.progress = breath / BREATH_FULL
	wisp_visual.lean = clampf(wisp_velocity.x / MOVE_SPEED * 0.08 + (0.025 if _blowing() else 0.0), -0.1, 0.1)
	wisp_visual.warning = breath < BREATH_FULL * 0.2
	if _visual_on_screen(wisp_visual):
		wisp_visual.refresh(ambient_phase, WISP_HOVER_HEIGHT)
	bubble_visual.position = bubble_position
	bubble_visual.strain = close_blow_time / 0.6
	if _visual_on_screen(bubble_visual):
		bubble_visual.refresh(ambient_phase, 12)
	for index in range(shrines.size()):
		var active: bool = index <= checkpoint_index
		if shrines[index].active != active:
			shrines[index].active = active
			shrines[index].static_dirty = true
		if shrines[index].static_dirty and _visual_on_screen(shrines[index]):
			shrines[index].refresh(ambient_phase, 0)
			shrines[index].static_dirty = false
	for index in range(motes.size()):
		if not collected_motes.has(index) and _visual_on_screen(motes[index]):
			motes[index].refresh(ambient_phase, 12)
	for enemy in enemies:
		if _visual_on_screen(enemy):
			enemy.refresh(ambient_phase, 14)
	var pool_visible: bool = _visual_on_screen(pool)
	pool_magic.visible = pool_visible
	pool_magic.emitting = pool_visible
	pool_magic.set_process(pool_visible)
	if pool_visible:
		pool.refresh(ambient_phase, 0)
	touch_controls.update_status(collected_motes.size(), motes.size(), checkpoint_index, message)


func _burst(point: Vector2, color: Color, count: int) -> void:
	if _view_rect().grow(60).has_point(point):
		feedback.burst(point, color, count)


func _update_flower_trail() -> void:
	var movement: Vector2 = bubble_position - trail_previous
	var distance: float = movement.length()
	if distance > 160:
		trail_previous = bubble_position
		trail_distance = 0
		trail_spacing = randf_range(TRAIL_SPACING_MIN, TRAIL_SPACING_MAX)
		return
	if distance <= 0:
		return
	var direction: Vector2 = movement / distance
	var step: float = trail_spacing - trail_distance
	var last_step: float = -trail_distance
	while step <= distance:
		var point: Vector2 = trail_previous + direction * (step - 24)
		point += direction.orthogonal() * randf_range(-BUBBLE_RADIUS, BUBBLE_RADIUS)
		if _view_rect().grow(40).has_point(point) and _body_clear(point, 8, 0):
			_bloom_trail_flower(point)
		last_step = step
		trail_spacing = randf_range(TRAIL_SPACING_MIN, TRAIL_SPACING_MAX)
		step += trail_spacing
	trail_distance = distance - last_step
	trail_previous = bubble_position


func _bloom_trail_flower(point: Vector2) -> void:
	var flower: Sprite2D = trail_flowers[trail_index]
	var root: Node2D = trail_roots[trail_index]
	if trail_tweens[trail_index] != null:
		trail_tweens[trail_index].kill()
	root.position = point
	flower.texture = trail_textures[randi_range(0, trail_textures.size() - 1)]
	flower.rotation = randf_range(-0.12, 0.12)
	var size: Vector2 = Vector2.ONE * randf_range(0.6, 0.85)
	root.scale = size if reduced_motion else Vector2.ONE * 0.1
	root.show()
	var tween: Tween = root.create_tween()
	if not reduced_motion:
		tween.tween_property(root, "scale", size, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(4.5)
	if not reduced_motion:
		tween.tween_property(root, "scale", Vector2.ONE * 0.1, 0.4)
	tween.tween_callback(root.hide)
	trail_tweens[trail_index] = tween
	trail_index = (trail_index + 1) % TRAIL_LIMIT


func _shrine_ring(point: Vector2) -> void:
	if reduced_motion:
		return
	if ring_tween != null:
		ring_tween.kill()
	shrine_ring.position = point
	shrine_ring.scale = Vector2(0.5, 0.2)
	shrine_ring.modulate = Color("#fff1b5")
	shrine_ring.show()
	ring_tween = create_tween().set_parallel(true)
	ring_tween.tween_property(shrine_ring, "scale", Vector2(1.7, 0.65), 0.6)
	ring_tween.tween_property(shrine_ring, "modulate:a", 0.0, 0.6)
	ring_tween.chain().tween_callback(shrine_ring.hide)


func _camera_nudge() -> void:
	if reduced_motion:
		return
	if camera_tween != null:
		camera_tween.kill()
	camera_tween = create_tween()
	camera_tween.tween_method(_set_camera_offset, Vector2.ZERO, Vector2(0, 2), 0.08)
	camera_tween.tween_method(_set_camera_offset, Vector2(0, 2), Vector2.ZERO, 0.18)


func _set_camera_offset(offset: Vector2) -> void:
	var view: Rect2 = _view_rect()
	var lower: float = maxf(wisp_position.y - (view.end.y - 16), -view.position.y)
	var upper: float = minf(wisp_position.y - (view.position.y + WISP_HOVER_HEIGHT + 52), LEVEL_HEIGHT - view.end.y)
	camera.offset = Vector2(0, clampf(offset.y, lower, upper)) if lower <= upper else Vector2.ZERO


func _set_preferences(motion: bool, mute: bool) -> void:
	reduced_motion = motion
	sfx_muted = mute
	feedback.reduced_motion = motion
	feedback.set_muted(mute)
	wisp_visual.reduced_motion = motion
	bubble_visual.reduced_motion = motion
	if motion:
		wisp_visual.clear_accent()
		bubble_visual.clear_accent()
		if camera_tween != null:
			camera_tween.kill()
		camera.offset = Vector2.ZERO
		if ring_tween != null:
			ring_tween.kill()
		shrine_ring.hide()
	var file := FileAccess.open("user://presentation_settings.json", FileAccess.WRITE)
	if file == null:
		push_error("Could not save presentation settings: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"reduced_motion": motion, "muted": mute}))
	file.flush()
	if file.get_error() != OK:
		push_error("Could not write presentation settings: %s" % error_string(file.get_error()))


func _load_preferences() -> void:
	if FileAccess.file_exists("user://presentation_settings.json"):
		var file := FileAccess.open("user://presentation_settings.json", FileAccess.READ)
		if file == null:
			push_error("Could not read presentation settings: %s" % error_string(FileAccess.get_open_error()))
			return
		var data: Variant = JSON.parse_string(file.get_as_text())
		if data is Dictionary and data.get("reduced_motion") is bool and data.get("muted") is bool:
			reduced_motion = data.reduced_motion
			sfx_muted = data.muted
		else:
			push_error("Invalid presentation settings; using defaults.")
	feedback.reduced_motion = reduced_motion
	feedback.set_muted(sfx_muted)
	wisp_visual.reduced_motion = reduced_motion
	bubble_visual.reduced_motion = reduced_motion
	touch_controls.set_preferences(reduced_motion, sfx_muted)
