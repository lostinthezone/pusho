extends Node2D

var kind: String = "bubble"
var phase: float = 0.0
var height: float = 12.0
var active: bool = false
var progress: float = 1.0
var strain: float = 0.0
var sprite_root: Node2D
var animator: AnimationPlayer


func _ready() -> void:
	if kind == "wisp":
		_build_wisp()


func _build_wisp() -> void:
	sprite_root = Node2D.new()
	add_child(sprite_root)
	var skeleton := Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	sprite_root.add_child(skeleton)
	var bone := Bone2D.new()
	bone.name = "Body"
	bone.rest = Transform2D.IDENTITY
	bone.set_autocalculate_length_and_angle(false)
	bone.set_length(24.0)
	skeleton.add_child(bone)
	var sprite := Sprite2D.new()
	sprite.texture = preload("res://Assets/Art/wisp.svg")
	sprite.position.y = -27.0
	sprite.scale = Vector2(0.72, 0.72)
	bone.add_child(sprite)
	animator = AnimationPlayer.new()
	sprite_root.add_child(animator)
	var animation := Animation.new()
	animation.length = 2.4
	animation.loop_mode = Animation.LOOP_LINEAR
	var bob: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(bob, NodePath("Skeleton2D/Body:position:y"))
	animation.track_set_interpolation_type(bob, Animation.INTERPOLATION_CUBIC)
	animation.track_insert_key(bob, 0.0, 0.0)
	animation.track_insert_key(bob, 0.6, -3.0)
	animation.track_insert_key(bob, 1.2, 0.0)
	animation.track_insert_key(bob, 1.8, 3.0)
	animation.track_insert_key(bob, 2.4, 0.0)
	var sway: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(sway, NodePath("Skeleton2D/Body:rotation"))
	animation.track_set_interpolation_type(sway, Animation.INTERPOLATION_CUBIC)
	animation.track_insert_key(sway, 0.0, -0.035)
	animation.track_insert_key(sway, 1.2, 0.035)
	animation.track_insert_key(sway, 2.4, -0.035)
	var library := AnimationLibrary.new()
	library.add_animation("hover", animation)
	animator.add_animation_library("", library)
	animator.play("hover")


func refresh(time: float, z: float) -> void:
	phase = time
	height = z
	if sprite_root != null:
		sprite_root.position.y = -height
	queue_redraw()


func _draw() -> void:
	draw_ellipse(Vector2(1, 3), 14.0 if kind == "bubble" else 12.0, 4.0, Color(0.12, 0.22, 0.17, 0.24))
	var center := Vector2(0, -height)
	match kind:
		"seed":
			draw_ellipse(Vector2.ZERO, 4.5, 6, Color("#e9c36f"))
			draw_arc(Vector2.ZERO, 3, 3.2, 4.8, 12, Color("#fff4bd"), 1.5)
		"wisp":
			draw_arc(center - Vector2(0, 23), 24, -PI / 2, -PI / 2 + TAU * progress, 40, Color("#d9efc4"), 2, true)
		"bubble":
			center += Vector2(sin(phase) * 1.5, cos(phase * 0.7) * 1.5)
			var radius: float = 22.0 + strain * 2.0
			draw_circle(center, radius, Color(0.75, 0.94, 0.95, 0.18))
			draw_arc(center, radius, 0, TAU, 48, Color("#effff6"), 1.5, true)
			draw_arc(center, radius - 3, 3.6, 4.7, 16, Color("#ffffff"), 2, true)
			draw_arc(center, radius - 1, 0.4, 1.5, 16, Color(0.84, 0.72, 0.97, 0.7), 2, true)
			draw_circle(center + Vector2(0, 4), 7, Color(1, 0.9, 0.48, 0.15))
			draw_ellipse(center + Vector2(0, 4), 4.5, 6, Color("#e9c36f"))
			draw_arc(center + Vector2(0, 4), 3, 3.2, 4.8, 12, Color("#fff4bd"), 1.5)
		"bee":
			var wing: float = 3.0 + sin(phase * 18.0) * 2.0
			draw_ellipse(center + Vector2(-7, -9), 7, wing, Color("#e8f4e4"))
			draw_ellipse(center + Vector2(7, -9), 7, wing, Color("#e8f4e4"))
			draw_ellipse(center, 12, 9, Color("#f1c965"))
			draw_line(center + Vector2(-4, -7), center + Vector2(-4, 7), Color("#654e49"), 4)
			draw_line(center + Vector2(3, -8), center + Vector2(3, 8), Color("#654e49"), 4)
			draw_circle(center + Vector2(9, -2), 2, Color("#403f42"))
			draw_colored_polygon(PackedVector2Array([center + Vector2(-12, -2), center + Vector2(-17, 0), center + Vector2(-12, 3)]), Color("#654e49"))
		"shrine":
			draw_ellipse(Vector2.ZERO, 24, 10, Color("#6d8978"))
			draw_ellipse(Vector2(0, -4), 21, 9, Color("#bdcbb0"))
			draw_rect(Rect2(-10, -24, 20, 20), Color("#728f86"))
			draw_line(Vector2(-10, -24), Vector2(10, -24), Color("#d3e0bd"), 3)
			draw_circle(Vector2(0, -18), 6, Color("#fff2ac") if active else Color("#9aafa1"))
			if active:
				draw_arc(Vector2(0, -18), 10, 0, TAU, 24, Color(0.99, 0.94, 0.67, 0.4), 1)
		"mote":
			center.y += sin(phase * 2) * 3
			draw_circle(center, 10, Color(1, 0.93, 0.65, 0.14))
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -7), center + Vector2(5, 0), center + Vector2(0, 7), center + Vector2(-5, 0)]), Color("#fff1af"))
		"pool":
			draw_ellipse(Vector2.ZERO, 76, 36, Color("#6b8f86"))
			draw_ellipse(Vector2(0, -4), 70, 30, Color("#e3ddbd"))
			draw_ellipse(Vector2(0, -6), 61, 24, Color("#7bbbb9"))
			draw_ellipse(Vector2(0, -8), 49, 17, Color("#a9d9cb"))
			draw_arc(Vector2(0, -8), 15 + sin(phase) * 2, 0, TAU, 32, Color("#e9f4d7"), 1)
		"flower":
			draw_line(Vector2.ZERO, Vector2(2, -10), Color("#476d52"), 2)
			for offset in [Vector2(-3, -10), Vector2(4, -10), Vector2(1, -14), Vector2(1, -7)]:
				draw_circle(offset, 3, Color("#f1cebb"))
			draw_circle(Vector2(1, -10), 2, Color("#f8e7a3"))
		"pop":
			for index in range(12):
				var direction := Vector2.from_angle(TAU * index / 12.0)
				var point: Vector2 = direction * (8.0 + progress * 38.0)
				draw_circle(point, maxf(0.5, 3.0 * (1.0 - progress)), Color("#fff1b5"))
