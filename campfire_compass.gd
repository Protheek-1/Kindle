extends Control
@export var player: Node3D
@export var campfire: Node3D
@export var camera: Camera3D
@export var edge_margin: float = 48.0
@export var hide_distance: float = 10.0

func _process(_delta: float) -> void:
	if not (player and campfire and camera):
		return
	if player.global_position.distance_to(campfire.global_position) < hide_distance:
		visible = false
		return
	var screen_rect: Rect2 = get_viewport().get_visible_rect()
	var safe_rect: Rect2 = screen_rect.grow(-edge_margin)
	var player_screen: Vector2 = camera.unproject_position(player.global_position)
	var fire_screen: Vector2 = camera.unproject_position(campfire.global_position)
	
	if safe_rect.has_point(fire_screen):
		visible = false
		return
	visible = true
	var dir: Vector2 = fire_screen - player_screen
	if dir.length_squared() < 0.001:
		return
	var half_extents: Vector2 = safe_rect.size * 0.5
	var centre: Vector2 = safe_rect.get_center()
	var rel: Vector2 = fire_screen - centre
	var scale_x: float = half_extents.x / max(abs(rel.x), 0.0001)
	var scale_y: float = half_extents.y / max(abs(rel.y), 0.0001)
	var edge_pos: Vector2 = centre + rel * min(scale_x, scale_y)
	global_position = edge_pos - pivot_offset
	rotation = rel.angle() + PI * 0.5
