class_name CombatVFX
extends RefCounted

const SWORD_TRAIL_SHADER := preload("res://shaders/sword_trail.gdshader")
const WHIRLWIND_SHADER := preload("res://shaders/whirlwind_vortex.gdshader")
const SOFT_PARTICLE_SHADER := preload("res://shaders/soft_particle.gdshader")

static var vfx_quality_scale: float = 1.0
static var _spark_pool: Array = []
static var _wave_pool: Array = []
static var _cached_wave_mesh: ArrayMesh = null


static func _build_arc_ribbon_mesh(inner_r: float, outer_r: float, start_deg: float, end_deg: float, segs: int = 24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := deg_to_rad(lerpf(start_deg, end_deg, t0))
		var a1 := deg_to_rad(lerpf(start_deg, end_deg, t1))

		var p0_in := Vector3(sin(a0) * inner_r, 0.0, cos(a0) * inner_r)
		var p0_out := Vector3(sin(a0) * outer_r, 0.0, cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * inner_r, 0.0, cos(a1) * inner_r)
		var p1_out := Vector3(sin(a1) * outer_r, 0.0, cos(a1) * outer_r)

		# Triangle 1
		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p0_in)
		st.set_uv(Vector2(t0, 1.0))
		st.add_vertex(p0_out)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p1_out)

		# Triangle 2
		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p0_in)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p1_out)
		st.set_uv(Vector2(t1, 0.0))
		st.add_vertex(p1_in)

	return st.commit()


static func spawn_sword_slash(parent: Node, origin: Vector3, yaw: float, combo_step: int, weapon_element: String = "") -> void:
	if not is_instance_valid(parent):
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin + Vector3(0.0, 1.12, 0.0)
	root.rotation.y = yaw

	var is_finisher := (combo_step == 3)
	var mesh_inst := MeshInstance3D.new()
	var start_deg := -110.0
	var end_deg := 105.0
	var tilt_z := 16.0
	if combo_step == 2:
		start_deg = 110.0
		end_deg = -105.0
		tilt_z = -18.0
	elif is_finisher:
		start_deg = -145.0
		end_deg = 145.0
		tilt_z = 5.0

	mesh_inst.mesh = _build_arc_ribbon_mesh(1.25 if not is_finisher else 1.5, 2.2 if not is_finisher else 2.75, start_deg, end_deg, 28)
	mesh_inst.rotation_degrees.z = tilt_z

	var core_col := Color(0.82, 0.96, 1.0, 1.0) if is_finisher else Color(0.55, 0.92, 1.0, 1.0)
	var edge_col := Color(0.18, 0.62, 1.0, 1.0) if is_finisher else Color(0.08, 0.42, 0.98, 1.0)
	match weapon_element:
		"fire":
			core_col = Color(0.92, 0.72, 0.4, 1.0)
			edge_col = Color(0.78, 0.24, 0.06, 1.0)
		"cold":
			core_col = Color(0.82, 0.98, 1.0, 1.0)
			edge_col = Color(0.12, 0.78, 1.0, 1.0)
		"lightning":
			core_col = Color(0.88, 0.86, 1.0, 1.0)
			edge_col = Color(0.45, 0.32, 1.0, 1.0)
		"blood":
			core_col = Color(0.88, 0.44, 0.5, 1.0)
			edge_col = Color(0.62, 0.07, 0.16, 1.0)

	var mat := ShaderMaterial.new()
	mat.shader = SWORD_TRAIL_SHADER
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("edge_color", edge_col)
	mat.set_shader_parameter("progress", 0.05)
	mat.set_shader_parameter("opacity", 0.72 if weapon_element in ["fire", "blood"] else 0.9)
	mesh_inst.material_override = mat
	root.add_child(mesh_inst)

	# Secondary inner energy flash arc
	var inner_inst := MeshInstance3D.new()
	inner_inst.mesh = _build_arc_ribbon_mesh(1.65, 2.1 if not is_finisher else 2.55, start_deg, end_deg, 20)
	inner_inst.rotation_degrees.z = tilt_z
	inner_inst.position.y = 0.08
	inner_inst.material_override = mat
	root.add_child(inner_inst)

	# Elemental flash light along the blade arc
	var flash := OmniLight3D.new()
	flash.light_color = Color(edge_col.r * 0.5 + 0.5, edge_col.g * 0.5 + 0.5, edge_col.b * 0.5 + 0.5)
	flash.light_energy = (3.0 if is_finisher else 1.8) if weapon_element in ["fire", "blood"] else (4.2 if is_finisher else 2.6)
	flash.omni_range = 6.5 if is_finisher else 4.8
	flash.position = Vector3(0.0, 0.1, 1.6)
	root.add_child(flash)

	spawn_spark_burst(parent, origin + Vector3(sin(yaw) * 1.4, 1.1, cos(yaw) * 1.4), core_col, 18 if is_finisher else 10)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.05, 1.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("opacity", v), 0.72 if weapon_element in ["fire", "blood"] else 0.9, 0.0, 0.28).set_delay(0.06)
	tw.tween_property(flash, "light_energy", 0.0, 0.26)
	tw.chain().tween_callback(root.queue_free)


static func spawn_whirlwind_vortex(parent: Node, follow_node: Node3D, radius: float, duration: float = 0.65) -> void:
	if not is_instance_valid(parent):
		return
	var root := Node3D.new()
	if is_instance_valid(follow_node):
		follow_node.add_child(root)
		root.position = Vector3(0.0, 0.95, 0.0)
	else:
		parent.add_child(root)

	# Two stacked swirling shader discs for 3D cyclone depth
	var mats: Array[ShaderMaterial] = []
	for layer_idx in range(2):
		var disc := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(radius * 2.15, radius * 2.15)
		disc.mesh = plane
		disc.position.y = -0.25 + float(layer_idx) * 0.48
		var mat := ShaderMaterial.new()
		mat.shader = WHIRLWIND_SHADER
		mat.set_shader_parameter("primary_color", Color(0.18, 0.72, 1.0, 1.0) if layer_idx == 0 else Color(0.45, 0.88, 1.0, 1.0))
		mat.set_shader_parameter("hot_color", Color(0.88, 0.98, 1.0, 1.0))
		mat.set_shader_parameter("spin_speed", 9.5 if layer_idx == 0 else -13.0)
		mat.set_shader_parameter("opacity", 0.95)
		disc.material_override = mat
		root.add_child(disc)
		mats.append(mat)

	# Outer electric shockwave ring
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.78
	torus.outer_radius = radius * 0.96
	ring.mesh = torus
	ring.scale = Vector3(0.25, 0.2, 0.25)
	var rmat := StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.35, 0.86, 1.0, 0.85)
	ring.material_override = rmat
	root.add_child(ring)

	var light := OmniLight3D.new()
	light.light_color = Color(0.32, 0.84, 1.0)
	light.light_energy = 5.0
	light.omni_range = radius * 2.2
	root.add_child(light)

	if is_instance_valid(follow_node):
		spawn_spark_burst(parent, follow_node.global_position + Vector3(0.0, 1.0, 0.0), Color(0.42, 0.9, 1.0), 28)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(1.15, 0.14, 1.15), duration * 0.65).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, duration)
	tw.tween_property(light, "light_energy", 0.0, duration)
	for m in mats:
		tw.tween_method(func(v: float): m.set_shader_parameter("opacity", v), 0.95, 0.0, duration * 0.45).set_delay(duration * 0.55)
	tw.chain().tween_callback(root.queue_free)


static func spawn_arcane_wave(parent: Node, origin: Vector3, yaw: float, wave_range: float) -> void:
	if not is_instance_valid(parent):
		return
	var entry: Dictionary = {}
	while not _wave_pool.is_empty():
		var cand: Variant = _wave_pool.pop_back()
		if cand is Dictionary and is_instance_valid(cand.get("root")):
			entry = cand
			break

	if entry.is_empty():
		if _cached_wave_mesh == null:
			_cached_wave_mesh = _build_arc_ribbon_mesh(0.6, 2.4, -70.0, 70.0, 24)
		var root := Node3D.new()
		var mesh_inst := MeshInstance3D.new()
		mesh_inst.mesh = _cached_wave_mesh
		var mat := ShaderMaterial.new()
		mat.shader = SWORD_TRAIL_SHADER
		mat.set_shader_parameter("core_color", Color(0.7, 0.98, 1.0, 1.0))
		mat.set_shader_parameter("edge_color", Color(0.08, 0.68, 1.0, 1.0))
		mesh_inst.material_override = mat
		root.add_child(mesh_inst)

		var light := OmniLight3D.new()
		light.light_color = Color(0.22, 0.88, 1.0)
		light.omni_range = 8.0
		root.add_child(light)

		parent.add_child(root)
		entry = {"root": root, "mesh": mesh_inst, "mat": mat, "light": light}
	else:
		var r_existing: Node3D = entry["root"]
		if r_existing.get_parent() != parent:
			if r_existing.get_parent():
				r_existing.get_parent().remove_child(r_existing)
			parent.add_child(r_existing)

	var root_n: Node3D = entry["root"]
	var mesh_n: MeshInstance3D = entry["mesh"]
	var mat_n: ShaderMaterial = entry["mat"]
	var light_n: OmniLight3D = entry["light"]

	root_n.visible = true
	root_n.global_position = origin + Vector3(0.0, 0.85, 0.0)
	root_n.rotation = Vector3(0.0, yaw, 0.0)
	mesh_n.scale = Vector3.ONE
	mat_n.set_shader_parameter("progress", 0.55)
	mat_n.set_shader_parameter("opacity", 1.0)
	light_n.light_energy = 4.8

	var fwd := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
	var tw := root_n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root_n, "global_position", origin + fwd * (wave_range * 0.85) + Vector3(0.0, 0.85, 0.0), 0.42).set_ease(Tween.EASE_OUT)
	tw.tween_property(mesh_n, "scale", Vector3(2.2, 1.0, 1.6), 0.42)
	tw.tween_method(func(v: float): mat_n.set_shader_parameter("opacity", v), 1.0, 0.0, 0.42)
	tw.tween_property(light_n, "light_energy", 0.0, 0.42)
	tw.chain().tween_callback(func():
		if is_instance_valid(root_n):
			root_n.visible = false
			if _wave_pool.size() < 12:
				_wave_pool.append(entry)
			else:
				root_n.queue_free()
	)


static func spawn_spark_burst(parent: Node, world_pos: Vector3, col: Color, count: int = 16) -> void:
	if not is_instance_valid(parent):
		return
	var entry: Dictionary = {}
	while not _spark_pool.is_empty():
		var cand: Variant = _spark_pool.pop_back()
		if cand is Dictionary and is_instance_valid(cand.get("p")):
			entry = cand
			break

	if entry.is_empty():
		var p := GPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = 24
		p.lifetime = 0.48
		p.emitting = false

		var pmat := ParticleProcessMaterial.new()
		pmat.direction = Vector3(0.0, 1.0, 0.0)
		pmat.spread = 180.0
		pmat.initial_velocity_min = 2.8
		pmat.initial_velocity_max = 6.5
		pmat.gravity = Vector3(0.0, -7.5, 0.0)
		pmat.scale_min = 0.6
		pmat.scale_max = 1.25
		p.process_material = pmat

		var q := QuadMesh.new()
		q.size = Vector2(0.24, 0.24)
		var m := ShaderMaterial.new()
		m.shader = SOFT_PARTICLE_SHADER
		m.set_shader_parameter("intensity", 3.2)
		q.material = m
		p.draw_pass_1 = q

		parent.add_child(p)
		entry = {"p": p, "pmat": pmat, "mat": m}
	else:
		var p_old: GPUParticles3D = entry["p"]
		if p_old.get_parent() != parent:
			if p_old.get_parent():
				p_old.get_parent().remove_child(p_old)
			parent.add_child(p_old)

	var p_node: GPUParticles3D = entry["p"]
	var pmat_n: ParticleProcessMaterial = entry["pmat"]
	var smat_n: ShaderMaterial = entry["mat"]

	pmat_n.color = col
	smat_n.set_shader_parameter("tint_color", col)
	p_node.amount_ratio = clampf((float(count) / 24.0) * vfx_quality_scale, 0.2, 1.0)
	p_node.global_position = world_pos
	p_node.visible = true
	p_node.restart()
	p_node.emitting = true

	var tw := p_node.create_tween()
	tw.tween_interval(0.68)
	tw.tween_callback(func():
		if is_instance_valid(p_node):
			p_node.emitting = false
			p_node.visible = false
			if _spark_pool.size() < 28:
				_spark_pool.append(entry)
			else:
				p_node.queue_free()
	)
