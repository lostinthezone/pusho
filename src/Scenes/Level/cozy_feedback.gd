extends Node2D

const Visual = preload("res://Scenes/Level/actor_visual.gd")
const LIMIT: int = 8
var reduced_motion: bool = false
var muted: bool = false
var unlocked: bool = false
var frozen: bool = false
var particles: Array[Sprite2D] = []
var velocities: Array[Vector2] = []
var ages: Array[float] = []
var lives: Array[float] = []
var event_cooldowns: Dictionary[String, float] = {}
var clock: float = 0.0
var sounds: Dictionary[String, AudioStreamWAV] = {}
var players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for index in range(LIMIT):
		var sprite := Sprite2D.new()
		sprite.texture = Visual.texture(10)
		sprite.hide()
		add_child(sprite)
		particles.append(sprite)
		velocities.append(Vector2.ZERO)
		ages.append(0)
		lives.append(0)
	for index in range(4):
		var player := AudioStreamPlayer.new()
		player.volume_db = -15
		add_child(player)
		players.append(player)
	for entry in [["blow", 420.0], ["pickup", 720.0], ["checkpoint", 540.0], ["warning", 300.0], ["pop", 220.0], ["splash", 380.0], ["delivery", 850.0], ["tap", 600.0], ["refill", 660.0]]:
		sounds[entry[0]] = _tone(entry[1])


func _tone(frequency: float) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(6615 * 2)
	for index in range(6615):
		var t: float = float(index) / 22050
		var envelope: float = minf(t / 0.025, 1) * pow(1 - t / 0.3, 2)
		var value: int = int((sin(TAU * frequency * t) + sin(TAU * frequency * 1.5 * t) * 0.2) * envelope * 6500)
		samples.encode_s16(index * 2, value)
	sound.data = samples
	return sound


func play(event: String) -> void:
	if muted or not unlocked or frozen:
		return
	if event_cooldowns.get(event, -1.0) > clock:
		return
	event_cooldowns[event] = clock + (0.8 if event == "warning" else (0.6 if event == "blow" else 0.15))
	for player in players:
		if not player.playing:
			player.stream = sounds[event]
			player.play()
			return


func burst(point: Vector2, color: Color, count: int = 8) -> void:
	var remaining: int = mini(count, 4) if reduced_motion else count
	for index in range(LIMIT):
		if remaining <= 0:
			break
		if particles[index].visible:
			continue
		particles[index].position = point
		particles[index].modulate = Color(color, 1.0)
		particles[index].scale = Vector2.ONE * 0.65
		particles[index].show()
		velocities[index] = Vector2(randf_range(-30, 30), randf_range(-55, -20))
		ages[index] = 0
		lives[index] = randf_range(0.4, 0.7)
		remaining -= 1


func _process(delta: float) -> void:
	if frozen:
		return
	clock += delta
	for index in range(LIMIT):
		if not particles[index].visible:
			continue
		ages[index] += delta
		if ages[index] >= lives[index]:
			particles[index].hide()
			continue
		velocities[index].y += 50 * delta
		particles[index].position += velocities[index] * delta
		particles[index].scale = Vector2.ONE * maxf(0.1, 0.65 * (1 - ages[index] / lives[index]))


func set_frozen(value: bool) -> void:
	frozen = value
	for player in players:
		player.stream_paused = value


func set_muted(value: bool) -> void:
	muted = value
	if value:
		for player in players:
			player.stop()


func clear() -> void:
	event_cooldowns.clear()
	for particle in particles:
		particle.hide()
	for player in players:
		player.stop()
