class_name PortalKeystone
extends Node3D

@export_enum("blood", "shadow", "astral") var keystone_id: String = "blood"

var is_collected: bool = false
var _crystal: Node3D
var _orbit_ring: MeshInstance3D
var _light: OmniLight3D
var _time: float = 0.0


func _ready() -> void:
	if GameStateManager.has_keystone(keystone_id):
		queue_free()
		return
	add_to_group("keystones")
	_build_visuals()


func _build_visuals() -> void:
	var info := GameStateManager.get_keystone_info(keystone_id)
	var col: Color = info.get("color", Color(0.3, 0.85, 1.0))
	var kname: String = str(info.get("name", "Kamień Portalu"))

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.16, 0.18, 0.24)
	stone_mat.roughness = 0.65
	stone_mat.metallic = 0.35

	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = col
	crystal_mat.metallic = 0.3
	crystal_mat.roughness = 0.12
	crystal_mat.emission_enabled = true
	crystal_mat.emission = col
	crystal_mat.emission_energy_multiplier = 4.2

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.95, 0.78, 0.32)
	gold_mat.metallic = 0.88
	gold_mat.roughness = 0.24
	gold_mat.emission_enabled = true
	gold_mat.emission = col
	gold_mat.emission_energy_multiplier = 0.85

	# Carved stone relic plinth
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.56
	pm.bottom_radius = 0.72
	pm.height = 0.34
	pm.radial_segments = 8
	plinth.mesh = pm
	plinth.position = Vector3(0.0, 0.17, 0.0)
	plinth.material_override = stone_mat
	add_child(plinth)

	# Floating faceted Keystone Relic
	_crystal = Node3D.new()
	_crystal.position = Vector3(0.0, 1.25, 0.0)
	add_child(_crystal)

	var top_half := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.015
	tc.bottom_radius = 0.36
	tc.height = 0.72
	tc.radial_segments = 6
	top_half.mesh = tc
	top_half.position = Vector3(0.0, 0.36, 0.0)
	top_half.material_override = crystal_mat
	_crystal.add_child(top_half)

	var bot_half := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.36
	bc.bottom_radius = 0.015
	bc.height = 0.54
	bc.radial_segments = 6
	bot_half.mesh = bc
	bot_half.position = Vector3(0.0, -0.27, 0.0)
	bot_half.material_override = crystal_mat
	_crystal.add_child(bot_half)

	# Orbiting golden rune ring
	_orbit_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.56
	tor.outer_radius = 0.64
	_orbit_ring.mesh = tor
	_orbit_ring.position = Vector3(0.0, 1.25, 0.0)
	_orbit_ring.rotation_degrees = Vector3(68.0, 0.0, 22.0)
	_orbit_ring.material_override = gold_mat
	add_child(_orbit_ring)

	# Towering vertical Pillar of Light (9.5m beacon!)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.albedo_color = Color(col.r, col.g, col.b, 0.44)

	var outer_beam := MeshInstance3D.new()
	var obm := CylinderMesh.new()
	obm.top_radius = 0.14
	obm.bottom_radius = 0.58
	obm.height = 9.5
	outer_beam.mesh = obm
	outer_beam.position = Vector3(0.0, 4.75, 0.0)
	outer_beam.material_override = beam_mat
	add_child(outer_beam)

	var inner_beam := MeshInstance3D.new()
	var ibm := CylinderMesh.new()
	ibm.top_radius = 0.05
	ibm.bottom_radius = 0.22
	ibm.height = 9.0
	inner_beam.mesh = ibm
	inner_beam.position = Vector3(0.0, 4.5, 0.0)
	var ibmat := beam_mat.duplicate() as StandardMaterial3D
	ibmat.albedo_color = Color(minf(1.0, col.r + 0.35), minf(1.0, col.g + 0.35), minf(1.0, col.b + 0.35), 0.76)
	inner_beam.material_override = ibmat
	add_child(inner_beam)

	# Ground halo ring
	var halo := MeshInstance3D.new()
	var htor := TorusMesh.new()
	htor.inner_radius = 0.95
	htor.outer_radius = 1.25
	halo.mesh = htor
	halo.position = Vector3(0.0, 0.08, 0.0)
	halo.scale = Vector3(1.0, 0.14, 1.0)
	halo.material_override = beam_mat
	add_child(halo)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.6, 0.0)
	_light.light_color = col
	_light.light_energy = 4.2
	_light.omni_range = 9.5
	add_child(_light)

	# Floating bold artifact name
	var lbl := Label3D.new()
	lbl.text = "✦ %s ✦" % kname.to_upper()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 38
	lbl.outline_size = 9
	lbl.modulate = col
	lbl.position = Vector3(0.0, 2.75, 0.0)
	add_child(lbl)


func _process(dt: float) -> void:
	if is_collected:
		return
	_time += dt
	if _crystal:
		_crystal.position.y = 1.25 + sin(_time * 3.0) * 0.16
		_crystal.rotate_y(dt * 2.1)
	if _orbit_ring:
		_orbit_ring.rotate_y(-dt * 1.8)
		_orbit_ring.rotate_z(dt * 1.1)
	if _light:
		_light.light_energy = 3.8 + sin(_time * 4.2) * 0.65

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node3D = players[0]
	if is_instance_valid(p) and not p.get("is_dead"):
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d <= 2.45:
			_collect(p)


func _collect(player: Node3D) -> void:
	is_collected = true
	remove_from_group("keystones")

	var info := GameStateManager.get_keystone_info(keystone_id)
	var col: Color = info.get("color", Color(0.35, 0.9, 1.0))
	var kname: String = str(info.get("name", "Kamień Portalu"))

	GameStateManager.collect_keystone(keystone_id)
	var count := GameStateManager.get_collected_keystone_count()

	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 1.4, 0.0), col, 42)
	CombatSystem.emit_floating_notice(
		player.global_position + Vector3(0.0, 2.9, 0.0),
		"ZEBRANO: %s (%d/3)!" % [kname.to_upper(), count],
		col
	)
	_play_chime_sfx(get_parent())

	for cam in get_tree().get_nodes_in_group("isometric_camera"):
		if cam.has_method("add_shake"):
			cam.call("add_shake", 0.22, 0.3)

	queue_free()


static func _play_chime_sfx(host: Node) -> void:
	if host == null:
		return
	var sr := 22050
	var dur := 0.55
	var samples := int(sr * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(sr)
		var env := exp(-t * 5.2) * minf(1.0, t * 50.0)
		var wave := sin(TAU * 523.25 * t) * 0.45 + sin(TAU * 659.25 * t) * 0.3 + sin(TAU * 1046.5 * t) * 0.25
		var s := clampi(int(wave * env * 22000.0), -32767, 32767)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.data = data

	var ap := AudioStreamPlayer.new()
	ap.stream = wav
	ap.volume_db = -6.0
	host.add_child(ap)
	ap.finished.connect(ap.queue_free)
	ap.play()
