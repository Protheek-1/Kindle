extends Label
var elaspsed_time: float = 0.0
var is_running: bool = true

func _process(delta: float) -> void:
	if not is_running:
		return
	elaspsed_time += delta
	text = _format_time(elaspsed_time)

func _format_time(t: float) -> String:
	var minutes: int = int(t) / 60
	var seconds: int = int(t) % 60
	return "%02d:%02d" % [minutes, seconds]
func stop_timer() -> void:
	is_running = false
func reset_timer() -> void:
	elaspsed_time = 0.0
	is_running = true
	text = "00:00"
