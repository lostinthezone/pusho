extends Control

signal move_changed(value: Vector2)
signal blow_changed(value: bool)
signal pause_pressed
signal reset_pressed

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	_build_menu()
	_layout()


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
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style(Color("#f3eed8"), Color("#b5c6a5"), 24))
	overlay.add_child(card)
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
	resume_button = _button("Keep climbing")
	content.add_child(resume_button)
	resume_button.pressed.connect(func() -> void: pause_pressed.emit())
	restart_button = _button("Restart level")
	content.add_child(restart_button)
	restart_button.pressed.connect(func() -> void: reset_pressed.emit())
	overlay.hide()


func _layout() -> void:
	stick_home = Vector2(66, size.y - 86)
	if stick_touch == -1:
		stick_center = stick_home
	blow_center = Vector2(size.x - 66, size.y - 86)
	if pause_button != null:
		pause_button.position = Vector2(size.x - 60, 16)
		pause_button.size = Vector2(44, 44)
		header.position = Vector2(18, 17)
		fps_label.position = Vector2(18, 42)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.position = Vector2(18, 68)
		hint.size = Vector2(size.x - 36, 40)
		var width: float = minf(300.0, size.x - 36.0)
		card.position = Vector2((size.x - width) / 2, maxf(80, (size.y - 332) / 2))
		card.size = Vector2(width, 332)
	queue_redraw()


func _process(_delta: float) -> void:
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func clear_input() -> void:
	stick_touch = -1
	stick_center = stick_home
	blow_touch = -1
	move_value = Vector2.ZERO
	blow_active = false
	move_changed.emit(Vector2.ZERO)
	blow_changed.emit(false)
	queue_redraw()


func set_paused(value: bool, complete: bool = false, summary: String = "") -> void:
	clear_input()
	paused = value
	overlay.visible = value
	pause_button.visible = not value
	if value:
		menu_title.text = "Seed delivered!" if complete else "A quiet moment"
		menu_text.text = summary if complete else "Your bubble is safe while paused.\nTake a breath, then keep climbing."
		resume_button.visible = not complete
		restart_button.text = "Play again" if complete else "Restart level"
		if panel_tween != null:
			panel_tween.kill()
		card.modulate.a = 0.0
		panel_tween = create_tween()
		panel_tween.tween_property(card, "modulate:a", 1.0, 0.18)
	queue_redraw()


func update_status(motes: int, total: int, checkpoint: int, text: String) -> void:
	header.text = "MEADOW FOOT   |   Dew %d / %d" % [motes, total]
	hint.text = "Shrine %d   -   %s" % [checkpoint + 1, text]


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_touch(event.index, point, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		if not paused and event.index == stick_touch:
			var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			_stick(point)


func _touch(index: int, point: Vector2, pressed: bool) -> void:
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
	queue_redraw()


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
	queue_redraw()


func _draw() -> void:
	if paused:
		return
	for center in [stick_center, blow_center]:
		var radius: float = 46 if center == stick_center else 38
		draw_circle(center + Vector2(0, 3), radius, Color(0.1, 0.2, 0.17, 0.26))
		draw_circle(center, radius, Color(0.92, 0.96, 0.86, 0.76))
		draw_arc(center, radius, 0, TAU, 40, Color("#5b8c80"), 2, true)
	draw_circle(stick_center + move_value * 28, 20, Color("#6c9b89"))
	draw_circle(stick_center + move_value * 28 + Vector2(-4, -5), 5, Color("#a8c5a5"))
	draw_arc(blow_center + Vector2(-3, -5), 12, -1.6, 1.6, 20, Color("#47796e"), 3, true)
	draw_line(blow_center + Vector2(-14, 2), blow_center + Vector2(14, 2), Color("#47796e"), 2)
	draw_string(ThemeDB.fallback_font, blow_center + Vector2(-17, 22), "BLOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#35594f"))
