class_name DestructibleProp
extends StaticBody3D

@export_enum("barrel", "urn") var prop_kind: String = "barrel"

var is_broken: bool = false
var _visual: Node3D


func _ready() -> void:
	add_to_group("destructibles")
	_build_visual()


func _build_visual() -> void:
	for ch in get_children():
		if ch.name == "Visual":
			ch.queue_free()
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	if prop_kind == "urn":
		_build_stone_urn()
	else:
		_build_wooden_barrel()


func _build_wooden_barrel() -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.32, 0.2, 0.11, 1.0)
	wood_mat.roughness = 0.85

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.18, 0.2, 0.24, 1.0)
	iron_mat.metallic = 0.78
	iron_mat.roughness = 0.38

	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.36
	cyl.bottom_radius = 0.38
	cyl.height = 0.96
	cyl.radial_segments = 12
	body.mesh = cyl
	body.position = Vector3(0.0, 0.48, 0.0)
	body.material_override = wood_mat
	_visual.add_child(body)

	var mid := MeshInstance3D.new()
	var mid_m := CylinderMesh.new()
	mid_m.top_radius = 0.41
	mid_m.bottom_radius = 0.41
	mid_m.height = 0.44
	mid_m.radial_segments = 12
	mid.mesh = mid_m
	mid.position = Vector3(0.0, 0.48, 0.0)
	mid.material_override = wood_mat
	_visual.add_child(mid)

	for hy in [0.18, 0.76]:
		var hoop := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.37
		tor.outer_radius = 0.425
		hoop.mesh = tor
		hoop.position = Vector3(0.0, hy, 0.0)
		hoop.scale = Vector3(1.0, 0.4, 1.0)
		hoop.material_override = iron_mat
		_visual.add_child(hoop)


func _build_stone_urn() -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.38, 0.4, 0.46, 1.0)
	stone_mat.roughness = 0.74
	stone_mat.metallic = 0.18

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.68, 0.56, 0.3, 1.0)
	trim_mat.metallic = 0.65
	trim_mat.roughness = 0.35

	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.34
	bm.bottom_radius = 0.2
	bm.height = 0.44
	bm.radial_segments = 10
	base.mesh = bm
	base.position = Vector3(0.0, 0.22, 0.0)
	base.material_override = stone_mat
	_visual.add_child(base)

	var belly := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.36
	sph.height = 0.62
	belly.mesh = sph
	belly.position = Vector3(0.0, 0.54, 0.0)
	belly.material_override = stone_mat
	_visual.add_child(belly)

	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.24
	nm.bottom_radius = 0.16
	nm.height = 0.26
	nm.radial_segments = 10
	neck.mesh = nm
	neck.position = Vector3(0.0, 0.9, 0.0)
	neck.material_override = trim_mat
	_visual.add_child(neck)


func smash() -> void:
	if is_broken:
		return
	is_broken = true
	remove_from_group("destructibles")

	var col := get_node_or_null("CollisionShape3D")
	if col is CollisionShape3D:
		col.set_deferred("disabled", true)

	var burst_col := Color(0.66, 0.5, 0.32) if prop_kind == "barrel" else Color(0.64, 0.7, 0.82)
	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 0.65, 0.0), burst_col, 16)

	# Drop gold, crafting shards, or a health potion
	var roll := randf()
	if roll < 0.38:
		var gold := randi_range(28, 72)
		CombatSystem.emit_loot_drop(global_position, gold, {})
	elif roll < 0.65:
		var shards := randi_range(3, 7)
		GameStateManager.add_shards(shards)
		CombatSystem.emit_floating_notice(global_position + Vector3(0.0, 1.6, 0.0), "+%d Odłamków" % shards, Color(0.84, 0.58, 1.0))
	else:
		var pot := GameStateManager.get_item_template("potion_health_greater")
		if not pot.is_empty():
			var copy := pot.duplicate(true)
			copy["id"] = "potion_prop_%d_%d" % [Time.get_ticks_msec(), randi() % 999]
			CombatSystem.emit_loot_drop(global_position, 0, copy)
		else:
			CombatSystem.emit_loot_drop(global_position, randi_range(35, 80), {})

	queue_free()
