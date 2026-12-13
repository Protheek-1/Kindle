extends ColorRect

@export var temp_bar: ProgressBar
var prev_heat: float = -1.0
var warming_smooth: float = 0.0
var cold_smooth: float = 0.0
var warm_hold: float = 0.0

func _ready() -> void:
	if not temp_bar:
		temp_bar = get_tree().root.find_child("*Temp*", true, false) as ProgressBar
		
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
