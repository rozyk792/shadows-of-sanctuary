@tool
class_name GothicPortalDecor
extends Node3D

@export var rebuild: bool = false:
	set(v):
		rebuild = false
		if is_inside_tree():
			_build_decor()

var _chain_root: Node3D
var _sway_chains: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	_build_decor()


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += dt
	for i in range(_sway_chains.size()):
		var ch := _sway_chains[i]
		if is_instance_valid(ch):
			ch.rotation.z = sin(_time * (1.1 + float(i) * 0.21) + float(i)) * 0.04


func _build_decor() -> void:
	for c in get_children():
		if c.name == "GeneratedPortalDecor":
			c.queue_free()
	_sway_chains.clear()

	_chain_root = Node3D.new()
	_chain_root.name = "GeneratedPortalDecor"
	add_child(_chain_root)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.24, 0.27, 0.33, 1.0)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.32

	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.32, 0.84, 1.0, 1.0)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.18, 0.74, 1.0, 1.0)
	rune_mat.emission_energy_multiplier = 2.0

	# 1. Forged-iron hanging chains from the gothic arch & draped to side pillars
	_add_hanging_chain(Vector3(-1.82, 4.18, -0.76), 12, iron_mat)
	_add_hanging_chain(Vector3(1.82, 4.18, -0.76), 12, iron_mat)
	_add_hanging_chain(Vector3(-1.28, 3.85, -0.82), 8, iron_mat)
	_add_hanging_chain(Vector3(1.28, 3.85, -0.82), 8, iron_mat)
	_add_catenary_chain(Vector3(-3.35, 3.75, -0.45), Vector3(-1.85, 3.35, -0.74), 12, 0.52, iron_mat)
	_add_catenary_chain(Vector3(3.35, 3.75, -0.45), Vector3(1.85, 3.35, -0.74), 12, 0.52, iron_mat)

	# 2. Sleek carved glowing runes flush along the gothic stone piers & keystone
	var rune_positions := [
		Vector3(-1.58, 1.08, -0.78),
		Vector3(-1.58, 1.78, -0.78),
		Vector3(-1.52, 2.48, -0.78),
		Vector3(-1.12, 3.24, -0.78),
		Vector3(0.0, 3.92, -0.78),
		Vector3(1.12, 3.24, -0.78),
		Vector3(1.52, 2.48, -0.78),
		Vector3(1.58, 1.78, -0.78),
		Vector3(1.58, 1.08, -0.78),
	]
	var glyph_v := BoxMesh.new()
	glyph_v.size = Vector3(0.03, 0.18, 0.025)
	var glyph_d := BoxMesh.new()
	glyph_d.size = Vector3(0.105, 0.026, 0.025)

	for i in range(rune_positions.size()):
		var holder := Node3D.new()
		holder.position = rune_positions[i]
		var tilt := clampf(-rune_positions[i].x * 0.2, -0.35, 0.35) if rune_positions[i].y > 2.8 else 0.0
		holder.rotation.z = tilt
		_chain_root.add_child(holder)

		var g1 := MeshInstance3D.new()
		g1.mesh = glyph_v
		g1.material_override = rune_mat
		holder.add_child(g1)

		var g2 := MeshInstance3D.new()
		g2.mesh = glyph_d
		g2.position = Vector3(0.0, 0.035, -0.005)
		g2.rotation.z = 0.62 if (i % 2 == 0) else -0.62
		g2.material_override = rune_mat
		holder.add_child(g2)

		var g3 := MeshInstance3D.new()
		g3.mesh = glyph_d
		g3.position = Vector3(0.0, -0.04, -0.005)
		g3.rotation.z = -0.52 if (i % 2 == 0) else 0.52
		g3.material_override = rune_mat
		holder.add_child(g3)

	# 3. Floating arcane cyan embers rising from the portal
	var sparks := GPUParticles3D.new()
	sparks.position = Vector3(0.0, 1.95, -0.25)
	sparks.amount = 36
	sparks.lifetime = 2.4
	sparks.preprocess = 1.2

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(1.1, 1.5, 0.32)
	pmat.direction = Vector3(0.0, 1.0, -0.3)
	pmat.spread = 32.0
	pmat.gravity = Vector3(0.0, 0.32, 0.0)
	pmat.initial_velocity_min = 0.22
	pmat.initial_velocity_max = 0.68
	pmat.scale_min = 0.035
	pmat.scale_max = 0.08
	pmat.color = Color(0.45, 0.88, 1.0, 0.9)
	sparks.process_material = pmat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.13)
	var smat := ShaderMaterial.new()
	var s_shader: Variant = load("res://shaders/soft_particle.gdshader")
	if s_shader is Shader:
		smat.shader = s_shader
		smat.set_shader_parameter("particle_color", Color(0.42, 0.88, 1.0, 1.0))
		smat.set_shader_parameter("intensity", 2.2)
		quad.material = smat
	sparks.draw_pass_1 = quad
	_chain_root.add_child(sparks)


func _add_hanging_chain(anchor_pos: Vector3, links: int, mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = anchor_pos
	_chain_root.add_child(pivot)
	_sway_chains.append(pivot)

	var link_mesh := TorusMesh.new()
	link_mesh.inner_radius = 0.048
	link_mesh.outer_radius = 0.095
	link_mesh.rings = 10
	link_mesh.ring_segments = 8

	for i in range(links):
		var link := MeshInstance3D.new()
		link.mesh = link_mesh
		link.material_override = mat
		link.position = Vector3(0.0, -float(i) * 0.145, 0.0)
		link.scale = Vector3(0.8, 1.28, 1.0)
		link.rotation_degrees = Vector3(90.0, 90.0 if (i % 2 == 1) else 0.0, 0.0)
		pivot.add_child(link)


func _add_catenary_chain(p_start: Vector3, p_end: Vector3, links: int, sag: float, mat: Material) -> void:
	var holder := Node3D.new()
	_chain_root.add_child(holder)

	var link_mesh := TorusMesh.new()
	link_mesh.inner_radius = 0.045
	link_mesh.outer_radius = 0.09
	link_mesh.rings = 10
	link_mesh.ring_segments = 8

	for i in range(links):
		var t := float(i) / float(maxi(1, links - 1))
		var pos := p_start.lerp(p_end, t)
		pos.y -= sin(t * PI) * sag
		var link := MeshInstance3D.new()
		link.mesh = link_mesh
		link.material_override = mat
		link.position = pos
		link.rotation_degrees = Vector3(90.0, 90.0 if (i % 2 == 1) else 0.0, 0.0)
		holder.add_child(link)
