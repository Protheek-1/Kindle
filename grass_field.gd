extends MultiMeshInstance3D

@export var density: float = 12.0
@export var area_size: float = 24

func _ready() -> void:
	#var floor_node := get_node_or_null("../Floor")
	#if floor_node and floor_node.mesh is PlaneMesh:
		#area_size = floor_node.mesh.size.x
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offsets := [Vector3(-0.08, 0, 0), Vector3(0.0, 0, 0.05), Vector3(0.08, 0, -0.04)]
	var tilts := [-0.14, 0.02, 0.15]
	
	for i in range(3):
		var base: Vector3 = offsets[i]
		var top := base + Vector3(tilts[i], 0.75, 0.0)
		var half_w := 0.08
		var glyph_id := float(i) 
		var bl := base + Vector3(-half_w, 0.0, 0.0)
		var br := base + Vector3(half_w, 0.0, 0.0)
		var tl := top + Vector3(-half_w, 0.0, 0.0)
		var tr := top + Vector3(half_w, 0.0, 0.0)
		
		st.set_uv(Vector2(0,1)); st.set_uv2(Vector2(glyph_id, 0)); st.add_vertex(bl)
		st.set_uv(Vector2(1, 1)); st.set_uv2(Vector2(glyph_id, 0)); st.add_vertex(br)
		st.set_uv(Vector2(0,0)); st.set_uv2(Vector2(glyph_id, 0)); st.add_vertex(tl)
		st.set_uv(Vector2(1, 1)); st.set_uv2(Vector2(glyph_id, 0)); st.add_vertex(br)
		st.set_uv(Vector2(1,0)); st.set_uv2(Vector2(glyph_id, 0)); st.add_vertex(tr)
		st.set_uv(Vector2(0,0)); st.set_uv2(Vector2(glyph_id, 0)); st.add_vertex(tl)
		
	st.generate_normals()
	var tuft_mesh := st.commit()
	var total_tufts := int(area_size * area_size * density)
	
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = tuft_mesh
	mm.instance_count = total_tufts

	for i in range(total_tufts):
		var pos := Vector3(
			randf_range(-area_size * 0.5, area_size * 0.5),
			0.0,
			randf_range(-area_size * 0.5, area_size * 0.5)
		)
		var rot := Basis(Vector3.UP, randf_range(0.0, TAU))
		var scale_y := randf_range(0.7, 1.35)
		var xform := Transform3D(rot.scaled(Vector3(1.0, scale_y, 1.0)), pos)
		mm.set_instance_transform(i, xform)
		# Store tuft's X and Z in custom data!
		mm.set_instance_custom_data(i, Color(pos.x, pos.z, 0.0, 0.0))

	multimesh = mm
	custom_aabb = AABB(Vector3(-50.0, -2.0, -50.0), Vector3(100.0, 5.0, 100.0))
@onready var player: Node3D = get_node_or_null("../Player")
func _process(_delta: float) -> void:
	if not player or not multimesh:
		return
	if player and material_override is ShaderMaterial:
		material_override.set_shader_parameter("player_pos", player.global_position)
	var half := area_size * 0.5
	var centre := player.global_position
	for i in range(multimesh.instance_count):
		var xform: Transform3D = multimesh.get_instance_transform(i)
		var dx: float = xform.origin.x - centre.x
		var dz: float = xform.origin.z - centre.z
		if absf(dx) > half or absf(dz) > half:
			xform.origin.x = centre.x + fposmod(dx + half, area_size) - half
			xform.origin.z = centre.z + fposmod(dz + half, area_size) - half
			multimesh.set_instance_transform(i, xform)
			multimesh.set_instance_custom_data(i, Color(xform.origin.x, xform.origin.z, 0.0, 0.0))
