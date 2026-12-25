class_name DungeonController
extends Node3D

signal portal_activated(wave_number: int)
signal portal_entered(summary: Dictionary)
signal wave_started(wave_number: int)
signal rift_missing_keystones(missing_count: int)

const DUNGEON_JSON_PATH := "res://scenes/Dungeon_01.scene.json"
const SKELETON_SCENE := preload("res://prefabs/enemy_skeleton.tscn")
const BEAST_SCENE := preload("res://prefabs/enemy_shadow_beast.tscn")

var current_wave: int = 1
var current_zone_name: String = "Zrujnowany Dziedziniec"
var portal_active: bool = false
var _portal_modal_open: bool = false
var _portal_reenter_cooldown: float = 0.0
var _portal_time: float = 0.0

var wave_gold_collected: int = 0
var wave_items_collected: Array = []
var _gold_pickup_pool: Array = []

@onready var loot_container: Node3D = get_node_or_null("LootContainer")
@onready var enemies_container: Node3D = get_node_or_null("Enemies")
@onready var arena_portal: Node3D = get_node_or_null("WorldRiftPortal")
@onready var rift_portal: WorldRiftPortal = get_node_or_null("WorldRiftPortal")


func _ready() -> void:
	add_to_group("dungeon_controller")
	GameStateManager.restore_full_vitals()
	GameStateManager.reset_keystones()
	var w_idx := int(GameStateManager.get_biome_info().get("worldIndex", 1))
	GameStateManager.record_world_wave(w_idx, current_wave)
	_apply_biome_theme()
	_apply_initial_difficulty_and_quest()
	GameStateManager.apply_settings_to_tree(get_tree())
	if rift_portal:
		rift_portal.rift_activated.connect(_on_rift_activated)
		rift_portal.rift_entered.connect(_on_rift_entered)
		rift_portal.missing_keystones_triggered.connect(func(missing: int): rift_missing_keystones.emit(missing))
	CombatSystem.on_loot_dropped(_on_loot_dropped)
	CombatSystem.on_loot_collected(_on_loot_collected)
	GameStateManager.subscribe_quest(_on_quest_updated)


func _exit_tree() -> void:
	CombatSystem.off_loot_dropped(_on_loot_dropped)
	CombatSystem.off_loot_collected(_on_loot_collected)
	GameStateManager.unsubscribe_quest(_on_quest_updated)


func _apply_biome_theme() -> void:
	var biome := GameStateManager.get_biome_info()
	var bid := str(biome.get("id", "ruined_forest"))

	var we: WorldEnvironment = get_node_or_null("WorldEnvironment")
	var sun: DirectionalLight3D = get_node_or_null("DirectionalLight3D")
	var ground_mesh: MeshInstance3D = get_node_or_null("Ground/GroundMesh")
	var plaza_mesh: MeshInstance3D = get_node_or_null("Ground/SpawnPlaza")
	var rune_ring: MeshInstance3D = get_node_or_null("Ground/SpawnRuneRing")
	var trees: Node3D = get_node_or_null("RuinsAndLights/DeadTreesPerimeter")
	var spores: GPUParticles3D = get_node_or_null("AmbientMistSpores")

	if bid == "ruined_forest":
		return

	# Remove old biome decor if reloading
	var old_decor := get_node_or_null("BiomeDecor")
	if old_decor:
		old_decor.queue_free()
	var decor_root := Node3D.new()
	decor_root.name = "BiomeDecor"
	add_child(decor_root)

	if bid == "blood_cathedral":
		# Gothic cathedral interior lighting, crimson fog, red torches & towering stained-glass windows!
		if we and we.environment:
			var env: Environment = we.environment.duplicate()
			env.ambient_light_color = Color(0.28, 0.08, 0.11)
			env.ambient_light_energy = 1.25
			env.fog_light_color = Color(0.14, 0.03, 0.05)
			env.volumetric_fog_albedo = Color(0.45, 0.09, 0.13)
			env.volumetric_fog_emission = Color(0.08, 0.015, 0.025)
			env.volumetric_fog_density = 0.026
			if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
				var sky_mat: ProceduralSkyMaterial = (env.sky.sky_material as ProceduralSkyMaterial).duplicate()
				sky_mat.sky_top_color = Color(0.08, 0.018, 0.032)
				sky_mat.sky_horizon_color = Color(0.24, 0.045, 0.07)
				sky_mat.ground_horizon_color = Color(0.14, 0.025, 0.04)
				var new_sky := Sky.new()
				new_sky.sky_material = sky_mat
				env.sky = new_sky
			we.environment = env

		if sun:
			sun.light_color = Color(1.0, 0.42, 0.44)
			sun.light_energy = 1.55

		_tint_mesh_albedo(ground_mesh, Color(0.44, 0.24, 0.28))
		_tint_mesh_albedo(plaza_mesh, Color(0.62, 0.22, 0.26))
		_tint_mesh_albedo(rune_ring, Color(1.0, 0.22, 0.26, 0.72))
		_recolor_torches(Color(1.0, 0.22, 0.16), Color(1.0, 0.48, 0.24))
		_recolor_spores(spores, Color(1.0, 0.34, 0.36, 0.55))
		if trees:
			trees.visible = false
		_build_cathedral_stained_glass(decor_root)

	elif bid == "abyss_of_ashes":
		# Volcanic basalt rock, molten magma pools, blazing orange-ember haze!
		if we and we.environment:
			var env: Environment = we.environment.duplicate()
			env.ambient_light_color = Color(0.32, 0.14, 0.06)
			env.ambient_light_energy = 1.2
			env.fog_light_color = Color(0.16, 0.06, 0.025)
			env.volumetric_fog_albedo = Color(0.55, 0.22, 0.07)
			env.volumetric_fog_emission = Color(0.12, 0.035, 0.01)
			env.volumetric_fog_density = 0.03
			if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
				var sky_mat: ProceduralSkyMaterial = (env.sky.sky_material as ProceduralSkyMaterial).duplicate()
				sky_mat.sky_top_color = Color(0.09, 0.03, 0.015)
				sky_mat.sky_horizon_color = Color(0.32, 0.11, 0.03)
				sky_mat.ground_horizon_color = Color(0.22, 0.06, 0.015)
				var new_sky := Sky.new()
				new_sky.sky_material = sky_mat
				env.sky = new_sky
			we.environment = env

		if sun:
			sun.light_color = Color(1.0, 0.62, 0.32)
			sun.light_energy = 1.6

		_tint_mesh_albedo(ground_mesh, Color(0.26, 0.2, 0.18))
		_tint_mesh_albedo(plaza_mesh, Color(0.36, 0.24, 0.2))
		_tint_mesh_albedo(rune_ring, Color(1.0, 0.48, 0.12, 0.78))
		_recolor_torches(Color(1.0, 0.45, 0.1), Color(1.0, 0.76, 0.22))
		_recolor_spores(spores, Color(1.0, 0.56, 0.16, 0.72))
		_build_volcanic_lava_pools(decor_root)


func _tint_mesh_albedo(mesh_inst: MeshInstance3D, col: Color) -> void:
	if mesh_inst == null:
		return
	var mat := mesh_inst.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		var dup: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
		dup.albedo_color = col
		mesh_inst.set_surface_override_material(0, dup)


func _recolor_torches(light_col: Color, flame_col: Color) -> void:
	var ruins := get_node_or_null("RuinsAndLights")
	if ruins == null:
		return
	for node in ruins.get_children():
		if node.name.find("Torch") != -1:
			for ch in node.get_children():
				if ch is OmniLight3D:
					(ch as OmniLight3D).light_color = light_col
				elif ch is MeshInstance3D and ch.name.find("Flame") != -1:
					var fmat := StandardMaterial3D.new()
					fmat.albedo_color = flame_col
					fmat.emission_enabled = true
					fmat.emission = light_col
					fmat.emission_energy_multiplier = 4.0
					(ch as MeshInstance3D).material_override = fmat
				elif ch is GPUParticles3D:
					var pm := (ch as GPUParticles3D).process_material
					if pm is ParticleProcessMaterial:
						var dup: ParticleProcessMaterial = (pm as ParticleProcessMaterial).duplicate()
						dup.color = flame_col
						(ch as GPUParticles3D).process_material = dup


func _recolor_spores(spores: GPUParticles3D, col: Color) -> void:
	if spores == null:
		return
	if spores.process_material is ParticleProcessMaterial:
		var pm: ParticleProcessMaterial = (spores.process_material as ParticleProcessMaterial).duplicate()
		pm.color = col
		spores.process_material = pm
	if spores.draw_pass_1 is QuadMesh:
		var qm: QuadMesh = (spores.draw_pass_1 as QuadMesh).duplicate()
		if qm.material is ShaderMaterial:
			var sm: ShaderMaterial = (qm.material as ShaderMaterial).duplicate()
			sm.set_shader_parameter("tint_color", col)
			qm.material = sm
		spores.draw_pass_1 = qm


func _build_cathedral_stained_glass(parent_node: Node3D) -> void:
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.14, 0.12, 0.15)
	frame_mat.roughness = 0.72
	frame_mat.metallic = 0.25

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.95, 0.14, 0.22)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.95, 0.14, 0.2)
	glass_mat.emission_energy_multiplier = 3.2

	var gold_bar_mat := StandardMaterial3D.new()
	gold_bar_mat.albedo_color = Color(0.75, 0.56, 0.24)
	gold_bar_mat.metallic = 0.75
	gold_bar_mat.roughness = 0.3

	var placements := [
		{"pos": Vector3(-14.2, 4.2, 2.0), "rot": 1.55},
		{"pos": Vector3(14.2, 4.2, 2.0), "rot": -1.55},
		{"pos": Vector3(-19.5, 4.2, 54.0), "rot": 1.55},
		{"pos": Vector3(19.5, 4.2, 46.0), "rot": -1.55},
		{"pos": Vector3(-15.5, 4.2, 85.0), "rot": 1.55},
		{"pos": Vector3(15.5, 4.2, 85.0), "rot": -1.55},
		{"pos": Vector3(0.0, 4.4, 95.8), "rot": 0.0},
	]
	for p in placements:
		var win := Node3D.new()
		win.position = p["pos"]
		win.rotation.y = float(p["rot"])
		parent_node.add_child(win)

		var stone := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(3.6, 8.2, 0.65)
		stone.mesh = sm
		stone.material_override = frame_mat
		win.add_child(stone)

		var glass := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(2.3, 6.4, 0.72)
		glass.mesh = gm
		glass.material_override = glass_mat
		win.add_child(glass)

		var mullion_v := MeshInstance3D.new()
		var mv := BoxMesh.new()
		mv.size = Vector3(0.18, 6.4, 0.78)
		mullion_v.mesh = mv
		mullion_v.material_override = gold_bar_mat
		win.add_child(mullion_v)

		var mullion_h := MeshInstance3D.new()
		var mh := BoxMesh.new()
		mh.size = Vector3(2.3, 0.18, 0.78)
		mullion_h.mesh = mh
		mullion_h.position = Vector3(0.0, 0.8, 0.0)
		mullion_h.material_override = gold_bar_mat
		win.add_child(mullion_h)

		var light := OmniLight3D.new()
		light.position = Vector3(0.0, -0.5, -2.2)
		light.light_color = Color(1.0, 0.2, 0.25)
		light.light_energy = 3.2
		light.omni_range = 12.0
		win.add_child(light)


func _build_volcanic_lava_pools(parent_node: Node3D) -> void:
	var lava_mat := StandardMaterial3D.new()
	lava_mat.albedo_color = Color(1.0, 0.36, 0.05)
	lava_mat.emission_enabled = true
	lava_mat.emission = Color(1.0, 0.34, 0.04)
	lava_mat.emission_energy_multiplier = 3.8
	lava_mat.roughness = 0.25

	var crust_mat := StandardMaterial3D.new()
	crust_mat.albedo_color = Color(0.12, 0.09, 0.08)
	crust_mat.roughness = 0.92

	var pool_positions := [
		Vector3(10.5, 0.04, -5.5),
		Vector3(-10.5, 0.04, 8.5),
		Vector3(-9.5, 0.04, 20.0),
		Vector3(10.5, 0.04, 32.0),
		Vector3(-15.0, 0.04, 54.0),
		Vector3(14.5, 0.04, 48.0),
		Vector3(-11.5, 0.04, 88.0),
		Vector3(11.5, 0.04, 88.0),
	]
	for pos in pool_positions:
		var pool := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 3.4
		cyl.bottom_radius = 3.8
		cyl.height = 0.1
		pool.mesh = cyl
		pool.position = pos
		pool.material_override = lava_mat
		parent_node.add_child(pool)

		var rim := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 3.2
		tor.outer_radius = 4.1
		rim.mesh = tor
		rim.position = pos + Vector3(0.0, 0.05, 0.0)
		rim.scale = Vector3(1.0, 0.28, 1.0)
		rim.material_override = crust_mat
		parent_node.add_child(rim)

		var l := OmniLight3D.new()
		l.position = pos + Vector3(0.0, 1.4, 0.0)
		l.light_color = Color(1.0, 0.42, 0.08)
		l.light_energy = 3.8
		l.omni_range = 11.5
		parent_node.add_child(l)


func _get_biome_boss_title() -> String:
	var bid := str(GameStateManager.get_biome_info().get("id", "ruined_forest"))
	match bid:
		"blood_cathedral":
			return "★ BOSS: KRWAWY ARCYLISZ ★"
		"abyss_of_ashes":
			return "★ BOSS: PAN POPIOŁÓW ★"
		_:
			return "★ BOSS: WŁADCA RUIN ★"


func _apply_initial_difficulty_and_quest() -> void:
	var biome := GameStateManager.get_biome_info()
	var diff := GameStateManager.get_difficulty_info()

	# Rename the Altar Boss to match the selected biome
	if enemies_container:
		var boss_node := enemies_container.get_node_or_null("Boss_Altar_Lord")
		if boss_node:
			boss_node.set("boss_title", _get_biome_boss_title())
			var lbl := boss_node.get_node_or_null("HealthBarRoot/NameLabel")
			if lbl is Label3D:
				(lbl as Label3D).text = _get_biome_boss_title()

	if bool(diff.get("spawnBoss", false)):
		# Extra Nightmare/Hell Warden Boss guarding the Cursed Cemetery!
		var cem_boss := BEAST_SCENE.instantiate()
		cem_boss.set("wave_scale", 1.15)
		cem_boss.set("is_boss", true)
		cem_boss.set("boss_title", "★ BOSS: BESTIA CMENTARNA ★")
		cem_boss.position = Vector3(0.0, 0.0, 56.0)
		var parent_node: Node = enemies_container if enemies_container else self
		parent_node.add_child(cem_boss)

	_spawn_frost_crypt(1.0)
	var target_kills := enemies_container.get_child_count() if enemies_container else 14
	var title := "%s [%s]" % [str(biome.get("title", "ZAPOMNIANA KRYPTA")), str(diff.get("name", "NORMALNY"))]
	var objective := "%s i pokonaj Bossa Ołtarza" % str(biome.get("objective", "Oczyść Zrujnowany Las"))
	GameStateManager.reset_quest(title, objective, target_kills)


func _spawn_hell_boss(scale_mult: float) -> void:
	var parent_node: Node = enemies_container if enemies_container else self
	var boss := SKELETON_SCENE.instantiate()
	boss.set("wave_scale", scale_mult)
	boss.set("is_boss", true)
	boss.set("boss_title", _get_biome_boss_title())
	boss.position = Vector3(0.0, 0.0, 11.5)
	parent_node.add_child(boss)


func recycle_gold_pickup(lp: LootPickup) -> void:
	if is_instance_valid(lp) and _gold_pickup_pool.size() < 24:
		_gold_pickup_pool.append(lp)
	elif is_instance_valid(lp):
		lp.queue_free()


func _on_loot_dropped(world_pos: Vector3, gold: int, item: Dictionary) -> void:
	var container: Node = loot_container if loot_container else self
	var base_ang := randf() * TAU

	if gold > 0:
		var g_off := Vector3(cos(base_ang) * 1.15, 0.0, sin(base_ang) * 1.15)
		var gold_pickup: LootPickup = null
		while not _gold_pickup_pool.is_empty():
			var cand: Variant = _gold_pickup_pool.pop_back()
			if cand is LootPickup and is_instance_valid(cand):
				gold_pickup = cand as LootPickup
				break
		if gold_pickup != null:
			gold_pickup.reactivate_gold(world_pos, gold, g_off)
		else:
			gold_pickup = LootPickup.new()
			gold_pickup.is_pooled_gold = true
			gold_pickup.pool_owner = self
			gold_pickup.setup(world_pos, gold, {}, g_off)
			container.add_child(gold_pickup)

	if not item.is_empty():
		var item_pickup := LootPickup.new()
		var i_ang := base_ang + PI * 0.85
		var i_off := Vector3(cos(i_ang) * 1.35, 0.0, sin(i_ang) * 1.35)
		item_pickup.setup(world_pos, 0, item, i_off)
		container.add_child(item_pickup)


func _on_loot_collected(gold: int, item: Dictionary) -> void:
	wave_gold_collected += gold
	if not item.is_empty():
		wave_items_collected.append(item.duplicate(true))


func _on_quest_updated(_kills: int, _target: int) -> void:
	# Portal is now unlocked by collecting all 3 Portal Keystones!
	pass


func _on_rift_activated() -> void:
	portal_active = true
	var portal_pos := arena_portal.global_position if arena_portal else Vector3(0.0, 0.0, 89.5)
	var biome := GameStateManager.get_biome_info()
	var min_rar := "legendary" if int(biome.get("worldIndex", 1)) >= 3 else "epic"
	var bonus_gear := GameStateManager.roll_random_gear_drop(int(biome.get("worldIndex", 1)) + 1, min_rar)
	var bonus_rune := GameStateManager.roll_random_rune_drop(2 if int(biome.get("worldIndex", 1)) >= 3 else 1)
	var container: Node = loot_container if loot_container else self
	if not bonus_gear.is_empty():
		var p_gear := LootPickup.new()
		p_gear.setup(portal_pos, 0, bonus_gear, Vector3(2.8, 0.0, -2.5))
		container.add_child(p_gear)
	if not bonus_rune.is_empty():
		var p_rune := LootPickup.new()
		p_rune.setup(portal_pos, 0, bonus_rune, Vector3(-2.6, 0.0, -2.5))
		container.add_child(p_rune)
	portal_activated.emit(current_wave)


func _on_rift_entered() -> void:
	portal_entered.emit(get_wave_summary())


func travel_to_world(target_biome_id: String) -> void:
	GameStateManager.save_to_storage()
	GameStateManager.set_selected_biome(target_biome_id)
	GameStateManager.restore_full_vitals()
	get_tree().reload_current_scene()


func dismiss_portal_modal() -> void:
	_portal_modal_open = false
	_portal_reenter_cooldown = 2.2
	if rift_portal:
		rift_portal.dismiss_modal()


func get_wave_summary() -> Dictionary:
	return {
		"wave": current_wave,
		"kills": GameStateManager.quest_kills,
		"gold": wave_gold_collected,
		"items": wave_items_collected.duplicate(true),
	}


func start_next_wave() -> void:
	current_wave += 1
	portal_active = false
	_portal_modal_open = false
	wave_gold_collected = 0
	wave_items_collected.clear()

	if arena_portal:
		arena_portal.visible = false

	if enemies_container:
		for child in enemies_container.get_children():
			child.queue_free()

	var spawn_points: Array[Vector3] = [
		Vector3(-3.5, 0.0, 7.5),
		Vector3(3.5, 0.0, 7.5),
		Vector3(0.0, 0.0, 10.5),
		Vector3(-2.0, 0.0, 23.0),
		Vector3(2.2, 0.0, 29.5),
		Vector3(-1.5, 0.0, 36.0),
		Vector3(-6.5, 0.0, 47.0),
		Vector3(6.5, 0.0, 48.0),
		Vector3(0.0, 0.0, 55.5),
		Vector3(-7.0, 0.0, 61.5),
		Vector3(8.5, 0.0, 60.5),
		Vector3(-5.8, 0.0, 81.5),
		Vector3(5.8, 0.0, 81.5),
	]
	var scale_mult := 1.0 + float(current_wave - 1) * 0.28

	var parent_node: Node = enemies_container if enemies_container else self
	for i in range(spawn_points.size()):
		var is_beast := (i % 3 == 2) or (current_wave >= 3 and i % 2 == 1)
		var scene: PackedScene = BEAST_SCENE if is_beast else SKELETON_SCENE
		var enemy := scene.instantiate()
		enemy.set("wave_scale", scale_mult)
		enemy.position = spawn_points[i]
		parent_node.add_child(enemy)

	# Always spawn the Altar Boss in Zone D!
	var boss := SKELETON_SCENE.instantiate()
	boss.set("wave_scale", scale_mult)
	boss.set("is_boss", true)
	boss.set("boss_title", _get_biome_boss_title())
	boss.position = Vector3(0.0, 0.0, 86.2)
	parent_node.add_child(boss)

	var total_target := spawn_points.size() + 1 + _spawn_frost_crypt(scale_mult)
	var diff := GameStateManager.get_difficulty_info()
	if bool(diff.get("spawnBoss", false)):
		var cem_boss := BEAST_SCENE.instantiate()
		cem_boss.set("wave_scale", scale_mult * 1.15)
		cem_boss.set("is_boss", true)
		cem_boss.set("boss_title", "★ BOSS: BESTIA CMENTARNA ★")
		cem_boss.position = Vector3(0.0, 0.0, 56.0)
		parent_node.add_child(cem_boss)
		total_target += 1

	# Return hero to Zone A courtyard for the next dungeon run
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and is_instance_valid(players[0]):
		(players[0] as Node3D).global_position = Vector3.ZERO

	var biome := GameStateManager.get_biome_info()
	GameStateManager.restore_full_vitals()
	GameStateManager.reset_quest(
		"%s [%s] — FALA %d" % [str(biome.get("title", "ZAPOMNIANA KRYPTA")), str(diff.get("name", "NORMALNY")), current_wave],
		"%s i pokonaj Bossa Ołtarza" % str(biome.get("objective", "Oczyść Zrujnowany Las")),
		total_target
	)
	CombatVFX.spawn_spark_burst(self, Vector3(0.0, 1.2, 0.0), Color(0.45, 0.86, 1.0), 28)
	wave_started.emit(current_wave)



# Zone E (1.0.4): Krypta Mroznego Serca za Komnata Oltarza + boss
func _spawn_frost_crypt(scale_mult: float) -> int:
	var parent_node: Node = enemies_container if enemies_container else self
	var minions := [
		Vector3(-6.0, 0.0, 103.0), Vector3(6.0, 0.0, 103.0),
		Vector3(-11.0, 0.0, 108.0), Vector3(11.0, 0.0, 108.0),
		Vector3(-5.0, 0.0, 112.0), Vector3(5.0, 0.0, 112.0),
	]
	for i in range(minions.size()):
		var scene: PackedScene = BEAST_SCENE if i % 2 == 1 else SKELETON_SCENE
		var enemy := scene.instantiate()
		enemy.set("wave_scale", scale_mult * 1.15)
		if i == 4:
			enemy.set("is_elite", true)
		enemy.position = minions[i]
		parent_node.add_child(enemy)
	var boss := BEAST_SCENE.instantiate()
	boss.set("wave_scale", scale_mult * 1.35)
	boss.set("is_boss", true)
	boss.set("boss_title", "★ BOSS: STRAŻNIK MROŹNEGO SERCA ★")
	boss.position = Vector3(0.0, 0.0, 118.0)
	parent_node.add_child(boss)
	return minions.size() + 1

static func get_zone_label_for_z(z_pos: float) -> String:
	if z_pos < 14.0:
		return "Strefa A: Zrujnowany Dziedziniec"
	if z_pos < 40.0:
		return "Strefa B: Kamienny Most i Korytarz Ruin"
	if z_pos < 72.0:
		return "Strefa C: Przeklęty Cmentarz"
	if z_pos < 96.0:
		return "Strefa D: Komnata Ołtarza"
	return "Strefa E: Krypta Mroźnego Serca"


func _process(dt: float) -> void:
	GameStateManager.add_play_time(dt)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and is_instance_valid(players[0]):
		var p_node: Node3D = players[0]
		var z_lbl := get_zone_label_for_z(p_node.global_position.z)
		if z_lbl != current_zone_name:
			current_zone_name = z_lbl
			CombatSystem.emit_floating_notice(p_node.global_position + Vector3(0.0, 2.8, 0.0), z_lbl.to_upper(), Color(0.95, 0.84, 0.5))
