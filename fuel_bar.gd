extends ProgressBar

@export var drain_per_second: float = 2.0
@export var max_flame_emission: float = 4.0
@export var fuel_per_stick: float = 25.0
@export var drop_off_radius: float = 3.8
@export var fill_speed: float = 35.0
var target_fuel: float = -1.0
@export var light: OmniLight3D
var warmth_zone: Area3D
var flame_mats: Array[ShaderMaterial] = []
var campfire: Node3D
var player: Node3D

#func _ready() -> void:
	#for node in get_tree().root.find_children("*", "CampfireLight", true, false):
		#light = node as OmniLight3D
		#break
		
func _process(delta: float) -> void:
	if target_fuel < 0.0:
		target_fuel = value
	target_fuel = max(min_value, target_fuel - drain_per_second * delta)
	if value < target_fuel:
		value = move_toward(value, target_fuel, fill_speed * delta)
	else:
		value = target_fuel
	#var ratio := value / max_value
	var has_fuel := value > 0.01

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
			var light_curve: float = pow(ratio, 0.35)
			var flicker := sin(Time.get_ticks_msec() * 0.01) * 0.25 * ratio
			light.light_energy = lerp(0.8, 7.0, ratio) + flicker
		else:
			light.light_energy = 0.0

	# 2. Fade flame alpha & emission down to completely invisible at 0% fuel
	for mat in flame_mats:
		mat.set_shader_parameter("fuel_ratio", ratio)
		var param = mat.get_shader_parameter("albedo")
		var col: Color = param if param is Color else Color(1.0, 0.55, 0.1)

		col.a = ratio
		mat.set_shader_parameter("albedo", col)

	# 3. Keep WarmthZone full-size until fuel completely hits 0
	if warmth_zone:
		warmth_zone.monitoring = has_fuel
	
	if not campfire:
		campfire = get_tree().root.find_child("Campfire", true, false)
	if not player:
		player = get_tree().root.find_child("Player", true, false)
	if campfire and player and campfire.global_position.distance_to(player.global_position) <= drop_off_radius:
		if player.has_method("consume_sticks"):
			var sticks_added: int = player.consume_sticks()
			if sticks_added > 0:
				target_fuel = min(max_value, target_fuel + sticks_added * fuel_per_stick)
