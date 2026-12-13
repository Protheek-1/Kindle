extends CharacterBody3D
signal sticks_changed(current: int, max_sticks: int)
@onready var mesh: Node3D = $MeshInstance3D
const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const DASH_SPEED = 14.0
const  DASH_DURATION = 0.18
const DASH_COOLDOWN = 0.3
const DASH_HEAT_COST = 0.07
@export var max_sticks: int = 3
@export var wall_material: ShaderMaterial
var held_sticks: int = 0
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_direction: Vector3 = Vector3.ZERO
var temp_bar: ProgressBar

func _physics_process(delta: float) -> void:
	RenderingServer.global_shader_parameter_set("player_pos", global_position)
	if wall_material:
		wall_material.set_shader_parameter("player_world_pos", global_position)
	if not temp_bar:
		temp_bar = get_tree().root.find_child("*Temp*", true, false) as ProgressBar
	if dash_timer > 0.0:
		dash_timer -= delta
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).rotated(Vector3.UP, deg_to_rad(45.0)).normalized()
	if Input.is_action_just_pressed("dash") and dash_timer <= 0.0 and dash_cooldown_timer <= 0.0:
		if temp_bar and temp_bar.value > (temp_bar.max_value * DASH_HEAT_COST) + 1.0:
			temp_bar.value -= temp_bar.max_value * DASH_HEAT_COST
			dash_timer = DASH_DURATION
			dash_cooldown_timer = DASH_COOLDOWN
			dash_direction = direction if direction != Vector3.ZERO else Vector3(-sin(mesh.rotation.y), 0.0, -cos(mesh.rotation.y)).normalized()
	if dash_timer > 0.0:
		velocity.x = dash_direction.x * DASH_SPEED
		velocity.z = dash_direction.z * DASH_SPEED
		mesh.rotation.y = atan2(-dash_direction.x, -dash_direction.z)

	elif direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		mesh.rotation.y = atan2(-direction.x, -direction.z)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
func add_stick() -> bool:
	if held_sticks >= max_sticks:
		return false
	held_sticks += 1
	sticks_changed.emit(held_sticks, max_sticks)
	return true
	
func consume_sticks() -> int:
	var count := held_sticks
	held_sticks = 0
	sticks_changed.emit(held_sticks, max_sticks)
	return count
