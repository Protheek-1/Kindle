extends Node3D

@export var stick_scene: PackedScene
@export var max_active_sticks: int = 10
@export_group("Square Playable Bounds")
@export var outer_area_size: float = 80.0
@export var inner_clearing_size: float = 20.0
@export var min_player_distance: float = 10.0
@export var ground_y: float = 0.25
@export var player: Node3D
@export var min_stick_distance: float = 10.0

func _ready() -> void:
	for i in max_active_sticks:
		spawn_stick()
	
func spawn_stick() -> void:
	if not stick_scene:
		return
	var pos := get_valid_spawn_point()
	var stick := stick_scene.instantiate() as Node3D
	add_child(stick)
	stick.position = pos
	stick.rotation.y = randf_range(0.0, TAU)
	stick.picked_up.connect(_on_stick_picked_up)
	
func _on_stick_picked_up(_stick_node: Node3D) -> void:
	await get_tree().process_frame
	spawn_stick()
	
func get_valid_spawn_point() -> Vector3:
	var outer_half := outer_area_size * 0.5
	var inner_half := inner_clearing_size * 0.5
	for attempt in 30:
		var x := randf_range(-outer_half, outer_half)
		var z := randf_range(-outer_half, outer_half) 
		if absf(x) < inner_half and absf(z) < inner_half:
			continue
		var candidate := Vector3(x, ground_y, z)
		if player and candidate.distance_to(player.global_position) < min_player_distance:
			continue
		var too_close_to_stick := false
		for child in get_children():
			if child is Node3D and candidate.distance_to(child.position) < min_stick_distance:
				too_close_to_stick = true
				break
		if too_close_to_stick:
			continue
		return candidate
	return Vector3(inner_half + 2.0, ground_y, 0.0)
