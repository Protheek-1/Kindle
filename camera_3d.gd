extends Camera3D

@export var smooth_speed: float = 8.0
@onready var player: Node3D = get_node("../Player")
var offset: Vector3
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	offset = global_position - player.global_position


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if player:
		var target_pos := player.global_position + offset
		global_position = global_position.lerp(target_pos, smooth_speed * delta)
