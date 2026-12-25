class_name TreasureChest
extends Node3D

@export_enum("rare", "epic") var min_rarity: String = "rare"
@export var contains_keystone_id: String = ""

const KEYSTONE_SCENE := preload("res://prefabs/portal_keystone.tscn")

var is_opened: bool = false
var _lid_pivot: Node3D
var _light: OmniLight3D
var _label: Label3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("chests")
	if contains_keystone_id != "":
		add_to_group("keystone_sources")
	_build_chest()


func _build_chest() -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.24, 0.14, 0.08, 1.0)
	wood_mat.roughness = 0.78

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.2, 0.22, 0.27, 1.0)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.34

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.8, 0.26, 1.0)
	gold_mat.metallic = 0.92
	gold_mat.roughness = 0.22
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.72, 0.16)
	gold_mat.emission_energy_multiplier = 1.4

	# Chest base box
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.35, 0.62, 0.86)
	base.mesh = bm
	base.position = Vector3(0.0, 0.31, 0.0)
	base.material_override = wood_mat
	add_child(base)

	# Forged iron corner bands
	for bx in [-0.58, 0.0, 0.58]:
		var band := MeshInstance3D.new()
		var band_m := BoxMesh.new()
		band_m.size = Vector3(0.11, 0.65, 0.9)
		band.mesh = band_m
		band.position = Vector3(bx, 0.32, 0.0)
		band.material_override = iron_mat
		add_child(band)

	# Golden front clasp lock
	var lock := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.2, 0.22, 0.1)
	lock.mesh = lm
	lock.position = Vector3(0.0, 0.56, 0.44)
	lock.material_override = gold_mat
	add_child(lock)

	# Hinged vaulted lid
	_lid_pivot = Node3D.new()
	_lid_pivot.position = Vector3(0.0, 0.62, -0.42)
	add_child(_lid_pivot)

	var lid := MeshInstance3D.new()
	var lid_m := BoxMesh.new()
	lid_m.size = Vector3(1.38, 0.28, 0.88)
	lid.mesh = lid_m
	lid.position = Vector3(0.0, 0.14, 0.42)
	lid.material_override = wood_mat
	_lid_pivot.add_child(lid)

	for lx in [-0.58, 0.58]:
		var lband := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		lbm.size = Vector3(0.12, 0.31, 0.91)
		lband.mesh = lbm
		lband.position = Vector3(lx, 0.14, 0.42)
		lband.material_override = gold_mat
		_lid_pivot.add_child(lband)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.15, 0.1)
	var has_k := (contains_keystone_id != "")
	var kcol: Color = Color(1.0, 0.82, 0.28)
	if has_k:
		kcol = GameStateManager.get_keystone_info(contains_keystone_id).get("color", Color(0.72, 0.36, 1.0))
	_light.light_color = kcol
	_light.light_energy = 3.2 if has_k else 2.6
	_light.omni_range = 7.5 if has_k else 6.2
	add_child(_light)

	_label = Label3D.new()
	_label.text = "GROBOWIEC CIENIA (KLUCZ)" if has_k else "SKRZYNIA SKARBÓW"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 32 if has_k else 30
	_label.outline_size = 8
	_label.modulate = kcol
	_label.position = Vector3(0.0, 2.05, 0.0)
	add_child(_label)


func _process(dt: float) -> void:
	if is_opened:
		return
	_time += dt
	if _light:
		_light.light_energy = 2.3 + sin(_time * 3.8) * 0.45

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node3D = players[0]
	if is_instance_valid(p) and not p.get("is_dead"):
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d <= 2.45:
			_open_chest()


func _open_chest() -> void:
	is_opened = true
	if is_in_group("keystone_sources"):
		remove_from_group("keystone_sources")
	if _lid_pivot:
		var tw := create_tween()
		tw.tween_property(_lid_pivot, "rotation_degrees:x", -105.0, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.84, 0.26), 34)
	CombatSystem.emit_floating_notice(global_position + Vector3(0.0, 2.2, 0.0), "OTWARTO SKRZYNIĘ SKARBÓW!", Color(1.0, 0.88, 0.32))

	# If this ancient tomb chest holds a Portal Keystone, spawn the physical glowing artifact!
	if contains_keystone_id != "" and not GameStateManager.has_keystone(contains_keystone_id):
		var ks := KEYSTONE_SCENE.instantiate()
		ks.set("keystone_id", contains_keystone_id)
		ks.position = global_position + Vector3(1.6, 0.0, 0.6)
		get_parent().add_child(ks)
		var kinfo := GameStateManager.get_keystone_info(contains_keystone_id)
		CombatSystem.emit_floating_notice(global_position + Vector3(0.0, 2.85, 0.0), "ODKRYTO: %s!" % str(kinfo.get("name", "KAMIEŃ")).to_upper(), kinfo.get("color", Color(0.72, 0.36, 1.0)))

	# Guaranteed Rare or Epic (with chance for Legendary!) gear + gold pouch
	var roll_rar := "epic" if (min_rarity == "epic" or randf() < 0.5) else "rare"
	var item := GameStateManager.roll_random_gear_drop(2, roll_rar)
	var gold := randi_range(160, 320)
	CombatSystem.emit_loot_drop(global_position + Vector3(0.0, 0.3, 0.6), gold, item)

	if _light:
		_light.light_energy = 0.6
	if _label:
		_label.text = "OTWARTA"
		_label.modulate = Color(0.58, 0.62, 0.68, 0.7)
