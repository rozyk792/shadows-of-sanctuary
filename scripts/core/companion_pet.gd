class_name CompanionPet
extends Node3D

@export var player_path: NodePath = NodePath("../Player_Warrior")
@export var hover_height: float = 1.85
@export var follow_speed: float = 7.5
@export var swoop_speed: float = 14.5

var _player: Node3D
var _target_loot: LootPickup
var _body_pivot: Node3D
var _wing_left: Node3D
var _wing_right: Node3D
var _halo: MeshInstance3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("companion")
	_player = get_node_or_null(player_path)
	_build_spectral_raven_visuals()
	_refresh_visibility()
	GameStateManager.subscribe_state(_refresh_visibility)


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(_refresh_visibility)


func _refresh_visibility() -> void:
	var comp := GameStateManager.get_companion_data()
	visible = bool(comp.get("active", true))


func _build_spectral_raven_visuals() -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	var dark_plumage := StandardMaterial3D.new()
	dark_plumage.albedo_color = Color(0.12, 0.16, 0.28, 1.0)
	dark_plumage.metallic = 0.45
	dark_plumage.roughness = 0.28
	dark_plumage.emission_enabled = true
	dark_plumage.emission = Color(0.14, 0.48, 0.85, 1.0)
	dark_plumage.emission_energy_multiplier = 0.85

	var arcane_wing_mat := StandardMaterial3D.new()
	arcane_wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arcane_wing_mat.albedo_color = Color(0.26, 0.78, 1.0, 0.78)
	arcane_wing_mat.emission_enabled = true
	arcane_wing_mat.emission = Color(0.32, 0.84, 1.0, 1.0)
	arcane_wing_mat.emission_energy_multiplier = 2.4
	arcane_wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.85, 0.98, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.55, 0.95, 1.0)
	eye_mat.emission_energy_multiplier = 4.2

	# Torso
	var torso := MeshInstance3D.new()
	var tm := SphereMesh.new()
	tm.radius = 0.22
	tm.height = 0.52
	torso.mesh = tm
	torso.scale = Vector3(0.85, 0.78, 1.35)
	torso.material_override = dark_plumage
	_body_pivot.add_child(torso)

	# Head
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.14
	hm.height = 0.28
	head.mesh = hm
	head.position = Vector3(0.0, 0.1, 0.3)
	head.material_override = dark_plumage
	_body_pivot.add_child(head)

	# Sharp metallic beak
	var beak := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.008
	bm.bottom_radius = 0.055
	bm.height = 0.22
	bm.radial_segments = 6
	beak.mesh = bm
	beak.position = Vector3(0.0, 0.08, 0.48)
	beak.rotation_degrees = Vector3(92.0, 0.0, 0.0)
	beak.material_override = eye_mat
	_body_pivot.add_child(beak)

	# Glowing spectral eyes
	var em := SphereMesh.new()
	em.radius = 0.028
	em.height = 0.056
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.mesh = em
		eye.position = Vector3(side * 0.075, 0.13, 0.39)
		eye.material_override = eye_mat
		_body_pivot.add_child(eye)

	# Spectral tail plume
	var tail := MeshInstance3D.new()
	var tail_m := PrismMesh.new()
	tail_m.size = Vector3(0.28, 0.42, 0.05)
	tail.mesh = tail_m
	tail.position = Vector3(0.0, -0.02, -0.44)
	tail.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	tail.material_override = arcane_wing_mat
	_body_pivot.add_child(tail)

	# Articulated Left & Right Spectral Wings
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.68, 0.03, 0.34)

	_wing_left = Node3D.new()
	_wing_left.position = Vector3(0.14, 0.06, 0.04)
	_body_pivot.add_child(_wing_left)
	var wl_mesh := MeshInstance3D.new()
	wl_mesh.mesh = wing_mesh
	wl_mesh.position = Vector3(0.34, 0.0, -0.04)
	wl_mesh.material_override = arcane_wing_mat
	_wing_left.add_child(wl_mesh)

	_wing_right = Node3D.new()
	_wing_right.position = Vector3(-0.14, 0.06, 0.04)
	_body_pivot.add_child(_wing_right)
	var wr_mesh := MeshInstance3D.new()
	wr_mesh.mesh = wing_mesh
	wr_mesh.position = Vector3(-0.34, 0.0, -0.04)
	wr_mesh.material_override = arcane_wing_mat
	_wing_right.add_child(wr_mesh)

	# Arcane floating halo ring
	_halo = MeshInstance3D.new()
	var htor := TorusMesh.new()
	htor.inner_radius = 0.24
	htor.outer_radius = 0.28
	_halo.mesh = htor
	_halo.position = Vector3(0.0, -0.22, 0.0)
	_halo.material_override = arcane_wing_mat
	_body_pivot.add_child(_halo)

	# Soft cyan companion glow
	var light := OmniLight3D.new()
	light.light_color = Color(0.32, 0.84, 1.0)
	light.light_energy = 1.8
	light.omni_range = 4.6
	_body_pivot.add_child(light)

	# Ethereal wisp particles trailing behind the Spirit Raven
	var trail := GPUParticles3D.new()
	trail.amount = 18
	trail.lifetime = 0.75
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.18
	pmat.direction = Vector3(0.0, 0.3, -1.0)
	pmat.spread = 35.0
	pmat.gravity = Vector3(0.0, 0.2, 0.0)
	pmat.initial_velocity_min = 0.2
	pmat.initial_velocity_max = 0.7
	pmat.scale_min = 0.05
	pmat.scale_max = 0.12
	pmat.color = Color(0.45, 0.9, 1.0, 0.85)
	trail.process_material = pmat

	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var smat := ShaderMaterial.new()
	var s_shader: Variant = load("res://shaders/soft_particle.gdshader")
	if s_shader is Shader:
		smat.shader = s_shader
		smat.set_shader_parameter("tint_color", Color(0.42, 0.88, 1.0, 0.9))
		smat.set_shader_parameter("intensity", 2.2)
		q.material = smat
	trail.draw_pass_1 = q
	_body_pivot.add_child(trail)


func _find_player() -> Node3D:
	if is_instance_valid(_player):
		return _player
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0]
		return _player
	return null


func _find_nearest_loot(player_pos: Vector3, max_radius: float) -> LootPickup:
	var best: LootPickup = null
	var best_dist := max_radius
	for node in get_tree().get_nodes_in_group("loot"):
		if not (node is LootPickup) or not is_instance_valid(node):
			continue
		var lp: LootPickup = node as LootPickup
		if not lp.is_ready_for_pet():
			continue
		var d := Vector2(lp.global_position.x - player_pos.x, lp.global_position.z - player_pos.z).length()
		if d <= best_dist:
			best_dist = d
			best = lp
	return best


func _process(dt: float) -> void:
	if not visible:
		return
	_time += dt

	# Animate spectral wingbeats & halo
	var flap_rate := 12.0 if is_instance_valid(_target_loot) else 7.2
	var flap := sin(_time * flap_rate) * 34.0
	if _wing_left:
		_wing_left.rotation_degrees.z = flap
	if _wing_right:
		_wing_right.rotation_degrees.z = -flap
	if _halo:
		_halo.rotate_y(dt * 2.2)

	var p := _find_player()
	if p == null or p.get("is_dead"):
		return

	var pickup_radius := GameStateManager.get_companion_radius()
	if not is_instance_valid(_target_loot) or not _target_loot.is_ready_for_pet():
		_target_loot = _find_nearest_loot(p.global_position, pickup_radius)

	var desired_pos: Vector3
	var speed := follow_speed

	if is_instance_valid(_target_loot):
		# Swoop swiftly down to collect gold or runestone
		desired_pos = _target_loot.global_position + Vector3(0.0, 0.72, 0.0)
		speed = swoop_speed
		var dist_to_loot := global_position.distance_to(desired_pos)
		if dist_to_loot <= 0.95:
			_target_loot.collect_by_companion(p.global_position, GameStateManager.get_companion_gold_bonus())
			_target_loot = null
	else:
		# Gracefully hover & orbit near the hero's shoulder
		var orbit_ang := _time * 0.85
		var side_offset := Vector3(cos(orbit_ang) * 1.45, hover_height + sin(_time * 3.1) * 0.18, sin(orbit_ang) * 1.45)
		desired_pos = p.global_position + side_offset

	var move_vec := desired_pos - global_position
	var step := move_vec * clampf(dt * speed * 0.75, 0.0, 1.0)
	if step.length() > speed * dt:
		step = step.normalized() * (speed * dt)
	global_position += step

	var flat_dir := Vector2(move_vec.x, move_vec.z)
	if flat_dir.length() > 0.08:
		var target_yaw := atan2(move_vec.x, move_vec.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(dt * 11.0, 0.0, 1.0))
		if _body_pivot:
			_body_pivot.rotation_degrees.x = clampf(move_vec.length() * 4.5, 0.0, 22.0)
	elif _body_pivot:
		_body_pivot.rotation_degrees.x = lerpf(_body_pivot.rotation_degrees.x, 0.0, clampf(dt * 6.0, 0.0, 1.0))
