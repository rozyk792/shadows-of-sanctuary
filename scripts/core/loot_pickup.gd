class_name LootPickup
extends Area3D

var gold_amount: int = 0
var item_data: Dictionary = {}
var drop_kind: String = "gold" # "gold" | "item" | "rune"
var is_pooled_gold: bool = false
var pool_owner: Node = null

var _bob_time: float = 0.0
var _pop_time: float = 0.0
var _pop_duration: float = 0.48
var _start_pos: Vector3 = Vector3.ZERO
var _land_pos: Vector3 = Vector3.ZERO
var _is_magnetizing: bool = false
var _collected: bool = false
var _pickup_ready_delay: float = 0.35

var _visual: Node3D
var _light: OmniLight3D
var _label_3d: Label3D


func reactivate_gold(world_pos: Vector3, gold: int, scatter_offset: Vector3 = Vector3.ZERO) -> void:
	gold_amount = gold
	item_data = {}
	drop_kind = "gold"
	_collected = false
	_is_magnetizing = false
	_pop_time = 0.0
	_bob_time = 0.0
	_pickup_ready_delay = 0.35
	_start_pos = Vector3(world_pos.x, 0.7, world_pos.z)
	_land_pos = Vector3(world_pos.x + scatter_offset.x, 0.0, world_pos.z + scatter_offset.z)
	global_position = _start_pos
	if _label_3d:
		_label_3d.text = "+%d Złota" % gold_amount
	visible = true
	set_process(true)
	if not is_in_group("loot"):
		add_to_group("loot")


func setup(world_pos: Vector3, gold: int, item: Dictionary, scatter_offset: Vector3 = Vector3.ZERO) -> void:
	gold_amount = gold
	item_data = item.duplicate(true)
	if not item_data.is_empty():
		drop_kind = "rune" if str(item_data.get("slot", "")) == "rune" else "item"
	else:
		drop_kind = "gold"
	_start_pos = Vector3(world_pos.x, 0.7, world_pos.z)
	_land_pos = Vector3(world_pos.x + scatter_offset.x, 0.0, world_pos.z + scatter_offset.z)
	position = _start_pos


func _ready() -> void:
	add_to_group("loot")
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	col.shape = sphere
	add_child(col)

	_visual = Node3D.new()
	add_child(_visual)

	var glow_col := Color(1.0, 0.82, 0.2)
	var rarity := str(item_data.get("rarity", "common"))

	if drop_kind == "rune":
		glow_col = _rune_element_color(str(item_data.get("element", "fire")))
		_build_runestone_mesh(glow_col)
		_build_diablo_pillar(glow_col, 4.8, 0.22)
		_build_label("RUNA: " + str(item_data.get("name", "Runa")), glow_col, 2.05)
	elif drop_kind == "item":
		glow_col = InventorySystem.rarity_color(rarity)
		_build_crystal_mesh(glow_col)
		if rarity == "legendary":
			_build_diablo_pillar(glow_col, 7.2, 0.32)
		elif rarity == "epic":
			_build_diablo_pillar(glow_col, 5.6, 0.26)
		elif rarity == "rare":
			_build_diablo_pillar(glow_col, 4.4, 0.2)
		else:
			_build_diablo_pillar(glow_col, 2.2, 0.12)
		_build_label(InventorySystem.get_display_name(item_data), glow_col, 1.95)
	else:
		_build_gold_pouch_mesh()
		_build_label("+%d Złota" % gold_amount, Color(1.0, 0.88, 0.35), 1.35)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.85, 0.0)
	_light.light_color = glow_col
	_light.light_energy = 3.2 if rarity == "legendary" else (2.5 if drop_kind != "gold" else 1.7)
	_light.omni_range = 6.2 if rarity == "legendary" else (4.8 if drop_kind != "gold" else 3.6)
	add_child(_light)


func _rune_element_color(elem: String) -> Color:
	match elem:
		"fire": return Color(1.0, 0.42, 0.12)
		"cold": return Color(0.28, 0.9, 1.0)
		"lightning": return Color(0.58, 0.48, 1.0)
		"blood": return Color(0.96, 0.16, 0.34)
		"iron": return Color(0.82, 0.88, 0.96)
		_: return Color(0.45, 0.92, 1.0)


func _build_gold_pouch_mesh() -> void:
	var pouch := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.28
	sph.height = 0.52
	pouch.mesh = sph
	pouch.position = Vector3(0.0, 0.28, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.36, 0.21, 0.1)
	pmat.roughness = 0.75
	pouch.material_override = pmat
	_visual.add_child(pouch)

	var tie := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.17
	tie.mesh = torus
	tie.position = Vector3(0.0, 0.5, 0.0)
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.82, 0.22)
	gold_mat.metallic = 0.92
	gold_mat.roughness = 0.18
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.72, 0.15)
	gold_mat.emission_energy_multiplier = 1.4
	tie.material_override = gold_mat
	_visual.add_child(tie)

	for i in range(4):
		var coin := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.14
		cm.height = 0.05
		coin.mesh = cm
		var ang := i * TAU * 0.25
		coin.position = Vector3(cos(ang) * 0.28, 0.04 + float(i % 2) * 0.05, sin(ang) * 0.28)
		coin.material_override = gold_mat
		_visual.add_child(coin)


func _build_crystal_mesh(col: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = 0.35
	mat.roughness = 0.12
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2

	var top_half := MeshInstance3D.new()
	var c_top := CylinderMesh.new()
	c_top.top_radius = 0.01
	c_top.bottom_radius = 0.28
	c_top.height = 0.54
	c_top.radial_segments = 6
	top_half.mesh = c_top
	top_half.position = Vector3(0.0, 0.8, 0.0)
	top_half.material_override = mat
	_visual.add_child(top_half)

	var bot_half := MeshInstance3D.new()
	var c_bot := CylinderMesh.new()
	c_bot.top_radius = 0.28
	c_bot.bottom_radius = 0.01
	c_bot.height = 0.38
	c_bot.radial_segments = 6
	bot_half.mesh = c_bot
	bot_half.position = Vector3(0.0, 0.34, 0.0)
	bot_half.material_override = mat
	_visual.add_child(bot_half)


func _build_runestone_mesh(col: Color) -> void:
	# Carved dark obsidian tablet with blazing elemental rune core
	var stone := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.46, 0.62, 0.14)
	stone.mesh = box
	stone.position = Vector3(0.0, 0.56, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.11, 0.13, 0.17)
	smat.metallic = 0.45
	smat.roughness = 0.5
	stone.material_override = smat
	_visual.add_child(stone)

	var glyph := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(0.24, 0.38, 0.18)
	glyph.mesh = gbox
	glyph.position = Vector3(0.0, 0.56, 0.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = col
	gmat.emission_enabled = true
	gmat.emission = col
	gmat.emission_energy_multiplier = 4.0
	glyph.material_override = gmat
	_visual.add_child(glyph)


func _build_diablo_pillar(col: Color, height: float, radius: float) -> void:
	# Outer soft aura beam
	var outer := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.22
	cyl.bottom_radius = radius
	cyl.height = height
	outer.mesh = cyl
	outer.position = Vector3(0.0, height * 0.5, 0.0)
	var omat := StandardMaterial3D.new()
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.cull_mode = BaseMaterial3D.CULL_DISABLED
	omat.albedo_color = Color(col.r, col.g, col.b, 0.42)
	outer.material_override = omat
	add_child(outer)

	# Bright hot inner filament beam (Diablo-style pillar!)
	var core := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = radius * 0.08
	ccyl.bottom_radius = radius * 0.36
	ccyl.height = height * 0.92
	core.mesh = ccyl
	core.position = Vector3(0.0, height * 0.46, 0.0)
	var cmat := StandardMaterial3D.new()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(minf(1.0, col.r + 0.3), minf(1.0, col.g + 0.3), minf(1.0, col.b + 0.3), 0.72)
	core.material_override = cmat
	add_child(core)

	# Ground glow ring
	var halo := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = radius * 1.4
	tor.outer_radius = radius * 2.1
	halo.mesh = tor
	halo.position = Vector3(0.0, 0.08, 0.0)
	halo.scale = Vector3(1.0, 0.12, 1.0)
	halo.material_override = omat
	add_child(halo)


func _build_label(text: String, col: Color, y_height: float) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 30
	lbl.outline_size = 7
	lbl.modulate = col
	lbl.position = Vector3(0.0, y_height, 0.0)
	add_child(lbl)
	_label_3d = lbl


func _process(dt: float) -> void:
	if _collected:
		return
	_bob_time += dt
	if _pickup_ready_delay > 0.0:
		_pickup_ready_delay -= dt

	if _pop_time < _pop_duration:
		_pop_time = minf(_pop_duration, _pop_time + dt)
		var t := _pop_time / _pop_duration
		var horiz := _start_pos.lerp(_land_pos, t)
		var arc_y := sin(t * PI) * 1.45 + (1.0 - t) * _start_pos.y
		global_position = Vector3(horiz.x, maxf(0.0, arc_y), horiz.z)
	elif not _is_magnetizing:
		if _visual:
			_visual.position.y = 0.08 + sin(_bob_time * 3.6) * 0.1
			_visual.rotate_y(dt * (2.6 if drop_kind != "gold" else 1.4))

	if _pickup_ready_delay > 0.0:
		return

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node3D = players[0]
	if not is_instance_valid(p) or p.get("is_dead"):
		return
	var to_p := Vector3(p.global_position.x, 0.9, p.global_position.z) - global_position
	var flat_dist := Vector2(to_p.x, to_p.z).length()

	if flat_dist <= 3.0:
		_is_magnetizing = true

	if _is_magnetizing:
		global_position = global_position.lerp(Vector3(p.global_position.x, 0.9, p.global_position.z), clampf(dt * 16.0, 0.0, 1.0))
		if flat_dist <= 0.85:
			_collect(p.global_position)


func is_ready_for_pet() -> bool:
	return not _collected and _pickup_ready_delay <= 0.0 and (drop_kind == "gold" or drop_kind == "rune")


func _release_or_free() -> void:
	if is_in_group("loot"):
		remove_from_group("loot")
	if is_pooled_gold and is_instance_valid(pool_owner) and pool_owner.has_method("recycle_gold_pickup"):
		visible = false
		set_process(false)
		pool_owner.call("recycle_gold_pickup", self)
	else:
		queue_free()


func collect_by_companion(player_pos: Vector3, gold_bonus_mult: float) -> void:
	if _collected:
		return
	if drop_kind == "gold" and gold_amount > 0:
		gold_amount = int(round(float(gold_amount) * (1.0 + gold_bonus_mult)))
		_collected = true
		GameStateManager.add_gold(gold_amount)
		CombatSystem.emit_loot_collected(gold_amount, {})
		CombatSystem.emit_floating_notice(global_position + Vector3(0, 1.5, 0), "+%d Złota (Kruk!)" % gold_amount, Color(0.55, 0.94, 1.0))
		CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.45, 0.9, 1.0), 14)
		_release_or_free()
		return
	_collect(player_pos)


func _collect(player_pos: Vector3) -> void:
	_collected = true
	if drop_kind == "gold" and gold_amount > 0:
		GameStateManager.add_gold(gold_amount)
		CombatSystem.emit_loot_collected(gold_amount, {})
		CombatSystem.emit_floating_notice(player_pos + Vector3(0, 2.3, 0), "+%d Złota" % gold_amount, Color(1.0, 0.88, 0.25))
		CombatVFX.spawn_spark_burst(get_parent(), player_pos + Vector3(0, 1.0, 0), Color(1.0, 0.84, 0.22), 12)
	elif not item_data.is_empty():
		var added := InventorySystem.add_item_to_backpack(item_data)
		if added:
			CombatSystem.emit_loot_collected(0, item_data)
			var rar := str(item_data.get("rarity", "common"))
			if rar != "common" or drop_kind == "rune":
				GameStateManager.save_to_storage()
			var col := _rune_element_color(str(item_data.get("element", "fire"))) if drop_kind == "rune" else InventorySystem.rarity_color(rar)
			CombatSystem.emit_floating_notice(player_pos + Vector3(0, 2.5, 0), "+ " + InventorySystem.get_display_name(item_data), col)
			CombatVFX.spawn_spark_burst(get_parent(), player_pos + Vector3(0, 1.1, 0), col, 18)
		else:
			CombatSystem.emit_floating_notice(player_pos + Vector3(0, 2.4, 0), "Plecak pełny!", Color(1.0, 0.35, 0.3))
	_release_or_free()
