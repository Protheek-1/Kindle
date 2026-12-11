extends Area3D

signal picked_up(stick_node: Node3D)
@export var fuel_amount: float = 15.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	
func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		if body.has_method("add_fuel"):
			body.add_fuel(fuel_amount)
		picked_up.emit(self)
		queue_free()
