extends Area3D

signal picked_up(stick_node: Node3D)
@onready var player: Node3D = get_tree().get_first_node_in_group("player")
func _ready() -> void:
	body_entered.connect(_on_body_entered)
func _process(_delta: float) -> void:
	if player and global_position.distance_to(player.global_position) < 0.25:
		try_pickup(player)
func _on_body_entered(body: Node3D) -> void:
	try_pickup(body)
func try_pickup(body: Node3D) -> void:
	if body.has_method("add_stick") and body.add_stick():
		picked_up.emit(self)
		queue_free()
