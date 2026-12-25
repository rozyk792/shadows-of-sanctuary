class_name MagicShrine
extends Node3D

@export_enum("fury", "healing") var shrine_kind: String = "fury"

var is_used: bool = false
var _crystal: Node3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("shrines")
	_build_shrine()


func _accent_color() -> Color:
	if shrine_kind == "healing":
		return Color(0.24, 0.96, 0.54)
	return Color(1.0, 0.36, 0.14)


func _build_shrine() -> void:
	var col := _accent_color()

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.24, 0.27, 0.34, 1.0)
	stone_mat.roughness = 0.72
	stone_mat.metallic = 0.2

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.84, 0.68, 0.3, 1.0)
	gold_mat.metallic = 0.8
	gold_mat.roughness = 0.28

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = col
	glow_mat.emission_enabled = true
	glow_mat.emission = col
	glow_mat.emission_energy_multiplier = 3.8

	# Stepped gothic stone pedestal
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.05
	bm.bottom_radius = 1.25
	bm.height = 0.32
	bm.radial_segments = 8
	base.mesh = bm
	base.position = Vector3(0.0, 0.16, 0.0)
	base.material_override = stone_mat
	add_child(base)

	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.42
	pm.bottom_radius = 0.56
	pm.height = 1.25
	pm.radial_segments = 8
	pillar.mesh = pm
	pillar.position = Vector3(0.0, 0.92, 0.0)
	pillar.material_override = stone_mat
	add_child(pillar)

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.64
	cm.bottom_radius = 0.46
	cm.height = 0.2
	cm.radial_segments = 8
	cap.mesh = cm
	cap.position = Vector3(0.0, 1.62, 0.0)
	cap.material_override = gold_mat
	add_child(cap)

	# Floating arcane crystal above altar
	_crystal = Node3D.new()
	_crystal.position = Vector3(0.0, 2.38, 0.0)
	add_child(_crystal)

	var top_c := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.01
	tc.bottom_radius = 0.28
	tc.height = 0.56
	tc.radial_segments = 6
	top_c.mesh = tc
	top_c.position = Vector3(0.0, 0.28, 0.0)
	top_c.material_override = glow_mat
	_crystal.add_child(top_c)

	var bot_c := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.28
	bc.bottom_radius = 0.01
	bc.height = 0.48
	bc.radial_segments = 6
	bot_c.mesh = bc
	bot_c.position = Vector3(0.0, -0.24, 0.0)
	bot_c.material_override = glow_mat
	_crystal.add_child(bot_c)

	# Ground activation aura ring
	_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.95
	tor.outer_radius = 2.15
	_ring.mesh = tor
	_ring.position = Vector3(0.0, 0.06, 0.0)
	_ring.scale = Vector3(1.0, 0.14, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.65)
	_ring.material_override = rmat
	add_child(_ring)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 2.3, 0.0)
	_light.light_color = col
	_light.light_energy = 3.6
	_light.omni_range = 8.5
	add_child(_light)

	_label = Label3D.new()
	_label.text = "KAPLICZKA UZDROWIENIA" if shrine_kind == "healing" else "KAPLICZKA FURII (+50%)"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 32
	_label.outline_size = 8
	_label.modulate = col
	_label.position = Vector3(0.0, 3.35, 0.0)
	add_child(_label)


func _process(dt: float) -> void:
	_time += dt
	if not is_used:
		if _crystal:
			_crystal.position.y = 2.38 + sin(_time * 2.8) * 0.14
			_crystal.rotate_y(dt * 1.9)
		if _ring:
			var s := 0.96 + sin(_time * 3.4) * 0.04
			_ring.scale = Vector3(s, 0.14, s)

		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var p: Node3D = players[0]
			if is_instance_valid(p) and not p.get("is_dead"):
				var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
				if d <= 2.35:
					_activate(p)


func _activate(player: Node3D) -> void:
	is_used = true
	var col := _accent_color()

	if shrine_kind == "healing":
		GameStateManager.restore_full_vitals()
		CombatSystem.emit_floating_notice(player.global_position + Vector3(0.0, 2.7, 0.0), "KAPLICZKA: PEŁNE UZDROWIENIE!", col)
	else:
		if player.has_method("activate_fury_shrine"):
			player.call("activate_fury_shrine", 20.0)
		CombatSystem.emit_floating_notice(player.global_position + Vector3(0.0, 2.7, 0.0), "FURIA! +50% OBR i SZYBKOŚĆ (20s)", col)

	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 1.9, 0.0), col, 32)
	if _crystal:
		_crystal.visible = false
	if _ring:
		_ring.visible = false
	if _light:
		_light.light_energy = 0.5
	if _label:
		_label.text = "KAPLICZKA WYKORZYSTANA"
		_label.modulate = Color(0.55, 0.6, 0.68, 0.7)
