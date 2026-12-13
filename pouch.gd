extends Label
@export var max_sticks: int = 3
var current_sticks: int = 0

func _ready() -> void:
	update_pouch(current_sticks)

func update_pouch(count: int) -> void:
	current_sticks = clampi(count, 0, max_sticks)
	var slots: String = ""
	for i in range(max_sticks)
