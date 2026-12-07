extends ProgressBar
@export var drain_per_second: float = 2.0

func _process(delta: float) -> void:
	value = max(min_value, value - drain_per_second * delta)
