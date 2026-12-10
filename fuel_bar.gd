extends ProgressBar

@export var drain_per_second: float = 2.0
@export var max_flame_emission: float = 4.0

var light: OmniLight3D
var warmth_zone: Area3D
var flame_mats: Array[ShaderMaterial] = []

func _process(delta: float) -> void:
	value = max(min_value, value - drain_per_second * delta)
	#var ratio := value / max_value
	var has_fuel := value > 0.0

	if not light:
		light = get_tree().root.find_child("OmniLight3D", true, false)
	if not warmth_zone:
		warmth_zone = get_tree().root.find_child("WarmthZone", true, false)

	# Grab the converted flame ShaderMaterials from your Campfire mesh once
	if flame_mats.is_empty():
		var cf := get_tree().root.find_child("Campfire", true, false)
		if cf:
			var mesh_inst := cf.find_child("*", true, false) as MeshInstance3D
			if mesh_inst:
				for i in range(mesh_inst.get_surface_override_material_count()):
					var mat := mesh_inst.get_active_material(i)
					if mat is ShaderMaterial:
						flame_mats.append(mat)

	# 1. Dim OmniLight3D (goes completely out at 0% fuel)
	if light:
		if has_fuel:
			var flicker := sin(Time.get_ticks_msec() * 0.01) * 0.25 * ratio
			#light.omni_range = lerp(2.0, 13.0, ratio) + flicker
			light.light_energy = lerp(0.5, 3.5, ratio) + flicker
		else:
			light.light_energy = 0.0

	# 2. Fade flame alpha & emission down to completely invisible at 0% fuel
	for mat in flame_mats:
		mat.set_shader_parameter("emission_energy", max_flame_emission * ratio)
		var col: Color = mat.get_shader_parameter("albedo")
		col.a = ratio
		mat.set_shader_parameter("albedo", col)

	# 3. Keep WarmthZone full-size until fuel completely hits 0
	if warmth_zone:
		warmth_zone.monitoring = has_fuel
