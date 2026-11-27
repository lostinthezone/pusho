extends Control

signal move_changed(value: Vector2)
signal blow_changed(value: bool)
signal pause_pressed
signal reset_pressed
signal preferences_changed(reduced_motion: bool, muted: bool)
signal interacted

var stick_center := Vector2.ZERO
var stick_home := Vector2.ZERO
var blow_center := Vector2.ZERO
var move_value := Vector2.ZERO
var blow_active: bool = false
var paused: bool = false
var stick_touch: int = -1
var blow_touch: int = -1
var header: Label
var fps_label: Label
var hint: Label
var pause_button: Button
var overlay: ColorRect
var card: PanelContainer
var menu_title: Label
var menu_text: Label
var resume_button: Button
var restart_button: Button
var panel_tween: Tween
const STICK_RADIUS: float = 46.0
const STICK_DEAD_ZONE: float = 0.10
const TOUCH_ATLAS = preload("res://Assets/Art/touch_atlas.svg")
var control_art: Node2D
var stick_sprite: Sprite2D
var knob_sprite: Sprite2D
var blow_sprite: Sprite2D
var blow_label: Label
var reduced_motion: bool = false
var muted: bool = false
var motion_toggle: CheckButton
var sound_toggle: CheckButton
var star_row: HBoxContainer
var stars: Array[TextureRect] = []
var stars_tween: Tween
var counter_tween: Tween
var fps_elapsed: float = 0.0
var ready_label: Label
var ready_message: bool = true
var ready_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	_build_control_art()
	ready_label = Label.new()
	ready_label.text = "READY\nHold Blow to begin"
	ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ready_label.add_theme_font_size_override("font_size", 24)
	ready_label.add_theme_color_override("font_color", Color("#fff5db"))
	ready_label.add_theme_color_override("font_shadow_color", Color("#314c40"))
	ready_label.add_theme_constant_override("shadow_offset_y", 2)
	ready_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ready_label)
	_build_menu()
	_layout()


func _build_control_art() -> void:
	control_art = Node2D.new()
	add_child(control_art)
	var sprites: Array[Sprite2D] = []
	for index in range(3):
		var sprite := Sprite2D.new()
		var region := AtlasTexture.new()
		region.atlas = TOUCH_ATLAS
		var extent: float = 50 if index == 0 else (22 if index == 1 else 42)
		region.region = Rect2(index * 128 + 64 - extent, 64 - extent, extent * 2, extent * 2)
		sprite.texture = region
		control_art.add_child(sprite)
		sprites.append(sprite)
	stick_sprite = sprites[0]
	knob_sprite = sprites[1]
	blow_sprite = sprites[2]
	blow_label = Label.new()
	blow_label.text = "BLOW"
	blow_label.add_theme_font_size_override("font_size", 11)
	blow_label.add_theme_color_override("font_color", Color("#35594f"))
	blow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(blow_label)


func _update_control_art() -> void:
	control_art.visible = not paused
	blow_label.visible = not paused
	stick_sprite.position = stick_center
	knob_sprite.position = stick_center + move_value * 28
	blow_sprite.position = blow_center
	blow_label.position = blow_center + Vector2(-17, 10)


func _style(background: Color, border: Color, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#f4f0db"))
	button.add_theme_stylebox_override("normal", _style(Color("#426d66"), Color("#7ca99a"), 12))
	button.add_theme_stylebox_override("hover", _style(Color("#538478"), Color("#aecaba"), 12))
	button.add_theme_stylebox_override("pressed", _style(Color("#31534f"), Color("#c6d7b5"), 12))
	return button


func _build_menu() -> void:
	fps_label = Label.new()
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.add_theme_color_override("font_color", Color("#fff5db"))
	fps_label.add_theme_color_override("font_shadow_color", Color("#314c40"))
	fps_label.add_theme_constant_override("shadow_offset_y", 2)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fps_label)
	header = Label.new()
	header.add_theme_font_size_override("font_size", 15)
	header.add_theme_color_override("font_color", Color("#fff5db"))
	header.add_theme_color_override("font_shadow_color", Color("#314c40"))
	header.add_theme_constant_override("shadow_offset_y", 2)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#fff5db"))
	hint.add_theme_color_override("font_shadow_color", Color("#314c40"))
	hint.add_theme_constant_override("shadow_offset_y", 2)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	pause_button = _button("II")
	pause_button.custom_minimum_size = Vector2(44, 44)
	add_child(pause_button)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())

	overlay = ColorRect.new()
	overlay.color = Color(0.09, 0.17, 0.16, 0.78)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style(Color("#f3eed8"), Color("#b5c6a5"), 24))
	center.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	card.add_child(content)
	var eyebrow := Label.new()
	eyebrow.text = "B U B B L E   S P I R I T"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color("#65877a"))
	content.add_child(eyebrow)
	menu_title = Label.new()
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 28)
	menu_title.add_theme_color_override("font_color", Color("#314f49"))
	content.add_child(menu_title)
	menu_text = Label.new()
	menu_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_text.custom_minimum_size.y = 64
	menu_text.add_theme_font_size_override("font_size", 14)
	menu_text.add_theme_color_override("font_color", Color("#62796b"))
	content.add_child(menu_text)
	star_row = HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 16)
	content.add_child(star_row)
	for index in range(3):
		var star := TextureRect.new()
		star.texture = preload("res://Assets/Art/result_star.svg")
		star.custom_minimum_size = Vector2(32, 32)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star_row.add_child(star)
		stars.append(star)
	resume_button = _button("Keep climbing")
	content.add_child(resume_button)
	resume_button.pressed.connect(func() -> void: pause_pressed.emit())
	restart_button = _button("Restart level")
	content.add_child(restart_button)
	restart_button.pressed.connect(func() -> void: reset_pressed.emit())
	motion_toggle = CheckButton.new()
	motion_toggle.text = "Reduced motion"
	sound_toggle = CheckButton.new()
	sound_toggle.text = "Mute sound effects"
	for toggle in [motion_toggle, sound_toggle]:
		toggle.add_theme_color_override("font_color", Color("#314f49"))
		content.add_child(toggle)
	motion_toggle.toggled.connect(func(value: bool) -> void:
		reduced_motion = value
		preferences_changed.emit(reduced_motion, muted)
	)
	sound_toggle.toggled.connect(func(value: bool) -> void:
		muted = value
		preferences_changed.emit(reduced_motion, muted)
	)
	overlay.hide()


func _layout() -> void:
	stick_home = Vector2(66, size.y - 86)
	if stick_touch == -1:
		stick_center = stick_home
	blow_center = Vector2(size.x - 66, size.y - 86)
	ready_label.position = Vector2(18, size.y * 0.35)
	ready_label.size.x = size.x - 36
	if pause_button != null:
		pause_button.position = Vector2(size.x - 60, 16)
		pause_button.size = Vector2(44, 44)
		header.position = Vector2(18, 17)
		fps_label.position = Vector2(18, 42)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.position = Vector2(18, 68)
		hint.size = Vector2(size.x - 36, 40)
		var width: float = minf(300.0, size.x - 36.0)
		card.custom_minimum_size.x = width
	_update_control_art()


func _process(delta: float) -> void:
	fps_elapsed += delta
	if fps_elapsed >= 0.25:
		fps_elapsed = 0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func clear_input() -> void:
	stick_touch = -1
	stick_center = stick_home
	blow_touch = -1
	move_value = Vector2.ZERO
	blow_active = false
	move_changed.emit(Vector2.ZERO)
	blow_changed.emit(false)
	_update_control_art()


func set_paused(value: bool, complete: bool = false, summary: String = "", earned: int = 0) -> void:
	clear_input()
	paused = value
	ready_label.visible = (ready_message or ready_label.modulate.a > 0) and not paused
	overlay.visible = value
	pause_button.visible = not value
	if stars_tween != null:
		stars_tween.kill()
	star_row.visible = complete
	if value:
		menu_title.text = "Seed delivered!" if complete else "A quiet moment"
		menu_text.text = summary if complete else "Your bubble is safe while paused.\nTake a breath, then keep climbing."
		resume_button.visible = not complete
		restart_button.text = "Play again" if complete else "Restart level"
		for index in range(stars.size()):
			stars[index].modulate = Color("#849889")
		if complete:
			stars_tween = create_tween()
			for index in range(clampi(earned, 0, 3)):
				stars_tween.tween_property(stars[index], "modulate", Color("#e5bb61"), 0.1 if reduced_motion else 0.25)
		_layout()
		if panel_tween != null:
			panel_tween.kill()
		card.modulate.a = 0.0
		panel_tween = create_tween()
		panel_tween.tween_property(card, "modulate:a", 1.0, 0.1 if reduced_motion else 0.18)
	_update_control_art()


func show_ready(value: bool) -> void:
	if not value and not ready_message:
		return
	if ready_tween != null:
		ready_tween.kill()
	ready_message = value
	if value:
		ready_label.modulate.a = 1
		ready_label.visible = not paused
	else:
		ready_tween = create_tween()
		ready_tween.tween_property(ready_label, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ready_tween.tween_callback(ready_label.hide)


func set_preferences(motion: bool, mute: bool) -> void:
	reduced_motion = motion
	muted = mute
	motion_toggle.set_pressed_no_signal(motion)
	sound_toggle.set_pressed_no_signal(mute)


func pickup_tick() -> void:
	if counter_tween != null:
		counter_tween.kill()
	header.modulate = Color("#ffdf8e")
	counter_tween = create_tween()
	counter_tween.tween_property(header, "modulate", Color.WHITE, 0.3)


func update_status(motes: int, total: int, checkpoint: int, text: String) -> void:
	var heading: String = "MEADOW FOOT   |   Dew %d / %d" % [motes, total]
	var status: String = "Shrine %d   -   %s" % [checkpoint + 1, text]
	if header.text != heading:
		header.text = heading
	if hint.text != status:
		hint.text = status


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_touch(event.index, point, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		if not paused and event.index == stick_touch:
			var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			_stick(point)


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	if pressed:
		interacted.emit()
	if not pressed:
		if index == stick_touch:
			stick_touch = -1
			stick_center = stick_home
			move_value = Vector2.ZERO
			move_changed.emit(move_value)
		if index == blow_touch:
			blow_touch = -1
			blow_active = false
			blow_changed.emit(false)
	elif paused:
		for toggle: CheckButton in [motion_toggle, sound_toggle]:
			if toggle.get_global_rect().has_point(point):
				toggle.button_pressed = not toggle.button_pressed
				return
		for button: Button in [resume_button, restart_button]:
			if button.visible and button.get_global_rect().has_point(point):
				button.pressed.emit()
				break
	elif pause_button.get_rect().has_point(point):
		pause_pressed.emit()
	elif point.x < size.x * 0.5 and point.y > 100 and stick_touch == -1:
		stick_touch = index
		stick_center = point
		_stick(point)
	elif point.distance_to(blow_center) <= 42 and blow_touch == -1:
		blow_touch = index
		blow_active = true
		blow_changed.emit(true)
	_update_control_art()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_touch(-2, event.position, event.pressed)
	elif event is InputEventMouseMotion and stick_touch == -2:
		_stick(event.position)


func _stick(point: Vector2) -> void:
	var offset: Vector2 = point - stick_center
	var distance: float = offset.length()
	var strength: float = clampf((distance / STICK_RADIUS - STICK_DEAD_ZONE) / (1.0 - STICK_DEAD_ZONE), 0, 1)
	move_value = offset.normalized() * strength
	move_changed.emit(move_value)
	_update_control_art()
