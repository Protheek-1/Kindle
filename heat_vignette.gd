extends ColorRect

@export var temp_bar: ProgressBar
@export var player: Node
@export var stopwatch: Label
@export var restart_prompt: Label
var is_frozen: bool = false
var prev_heat: float = -1.0
var warming_smooth: float = 0.0
var cold_smooth: float = 0.0
var warm_hold: float = 0.0

func _ready() -> void:
	if not temp_bar:
		temp_bar = get_tree().root.find_child("*Temp*", true, false) as ProgressBar
	if not player:
		player = get_tree().root.find_child("Player", true, false)
	if not stopwatch:
		stopwatch = get_tree().root.find_child("Stopwatch", true, false) as Label
	if not restart_prompt:
		restart_prompt = get_tree().root.find_child("RestartPrompt", true, false) as Label
	if restart_prompt:
		restart_prompt.visible = false
		
func _process(delta: float) -> void:
	var mat := material as ShaderMaterial
	if not (temp_bar and mat):
		return
	var ratio: float = clampf(temp_bar.value / temp_bar.max_value, 0.0, 1.0)
	mat.set_shader_parameter("heat_ratio", ratio)
	if prev_heat >= 0.0:
		if temp_bar.value > prev_heat + 0.0001 or (ratio >= 0.99 and temp_bar.value >= prev_heat - 0.0001):
			warm_hold = 0.25
		else:
			warm_hold = maxf(warm_hold - delta, 0.0)
	var target_warm: float = 1.0 if warm_hold > 0.0 else 0.0
	warming_smooth = move_toward(warming_smooth, target_warm, delta * 1.6)
	var target_cold: float = 1.0 if (ratio < 0.30) else 0.0
	cold_smooth = move_toward(cold_smooth, target_cold, delta * 1.6)
	mat.set_shader_parameter("warm_alpha", warming_smooth)
	mat.set_shader_parameter("cold_alpha", cold_smooth)
	prev_heat = temp_bar.value
	if ratio <= 0.001 and not is_frozen:
		_trigger_freeze_gameover()
func _unhandled_input(event: InputEvent) -> void:
	if is_frozen and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()

func _trigger_freeze_gameover() -> void:
	is_frozen = true
	if player:
		player.set_physics_process(false)
		player.set_process(false)
	if stopwatch:
		if stopwatch.has_method("stop_timer"):
			stopwatch.stop_timer()
		stopwatch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stopwatch.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stopwatch.pivot_offset = stopwatch.size * 0.5
		var screen_centre: Vector2 = get_viewport().get_visible_rect().size * 0.5
		var target_pos: Vector2 = screen_centre - (stopwatch.size * 0.5) - Vector2(32, 80)
		var tween := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(stopwatch, "global_position", target_pos, 0.75)
		tween.tween_property(stopwatch, "scale", Vector2(2.5, 2.5), 0.75)
	if restart_prompt:
		restart_prompt.visible = true
		restart_prompt.modulate.a = 0.0
		var prompt_tween := create_tween()
		prompt_tween.tween_interval(0.35)
		prompt_tween.tween_property(restart_prompt, "modulate:a", 1.0, 0.5)
