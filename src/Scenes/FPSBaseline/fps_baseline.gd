extends Control

var update_elapsed: float = 0.0


func _process(delta: float) -> void:
	update_elapsed += delta
	if update_elapsed >= 0.25:
		update_elapsed = 0.0
		$FPS.text = "%d FPS" % Engine.get_frames_per_second()
