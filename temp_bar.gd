extends ProgressBar

@export var drain_per_second: float = 2.0
@export var warm_per_second: float = 12.0

var warmth_zone: Area3D
var player: Node3D

func _process(delta: float) -> void:
	if not warmth_zone:
		warmth_zone = get_tree().root.find_child("WarmthZone", true, false)
	if not player:
		player = get_tree().root.find_child("Player", true, false)

	var is_warm := false
	if warmth_zone and player:
		is_warm = warmth_zone.overlaps_body(player)

	if is_warm:
		value = min(max_value, value + warm_per_second * delta)
	else:
		value = max(min_value, value - drain_per_second * delta)
