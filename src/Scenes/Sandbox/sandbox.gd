extends Node2D

const TILE_SIZE: float = 40.0
const MOVE_SPEED: float = 220.0
const ACCELERATION: float = 12.0
const BLOW_RANGE: float = 175.0
const BLOW_ACCELERATION: float = 300.0
const CLOSE_BLOW_TILES: float = 0.5
const CLOSE_BLOW_POP_TIME: float = 0.6
const BREATH_FULL: float = 5.0
const BREATH_REFILL: float = 1.0

var wisp_position := Vector2(180.0, 520.0)
var wisp_velocity := Vector2.ZERO
var wisp_z: float = 0.0
var wisp_z_velocity: float = 0.0
var bubble_position := Vector2(180.0, 440.0)
var bubble_velocity := Vector2.ZERO
var bubble_z: float = 12.0
var bubble_z_velocity: float = 0.0
var breath: float = BREATH_FULL
var close_blow_time: float = 0.0
var jump_buffer: float = 0.0
var ambient_phase: float = 0.0
var message: String = "Move: WASD or arrows | Blow: J / mouse | Jump: Space"
var touch_move := Vector2.ZERO
var touch_blow := false
var touch_jump_buffer := 0.0
var touch_move_index := -1
var touch_blow_index := -1
var touch_jump_index := -1
var trail_marks: Array = []
var sparkle_marks: Array = []
var trail_spawn_timer: float = 0.0
var trail_enabled: bool = false
const TRAIL_TOGGLE_CENTER := Vector2(292.0, 390.0)
const TRAIL_TOGGLE_RADIUS: float = 24.0

const TOUCH_STICK_CENTER := Vector2(62.0, 550.0)
const TOUCH_STICK_RADIUS: float = 42.0
const TOUCH_STICK_KNOB_RADIUS: float = 18.0
const TOUCH_BLOW_CENTER := Vector2(292.0, 552.0)
const TOUCH_BLOW_RADIUS: float = 38.0
const TOUCH_JUMP_CENTER := Vector2(292.0, 468.0)
const TOUCH_JUMP_RADIUS: float = 30.0


func _ready() -> void:
	_make_input_action("move_left", KEY_A)
	_make_input_action("move_right", KEY_D)
	_make_input_action("move_up", KEY_W)
	_make_input_action("move_down", KEY_S)
	queue_redraw()


func _make_input_action(action_name: StringName, keycode: Key) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	InputMap.action_add_event(action_name, event)


func _process(delta: float) -> void:
	ambient_phase += delta * 1.8
	touch_jump_buffer = max(touch_jump_buffer - delta, 0.0)
	_update_wisp(delta)
	_update_bubble(delta)
	_update_trail(delta)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if event.position.distance_to(TRAIL_TOGGLE_CENTER) <= TRAIL_TOGGLE_RADIUS:
			trail_enabled = not trail_enabled
			if not trail_enabled:
				trail_marks.clear()
				sparkle_marks.clear()
			return
		if event.position.distance_to(TOUCH_STICK_CENTER) <= TOUCH_STICK_RADIUS:
			touch_move_index = event.index
		if event.position.distance_to(TOUCH_BLOW_CENTER) <= TOUCH_BLOW_RADIUS:
			touch_blow_index = event.index
			touch_blow = true
		if event.position.distance_to(TOUCH_JUMP_CENTER) <= TOUCH_JUMP_RADIUS:
			touch_jump_index = event.index
			touch_jump_buffer = 0.15
	else:
		if event.index == touch_move_index:
			touch_move_index = -1
			touch_move = Vector2.ZERO
		if event.index == touch_blow_index:
			touch_blow_index = -1
			touch_blow = false
		if event.index == touch_jump_index:
			touch_jump_index = -1


func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == touch_move_index:
		var stick_offset := event.position - TOUCH_STICK_CENTER
		if stick_offset.length() > TOUCH_STICK_RADIUS:
			stick_offset = stick_offset.normalized() * TOUCH_STICK_RADIUS
		touch_move = stick_offset / TOUCH_STICK_RADIUS


func _update_wisp(delta: float) -> void:
	var move_input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if touch_move_index != -1:
		move_input = touch_move
	if move_input.length_squared() > 1.0:
		move_input = move_input.normalized()
	var target_velocity := move_input * MOVE_SPEED
	wisp_velocity = wisp_velocity.move_toward(target_velocity, ACCELERATION * MOVE_SPEED * delta)
	wisp_position += wisp_velocity * delta
	wisp_position.x = clamp(wisp_position.x, 12.0, 348.0)
	wisp_position.y = clamp(wisp_position.y, 12.0, 628.0)

	jump_buffer = max(jump_buffer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		jump_buffer = 0.15
	if touch_jump_buffer > 0.0:
		jump_buffer = touch_jump_buffer
	if jump_buffer > 0.0 and wisp_z <= 0.01:
		wisp_z_velocity = 250.0
		jump_buffer = 0.0

	wisp_z += wisp_z_velocity * delta
	wisp_z_velocity -= 650.0 * delta
	if wisp_z < 0.0:
		wisp_z = 0.0
		wisp_z_velocity = 0.0


func _update_bubble(delta: float) -> void:
	var to_bubble := bubble_position - wisp_position
	var distance := to_bubble.length()
	var blowing := (Input.is_action_pressed("blow") or touch_blow) and breath > 0.0

	if blowing:
		breath = max(breath - delta / BREATH_FULL * BREATH_FULL, 0.0)
		if distance <= BLOW_RANGE:
			var distance_scale := 1.0 - distance / BLOW_RANGE
			bubble_velocity += to_bubble.normalized() * BLOW_ACCELERATION * distance_scale * delta
		if distance < CLOSE_BLOW_TILES * TILE_SIZE:
			close_blow_time += delta
			if close_blow_time >= CLOSE_BLOW_POP_TIME:
				_pop_bubble()
		else:
			close_blow_time = max(close_blow_time - delta * 2.0, 0.0)
	else:
		close_blow_time = max(close_blow_time - delta * 2.0, 0.0)
		breath = min(breath + BREATH_FULL / BREATH_REFILL * delta, BREATH_FULL)

	bubble_z_velocity -= 45.0 * delta
	bubble_z += bubble_z_velocity * delta
	bubble_z = clamp(bubble_z, 12.0, 36.0)
	if bubble_z <= 12.0:
		bubble_z_velocity = max(bubble_z_velocity, 0.0)

	bubble_velocity *= exp(-0.45 * delta)
	bubble_velocity = bubble_velocity.limit_length(160.0)
	bubble_position += bubble_velocity * delta

	if bubble_position.x < 14.0:
		bubble_position.x = 14.0
		bubble_velocity.x = abs(bubble_velocity.x) * 0.6
	elif bubble_position.x > 346.0:
		bubble_position.x = 346.0
		bubble_velocity.x = -abs(bubble_velocity.x) * 0.6
	if bubble_position.y < 14.0:
		bubble_position.y = 14.0
		bubble_velocity.y = abs(bubble_velocity.y) * 0.6
	elif bubble_position.y > 626.0:
		bubble_position.y = 626.0
		bubble_velocity.y = -abs(bubble_velocity.y) * 0.6


func _update_trail(delta: float) -> void:
	if not trail_enabled:
		trail_spawn_timer = 0.0
		return
	trail_spawn_timer -= delta
	if trail_spawn_timer <= 0.0:
		trail_spawn_timer = randf_range(0.24, 0.48)
		var flower := randf() < 0.14
		var spread_offset := randf_range(-22.0, 22.0)
		trail_marks.append({
			"position": bubble_position + Vector2(spread_offset, randf_range(-10.0, 10.0)),
			"age": 0.0,
			"life": 4.8,
			"flower": flower,
			"hue": randf(),
			"lean": randf_range(-5.0, 5.0)
		})

		for index in range(2):
			sparkle_marks.append({
				"position": bubble_position + Vector2(randf_range(-14.0, 14.0), randf_range(-8.0, 8.0)),
				"age": 0.0,
				"life": randf_range(0.55, 1.1),
				"drift": Vector2(randf_range(-8.0, 8.0), randf_range(-18.0, -7.0))
			})

	for mark in trail_marks:
		mark.age += delta
	for mark in sparkle_marks:
		mark.age += delta
	trail_marks = trail_marks.filter(func(mark): return mark.age < mark.life)
	sparkle_marks = sparkle_marks.filter(func(mark): return mark.age < mark.life)


func _pop_bubble() -> void:
	close_blow_time = 0.0
	bubble_position = wisp_position + Vector2(0.0, -70.0)
	bubble_velocity = Vector2.ZERO
	bubble_z = 12.0
	bubble_z_velocity = 0.0
	message = "Bubble reset - close-blow strain triggered"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(360.0, 640.0)), Color("e8f1df"))

	for x in range(0, 360, int(TILE_SIZE)):
		draw_line(Vector2(x, 0), Vector2(x, 640), Color("d4dfca", 0.35))
	for y in range(0, 640, int(TILE_SIZE)):
		draw_line(Vector2(0, y), Vector2(360, y), Color("d4dfca", 0.35))

	# Y-sort by ground contact Y only. Z/fake height does not affect draw order.
	var entities: Array = [
		{"type": "wisp", "ground_y": wisp_position.y},
		{"type": "bubble", "ground_y": bubble_position.y}
	]
	for mark in trail_marks:
		entities.append({"type": "trail", "ground_y": mark.position.y, "mark": mark})
	entities.sort_custom(func(a, b): return a.ground_y < b.ground_y)
	for entity in entities:
		if entity.type == "wisp":
			_draw_shadow(wisp_position, 18.0)
			draw_circle(wisp_position - Vector2(0.0, wisp_z), 12.0, Color("5d6f79"))
			draw_circle(wisp_position - Vector2(0.0, wisp_z) + Vector2(0.0, -8.0), 7.0, Color("f3c9a4"))
			var ring_position := wisp_position - Vector2(0.0, wisp_z)
			draw_arc(ring_position, 18.0, -PI * 0.5, -PI * 0.5 + TAU * (breath / BREATH_FULL), 24, Color("55a5ad"), 3.0)
		elif entity.type == "bubble":
			_draw_shadow(bubble_position, 14.0 * (36.0 - bubble_z) / 24.0)
			var wobble := Vector2(sin(ambient_phase) * 2.0, cos(ambient_phase * 0.7) * 1.5)
			var bubble_scale: float = 1.0
			if close_blow_time > 0.25:
				bubble_scale += (close_blow_time / CLOSE_BLOW_POP_TIME) * 0.12
			var bubble_sprite_position := bubble_position - Vector2(0.0, bubble_z) + wobble
			var bubble_radius := 22.0 * bubble_scale
			draw_circle(bubble_sprite_position, bubble_radius, Color("dffaff", 0.32))
			draw_arc(bubble_sprite_position, bubble_radius, 0.0, TAU, 32, Color("ffffff", 0.9), 2.0)
			draw_arc(bubble_sprite_position, bubble_radius - 3.0, 0.35, 2.1, 16, Color("b9eaf0", 0.55), 1.0)

			# Lumen seed visible through the film.
			draw_circle(bubble_sprite_position + Vector2(0.0, 5.0), 4.5, Color("fff7a8", 0.95))
		elif entity.type == "trail":
			_draw_trail_mark(entity.mark)

	_draw_sparkles()

	var blow_direction := bubble_position - wisp_position
	if ((Input.is_action_pressed("blow") or touch_blow)) and blow_direction.length() <= BLOW_RANGE:
		draw_line(wisp_position - Vector2(0.0, wisp_z), bubble_position - Vector2(0.0, bubble_z), Color("82c7d3", 0.45), 3.0)

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(12.0, 24.0), message, HORIZONTAL_ALIGNMENT_LEFT, 336.0, 12, Color("3d4d45"))
	_draw_touch_controls()


func _draw_shadow(position: Vector2, radius: float) -> void:
	draw_circle(position, max(radius, 4.0), Color("6b7568", 0.22))


func _draw_trail() -> void:
	for mark in trail_marks:
		_draw_trail_mark(mark)


func _draw_trail_mark(mark) -> void:
	var grow: float = clamp(mark.age / 0.55, 0.0, 1.0)
	var fade: float = clamp((mark.life - mark.age) / 1.0, 0.0, 1.0)
	var position: Vector2 = mark.position

	draw_circle(position + Vector2(1.0, 3.0), 5.5, Color("4b5f43", 0.22 * fade))
	draw_circle(position, 4.0 * grow, Color("79a95a", fade))
	var blade_height := 12.0 * grow
	draw_line(
		position,
		position + Vector2(mark.lean - 4.0, -blade_height),
		Color("4f8f57", fade),
		2.0
	)
	draw_line(
		position + Vector2(-1.0, 0.0),
		position + Vector2(mark.lean + 4.0, -blade_height * 0.75),
		Color("65a968", fade),
		2.0
	)

	if mark.flower:
		var flower_position := position + Vector2(mark.lean * 0.5, -blade_height)
		var petal_color := Color("f6b5cb") if mark.hue < 0.5 else Color("fff1a8")
		draw_circle(flower_position + Vector2(-2.5, 0.0), 2.5, petal_color)
		draw_circle(flower_position + Vector2(2.5, 0.0), 2.5, petal_color)
		draw_circle(flower_position + Vector2(0.0, -2.5), 2.5, petal_color)
		draw_circle(flower_position + Vector2(0.0, 2.5), 2.5, petal_color)
		draw_circle(flower_position, 1.8, Color("e7c65b"))


func _draw_sparkles() -> void:
	for mark in sparkle_marks:
		var progress: float = mark.age / mark.life
		var position: Vector2 = mark.position + mark.drift * progress
		var size: float = 3.0 * (1.0 - progress * 0.35)
		draw_colored_polygon(PackedVector2Array([
			position + Vector2(0.0, -size),
			position + Vector2(size * 0.45, 0.0),
			position + Vector2(0.0, size),
			position + Vector2(-size * 0.45, 0.0)
		]), Color("fff8b0"))


func _draw_touch_controls() -> void:
	draw_circle(TOUCH_STICK_CENTER, TOUCH_STICK_RADIUS, Color("3d4d45", 0.18))
	draw_arc(TOUCH_STICK_CENTER, TOUCH_STICK_RADIUS, 0.0, TAU, 32, Color("3d4d45", 0.55), 2.0)
	var knob_offset := touch_move * TOUCH_STICK_RADIUS * 0.72
	draw_circle(TOUCH_STICK_CENTER + knob_offset, TOUCH_STICK_KNOB_RADIUS, Color("f7f4dc", 0.9))

	var blow_color := Color("82c7d3", 0.85) if touch_blow else Color("82c7d3", 0.45)
	draw_circle(TOUCH_BLOW_CENTER, TOUCH_BLOW_RADIUS, blow_color)
	draw_arc(TOUCH_BLOW_CENTER, TOUCH_BLOW_RADIUS, 0.0, TAU, 32, Color("3d7f89", 0.8), 2.0)

	draw_circle(TOUCH_JUMP_CENTER, TOUCH_JUMP_RADIUS, Color("f3c9a4", 0.75))
	draw_arc(TOUCH_JUMP_CENTER, TOUCH_JUMP_RADIUS, 0.0, TAU, 32, Color("9a735d", 0.8), 2.0)

	var trail_color := Color("65a968", 0.85) if trail_enabled else Color("6b7568", 0.45)
	draw_circle(TRAIL_TOGGLE_CENTER, TRAIL_TOGGLE_RADIUS, trail_color)
	draw_arc(TRAIL_TOGGLE_CENTER, TRAIL_TOGGLE_RADIUS, 0.0, TAU, 32, Color("3d4d45", 0.65), 2.0)
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		TRAIL_TOGGLE_CENTER + Vector2(-10.0, 4.0),
		"Trail" if trail_enabled else "Off",
		HORIZONTAL_ALIGNMENT_LEFT,
		20.0,
		10,
		Color("ffffff") if trail_enabled else Color("3d4d45")
	)
