extends Node2D

const ATLAS = preload("res://Assets/Art/actor_atlas.svg")
const WISP_DIRECTIONS = preload("res://Assets/Art/wisp_directions.svg")
var facing: int = 6
var kind: String = "bubble"
var phase: float = 0.0
var height: float = 12.0
var active: bool = false
var progress: float = 1.0
var strain: float = 0.0
var static_dirty: bool = true
var sprite_root: Node2D
var animator: AnimationPlayer
var body: Sprite2D
var wings: Sprite2D
var seed: Sprite2D
var breath_ring: TextureProgressBar
var particles: Array[Sprite2D] = []
var shadow: Sprite2D
var accent: Tween
var reduced_motion: bool = false
var lean: float = 0.0
var warning: bool = false
var cosmetic: Node2D


static func texture(cell: int) -> AtlasTexture:
	var region := AtlasTexture.new()
	region.atlas = ATLAS
	var extent := Vector2(28, 28)
	match cell:
		0: extent = Vector2(24, 24)
		1: extent = Vector2(18, 11)
		2: extent = Vector2(15, 13)
		5: extent = Vector2(11, 11)
		6: extent = Vector2(59, 29)
		7: extent = Vector2(9, 18)
		8: extent = Vector2(7, 8)
		9: extent = Vector2(15, 5)
		10: extent = Vector2(4, 4)
		11: extent = Vector2(26, 26)
		12: extent = Vector2(8, 8)
	# Tight regions avoid rendering the atlas cells' unused transparent padding.
	region.region = Rect2(Vector2(cell * 128 + 64, 64) - extent, extent * 2)
	return region


func _sprite(cell: int, parent: Node) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture(cell)
	parent.add_child(sprite)
	return sprite


func _ready() -> void:
	if kind in ["shrine", "pool", "flower", "seed", "pop"]:
		height = 0
	shadow = _sprite(9, self)
	shadow.position = Vector2(1, 3)
	shadow.scale.x = 1.0 if kind == "bubble" else 12.0 / 14.0
	sprite_root = Node2D.new()
	add_child(sprite_root)
	cosmetic = Node2D.new()
	sprite_root.add_child(cosmetic)
	match kind:
		"wisp":
			_build_wisp()
		"bubble":
			body = _sprite(0, cosmetic)
			var glow := _sprite(12, cosmetic)
			glow.position.y = 4
			glow.scale = Vector2.ONE * 1.6
			seed = _sprite(8, cosmetic)
			seed.position.y = 4
			seed.scale = Vector2.ONE * 1.6
		"bee":
			wings = _sprite(2, sprite_root)
			body = _sprite(1, sprite_root)
		"shrine":
			body = _sprite(3, sprite_root)
		"mote":
			body = _sprite(5, sprite_root)
			body.scale = Vector2.ONE * 1.6
			shadow.scale.x *= 1.6
		"pool":
			body = _sprite(6, sprite_root)
			body.scale = Vector2.ONE / 0.75
		"flower":
			body = _sprite(7, sprite_root)
		"seed":
			body = _sprite(8, sprite_root)
			body.scale = Vector2.ONE * 1.6
		"pop":
			for index in range(12):
				particles.append(_sprite(10, sprite_root))
	refresh(phase, height)


func _build_wisp() -> void:
	var skeleton := Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	sprite_root.add_child(skeleton)
	var bone := Bone2D.new()
	bone.name = "Body"
	bone.rest = Transform2D.IDENTITY
	bone.set_autocalculate_length_and_angle(false)
	bone.set_length(24.0)
	skeleton.add_child(bone)
	body = Sprite2D.new()
	body.texture = WISP_DIRECTIONS
	body.hframes = 8
	body.frame = facing
	body.position.y = -27.0
	body.scale = Vector2(0.72, 0.72)
	bone.add_child(body)
	breath_ring = TextureProgressBar.new()
	breath_ring.texture_progress = texture(11)
	breath_ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	breath_ring.radial_initial_angle = 270
	breath_ring.position = Vector2(-26, -49)
	breath_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breath_ring.step = 0
	sprite_root.add_child(breath_ring)
	animator = AnimationPlayer.new()
	sprite_root.add_child(animator)
	var animation := Animation.new()
	animation.length = 2.4
	animation.loop_mode = Animation.LOOP_LINEAR
	var bob: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(bob, NodePath("Skeleton2D/Body:position:y"))
	animation.track_set_interpolation_type(bob, Animation.INTERPOLATION_CUBIC)
	for key in [Vector2(0, 0), Vector2(0.6, -3), Vector2(1.2, 0), Vector2(1.8, 3), Vector2(2.4, 0)]:
		animation.track_insert_key(bob, key.x, key.y)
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
	sprite_root.position = Vector2(0, -height)
	match kind:
		"wisp":
			body.frame = facing
			breath_ring.value = progress * 100
			sprite_root.rotation = lean if not reduced_motion else 0.0
			breath_ring.tint_progress = Color("#e7c17b") if warning else Color.WHITE
		"bubble":
			sprite_root.position += Vector2(sin(phase) * 1.5, cos(phase * 0.7) * 1.5)
			body.scale = Vector2.ONE * (1 + strain / 11.0)
			body.modulate = Color("#efc6b9") if strain > 0.3 else Color.WHITE
		"bee":
			# Scale around the wing attachment rather than the body origin.
			wings.position.y = -9
			wings.offset.y = 9
			wings.scale.y = (3 + sin(phase * 18) * 2) / 3
		"shrine":
			body.texture = texture(4 if active else 3)
		"mote":
			sprite_root.position.y += sin(phase * 2) * 3
		"seed":
			sprite_root.position = Vector2.ZERO
		"pop":
			refresh_pop()


func face_toward(direction: Vector2) -> void:
	if direction.length_squared() > 0.001:
		facing = posmod(int(round(direction.angle() / (PI / 4))), 8)
		body.frame = facing


func refresh_pop() -> void:
	for index in range(particles.size()):
		particles[index].position = Vector2.from_angle(TAU * index / 12.0) * (8 + progress * 38)
		particles[index].scale = Vector2.ONE * maxf(1.0 / 6.0, 1 - progress)


func pulse(amount: float = 1.08, axis: int = -1) -> void:
	if accent != null:
		accent.kill()
	cosmetic.scale = Vector2.ONE
	if reduced_motion:
		return
	var target: Vector2 = Vector2.ONE * amount
	if axis == 0:
		target = Vector2(0.94, 1.06)
	elif axis == 1:
		target = Vector2(1.06, 0.94)
	accent = create_tween()
	accent.tween_property(cosmetic, "scale", target, 0.10)
	accent.tween_property(cosmetic, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)


func clear_accent() -> void:
	if accent != null:
		accent.kill()
	cosmetic.scale = Vector2.ONE
	sprite_root.rotation = 0


func freeze_accent(value: bool) -> void:
	if accent != null and accent.is_valid():
		if value:
			accent.pause()
		else:
			accent.play()
