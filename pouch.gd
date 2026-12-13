extends Label

@export var max_sticks: int = 3
@export var player: Node
var current_sticks: int = 0

func _ready() -> void:
	if player and player.has_signal("sticks_changed"):
		player.sticks_changed.connect(_on_sticks_changed)
	else:
		_on_sticks_changed(0, 3)
		
func _on_sticks_changed(current_sticks: int, max_sticks: int) -> void:
	var slots: String = ""
	for i in range(max_sticks):
		slots += "/ " if i < current_sticks else". "
	text = "POUCH [ %s] %d/%d" % [slots, current_sticks, max_sticks]
	if current_sticks >= max_sticks:
		modulate = Color(0.981, 0.855, 0.396, 1.0)
	elif current_sticks > 0:
		modulate = Color(0.827, 0.658, 0.464, 1.0)
	else:
		modulate = Color(0.873, 0.812, 0.836, 1.0)
