class_name WorldRiftPortal
extends Node3D

signal rift_activated
signal rift_entered
signal missing_keystones_triggered(missing_count: int)

const ARCH_SCENE := preload("res://art/props/gothic_portal_arch/3d_3645a0dd12a44d3eb32e645f_1794612632862.glb")
const PORTAL_SHADER := preload("res://shaders/gothic_portal.gdshader")
const SOFT_SHADER := preload("res://shaders/soft_particle.gdshader")

var is_rift_open: bool = false
var _modal_open: bool = false
var _reenter_cooldown: float = 0.0
var _missing_prompt_cooldown: float = 0.0
var _time: float = 0.0

var _vortex_mesh: MeshInstance3D
var _vortex_mat: ShaderMaterial
var _rift_sparks: GPUParticles3D
var _rift_light: OmniLight3D
var _status_label: Label3D
var _obelisks: Dictionary = {} # keystone_id -> Dictionary(crystal, beam, light, mat, label)


func _ready() -> void:
	add_to_group("world_rift_portal")
	_build_monument()
	GameStateManager.subscribe_state(_sync_obelisk_sockets)
	_sync_obelisk_sockets()


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(_sync_obelisk_sockets)


func _build_monument() -> void:
	var biome := GameStateManager.get_biome_info()
	var p_col: Color = biome.get("portalColor", Color(0.18, 0.68, 1.0))
	var p_hot: Color = biome.get("portalHot", Color(0.78, 0.96, 1.0))

	# 1. Monumental Gothic Stone Portal Archway
	var arch := ARCH_SCENE.instantiate()
	if arch is Node3D:
		(arch as Node3D).scale = Vector3(3.2, 3.2, 2.5)
		(arch as Node3D).position = Vector3(0.0, 2.95, 1.2)
		add_child(arch)

	# 2. Swirling Interdimensional Vortex inside the Arch (initially EXTINGUISHED until 3/3 Keystones!)
	_vortex_mesh = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.45, 4.75)
	_vortex_mesh.mesh = qm
	_vortex_mesh.position = Vector3(0.0, 2.45, 1.12)
	_vortex_mat = ShaderMaterial.new()
	_vortex_mat.shader = PORTAL_SHADER
	_vortex_mat.set_shader_parameter("void_color", Color(p_col.r * 0.12, p_col.g * 0.12, p_col.b * 0.14, 1.0))
	_vortex_mat.set_shader_parameter("primary_color", p_col)
	_vortex_mat.set_shader_parameter("hot_color", p_hot)
	_vortex_mat.set_shader_parameter("spin_speed", 3.1)
	_vortex_mat.set_shader_parameter("opacity", 0.96)
	_vortex_mesh.material_override = _vortex_mat
	_vortex_mesh.visible = false
	add_child(_vortex_mesh)

	# 3. Rift Energy Sparks (active once opened)
	_rift_sparks = GPUParticles3D.new()
	_rift_sparks.position = Vector3(0.0, 2.2, 0.6)
	_rift_sparks.amount = 44
	_rift_sparks.lifetime = 2.0
	_rift_sparks.emitting = false
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(1.5, 2.1, 0.45)
	pmat.direction = Vector3(0.0, 1.0, -0.4)
	pmat.spread = 38.0
	pmat.gravity = Vector3(0.0, 0.4, 0.0)
	pmat.initial_velocity_min = 0.4
	pmat.initial_velocity_max = 1.2
	pmat.scale_min = 0.05
	pmat.scale_max = 0.12
	pmat.color = p_hot
	_rift_sparks.process_material = pmat

	var sq := QuadMesh.new()
	sq.size = Vector2(0.18, 0.18)
	var smat := ShaderMaterial.new()
	smat.shader = SOFT_SHADER
	smat.set_shader_parameter("tint_color", p_hot)
	smat.set_shader_parameter("intensity", 2.4)
	sq.material = smat
	_rift_sparks.draw_pass_1 = sq
	add_child(_rift_sparks)

	# 4. Central Rift OmniLight
	_rift_light = OmniLight3D.new()
	_rift_light.position = Vector3(0.0, 2.5, 0.1)
	_rift_light.light_color = p_col
	_rift_light.light_energy = 0.6
	_rift_light.omni_range = 15.0
	add_child(_rift_light)

	# 5. Three Stone Obelisk Sockets flanking the Portal Arch!
	var obelisk_defs := [
		{"id": "blood", "pos": Vector3(-3.8, 0.0, -1.6), "height": 2.6},
		{"id": "shadow", "pos": Vector3(0.0, 0.0, 3.6), "height": 4.4},
		{"id": "astral", "pos": Vector3(3.8, 0.0, -1.6), "height": 2.6},
	]
	for od in obelisk_defs:
		_build_socket_obelisk(str(od["id"]), od["pos"], float(od["height"]))

	# 6. Status Label floating above the Portal Crown
	_status_label = Label3D.new()
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.font_size = 40
	_status_label.outline_size = 9
	_status_label.position = Vector3(0.0, 5.75, 0.8)
	add_child(_status_label)


func _build_socket_obelisk(kid: String, pos: Vector3, height: float) -> void:
	var info := GameStateManager.get_keystone_info(kid)
	var col: Color = info.get("color", Color(0.4, 0.85, 1.0))

	var ob_root := Node3D.new()
	ob_root.position = pos
	add_child(ob_root)

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.18, 0.21, 0.27)
	stone_mat.roughness = 0.78
	stone_mat.metallic = 0.22

	# Tapered gothic stone obelisk column
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.34
	sm.bottom_radius = 0.64
	sm.height = height
	sm.radial_segments = 6
	shaft.mesh = sm
	shaft.position = Vector3(0.0, height * 0.5, 0.0)
	shaft.material_override = stone_mat
	ob_root.add_child(shaft)

	# Socket crystal at obelisk crown
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.22, 0.25, 0.3)
	crystal_mat.roughness = 0.3
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.05, 0.06, 0.08)
	crystal_mat.emission_energy_multiplier = 0.2

	var crystal := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.26
	cm.height = 0.82
	cm.radial_segments = 6
	crystal.mesh = cm
	crystal.position = Vector3(0.0, height + 0.52, 0.0)
	crystal.material_override = crystal_mat
	ob_root.add_child(crystal)

	# Energy tether beam shooting from lit obelisk into the Portal Arch core!
	var beam_start := pos + Vector3(0.0, height + 0.52, 0.0)
	var beam_end := Vector3(0.0, 2.7, 1.1)
	var beam_vec := beam_end - beam_start
	var beam_len := beam_vec.length()

	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.065
	bm.bottom_radius = 0.065
	bm.height = beam_len
	beam.mesh = bm
	beam.position = beam_start.lerp(beam_end, 0.5)
	var bmat := StandardMaterial3D.new()
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(col.r, col.g, col.b, 0.8)
	beam.material_override = bmat
	beam.visible = false
	add_child(beam)
	var dir_n := (beam_end - beam_start).normalized()
	var up_ref := Vector3.FORWARD if absf(dir_n.y) > 0.95 else Vector3.UP
	beam.basis = Basis.looking_at(dir_n, up_ref) * Basis(Vector3.RIGHT, PI * 0.5)

	var olight := OmniLight3D.new()
	olight.position = Vector3(0.0, height + 0.6, 0.0)
	olight.light_color = col
	olight.light_energy = 0.0
	olight.omni_range = 6.5
	ob_root.add_child(olight)

	var olbl := Label3D.new()
	olbl.text = str(info.get("name", kid)).to_upper()
	olbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	olbl.font_size = 24
	olbl.outline_size = 6
	olbl.modulate = Color(0.5, 0.54, 0.62)
	olbl.position = Vector3(0.0, height + 1.25, 0.0)
	ob_root.add_child(olbl)

	_obelisks[kid] = {
		"crystal": crystal,
		"mat": crystal_mat,
		"beam": beam,
		"light": olight,
		"label": olbl,
		"color": col,
		"base_y": height + 0.52,
	}


func _sync_obelisk_sockets() -> void:
	var lit_count := 0
	for kid in GameStateManager.KEYSTONE_ORDER:
		if not _obelisks.has(kid):
			continue
		var ob: Dictionary = _obelisks[kid]
		var lit := GameStateManager.has_keystone(kid)
		var col: Color = ob["color"]
		var mat: StandardMaterial3D = ob["mat"]
		var beam: MeshInstance3D = ob["beam"]
		var olight: OmniLight3D = ob["light"]
		var olbl: Label3D = ob["label"]

		if lit:
			lit_count += 1
			mat.albedo_color = col
			mat.emission = col
			mat.emission_energy_multiplier = 4.2
			beam.visible = true
			olight.light_energy = 3.2
			olbl.modulate = col
		else:
			mat.albedo_color = Color(0.22, 0.25, 0.3)
			mat.emission = Color(0.05, 0.06, 0.08)
			mat.emission_energy_multiplier = 0.2
			beam.visible = false
			olight.light_energy = 0.0
			olbl.modulate = Color(0.5, 0.54, 0.62)

	if _status_label:
		if is_rift_open:
			var biome := GameStateManager.get_biome_info()
			_status_label.text = "%s AKTYWNY — WEJDŹ!" % str(biome.get("portalName", "PORTAL")).to_upper()
			_status_label.modulate = biome.get("portalHot", Color(0.75, 0.96, 1.0))
		elif lit_count >= 3:
			_status_label.text = "3/3 KAMIENI — PODEJDŹ, ABY OTWORZYĆ PORTAL!"
			_status_label.modulate = Color(1.0, 0.88, 0.38)
		else:
			_status_label.text = "PORTAL MIĘDZYŚWIATOWY (%d/3 KAMIENI)" % lit_count
			_status_label.modulate = Color(0.72, 0.78, 0.88)


func activate_rift() -> void:
	if is_rift_open:
		return
	is_rift_open = true
	_modal_open = false
	_reenter_cooldown = 1.25

	var biome := GameStateManager.get_biome_info()
	var p_col: Color = biome.get("portalColor", Color(0.2, 0.72, 1.0))

	if _vortex_mesh:
		_vortex_mesh.visible = true
		_vortex_mesh.scale = Vector3(0.05, 0.05, 1.0)
		var tw := create_tween()
		tw.tween_property(_vortex_mesh, "scale", Vector3.ONE, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if _rift_sparks:
		_rift_sparks.emitting = true
	if _rift_light:
		_rift_light.light_energy = 6.2

	# Runic bursts from all 3 obelisks + arch center!
	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 2.6, 0.6), p_col, 55)
	for kid in _obelisks.keys():
		var ob: Dictionary = _obelisks[kid]
		var crys: Node3D = ob["crystal"]
		CombatVFX.spawn_spark_burst(get_parent(), crys.global_position, ob["color"], 24)

	# Camera Shake!
	for cam in get_tree().get_nodes_in_group("isometric_camera"):
		if cam.has_method("add_shake"):
			cam.call("add_shake", 0.65, 0.95)

	# Dimensional Rift Opening Sound!
	_play_rift_open_sfx()

	CombatSystem.emit_floating_notice(
		global_position + Vector3(0.0, 4.2, 0.0),
		"SZCZELINA MIĘDZYŚWIATOWA OTWARTA!",
		biome.get("portalHot", Color(0.8, 0.96, 1.0))
	)
	_sync_obelisk_sockets()
	rift_activated.emit()


func dismiss_modal() -> void:
	_modal_open = false
	_reenter_cooldown = 2.4


func _play_rift_open_sfx() -> void:
	var sr := 22050
	var dur := 1.15
	var samples := int(sr * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(sr)
		var env := minf(1.0, t * 8.0) * exp(-t * 2.1)
		var sub := sin(TAU * (62.0 + t * 48.0) * t) * 0.55
		var shimmer := sin(TAU * (240.0 + t * 380.0) * t) * 0.25 + sin(TAU * 480.0 * t) * 0.15
		var s := clampi(int((sub + shimmer) * env * 25000.0), -32767, 32767)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.data = data

	var ap := AudioStreamPlayer.new()
	ap.stream = wav
	ap.volume_db = -4.0
	add_child(ap)
	ap.finished.connect(ap.queue_free)
	ap.play()


func _process(dt: float) -> void:
	_time += dt
	if _reenter_cooldown > 0.0:
		_reenter_cooldown -= dt
	if _missing_prompt_cooldown > 0.0:
		_missing_prompt_cooldown -= dt

	# Animate lit obelisk crystals
	for kid in _obelisks.keys():
		var ob: Dictionary = _obelisks[kid]
		var crys: Node3D = ob["crystal"]
		if GameStateManager.has_keystone(str(kid)):
			crys.rotate_y(dt * 2.0)
			crys.position.y = float(ob["base_y"]) + sin(_time * 3.2) * 0.1

	if is_rift_open and _rift_light:
		_rift_light.light_energy = 5.6 + sin(_time * 4.5) * 0.9

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node3D = players[0]
	if not is_instance_valid(p) or p.get("is_dead"):
		return

	var dist := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	var key_count := GameStateManager.get_collected_keystone_count()

	if not is_rift_open:
		if key_count >= 3 and dist <= 9.5:
			activate_rift()
		elif key_count < 3 and dist <= 4.4 and _missing_prompt_cooldown <= 0.0:
			var missing := 3 - key_count
			_missing_prompt_cooldown = 2.6
			CombatSystem.emit_floating_notice(
				global_position + Vector3(0.0, 3.8, 0.0),
				"Wymagane 3 Kamienie Portalu (brakuje %d)" % missing,
				Color(1.0, 0.54, 0.36)
			)
			missing_keystones_triggered.emit(missing)
	else:
		if not _modal_open and _reenter_cooldown <= 0.0 and dist <= 2.9:
			_modal_open = true
			rift_entered.emit()
