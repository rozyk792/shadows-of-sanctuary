class_name EnemyAI
extends CharacterBody3D

enum EnemyState { IDLE, PATROL, CHASE, ATTACK, HIT_REACT, DEATH }

const SEPARATION_RADIUS := 1.65
const SEPARATION_WEIGHT := 7.5
const MIN_PLAYER_DIST := 1.45
const STEER_ACCEL := 18.0
const TURN_SPEED := 10.0
const WAKE_DISTANCE := 18.0

const KEYSTONE_SCENE := preload("res://prefabs/portal_keystone.tscn")

@export var enemy_id: String = "enemy_skeleton_warrior"
@export var wave_scale: float = 1.0
@export var is_boss: bool = false
@export var is_elite: bool = false
@export var boss_title: String = ""
@export var drop_keystone_id: String = ""

var definition: Dictionary = {}
var current_hp: int = 420
var max_hp: int = 420
var armor: float = 45.0
var state: EnemyState = EnemyState.IDLE
var is_dead: bool = false
var is_awake: bool = false

var _spawn_position: Vector3 = Vector3.ZERO
var _attack_timer: float = 0.0
var _attack_anim_timer: float = 0.0
var _hit_stun_timer: float = 0.0
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0
var _patrol_angle: float = 0.0
var _is_quadruped: bool = false

var _anim_player: AnimationPlayer
var _footstep_dust: GPUParticles3D
var _current_anim: String = ""

@onready var visual_root: Node3D = get_node_or_null("VisualRoot")
@onready var skeleton_rig: Node3D = get_node_or_null("VisualRoot/SkeletonRig")
@onready var wolf_rig: Node3D = get_node_or_null("VisualRoot/WolfRig")
@onready var hp_bar_fill: MeshInstance3D = get_node_or_null("HealthBarRoot/BarFill")
@onready var hp_bar_root: Node3D = get_node_or_null("HealthBarRoot")
@onready var name_label: Label3D = get_node_or_null("HealthBarRoot/NameLabel")


func _ready() -> void:
	add_to_group("enemies")
	if drop_keystone_id != "":
		add_to_group("keystone_sources")
	_spawn_position = global_position
	_patrol_angle = randf() * TAU
	_is_quadruped = (enemy_id == "enemy_shadow_beast")
	_load_definition()

	if skeleton_rig:
		_anim_player = RiggedAnimator.setup_humanoid(skeleton_rig)
		RiggedAnimator.attach_weapon_to_hand(skeleton_rig, RiggedAnimator.build_skeleton_blade(), "RightHand")
	elif wolf_rig:
		_anim_player = RiggedAnimator.setup_wolf(wolf_rig)

	if _anim_player == null:
		_anim_player = CharacterAnimator.attach_animator(self, "VisualRoot", "quadruped" if _is_quadruped else "humanoid")

	var dust_col := Color(0.5, 0.24, 0.85, 0.45) if _is_quadruped else Color(0.42, 0.5, 0.62, 0.38)
	if is_boss:
		_setup_boss_visuals()
		dust_col = Color(0.32, 0.88, 1.0, 0.65) if drop_keystone_id == "astral" else Color(1.0, 0.32, 0.14, 0.65)
	elif is_elite:
		_setup_elite_visuals()
		dust_col = Color(1.0, 0.24, 0.28, 0.55)
	_footstep_dust = RiggedAnimator.attach_footstep_dust(self, dust_col)
	_play_anim("Idle", 1.0)
	_update_health_bar()


func _setup_elite_visuals() -> void:
	if visual_root:
		visual_root.scale = Vector3(1.25, 1.25, 1.25)
	if hp_bar_root:
		hp_bar_root.position.y += 0.65
		hp_bar_root.scale = Vector3(1.2, 1.2, 1.2)
	var elite_light := OmniLight3D.new()
	elite_light.position = Vector3(0.0, 1.8, 0.0)
	elite_light.light_color = Color(1.0, 0.24, 0.28)
	elite_light.light_energy = 2.8
	elite_light.omni_range = 6.5
	add_child(elite_light)


func _setup_boss_visuals() -> void:
	var aura_col := Color(0.28, 0.86, 1.0) if drop_keystone_id == "astral" else Color(1.0, 0.24, 0.14)
	if visual_root:
		visual_root.scale = Vector3(1.45, 1.45, 1.45) if drop_keystone_id != "" else Vector3(1.55, 1.55, 1.55)
	if hp_bar_root:
		hp_bar_root.position.y += 1.25
		hp_bar_root.scale = Vector3(1.45, 1.45, 1.45)

	var boss_light := OmniLight3D.new()
	boss_light.position = Vector3(0.0, 2.2, 0.0)
	boss_light.light_color = aura_col
	boss_light.light_energy = 4.2
	boss_light.omni_range = 8.5
	add_child(boss_light)

	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.35
	tor.outer_radius = 1.6
	ring.mesh = tor
	ring.position = Vector3(0.0, 0.08, 0.0)
	ring.scale = Vector3(1.0, 0.12, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = aura_col
	rmat.emission_enabled = true
	rmat.emission = aura_col
	rmat.emission_energy_multiplier = 3.8
	ring.material_override = rmat
	add_child(ring)


func _play_anim(anim_name: String, speed: float = 1.0, force_restart: bool = false) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if _current_anim == anim_name and _anim_player.is_playing() and not force_restart:
		_anim_player.speed_scale = speed
		return
	_current_anim = anim_name
	_anim_player.speed_scale = speed
	if force_restart:
		_anim_player.stop()
	_anim_player.play(anim_name, 0.14)


func _load_definition() -> void:
	definition = GameStateManager.get_enemy_definition(enemy_id)
	if definition.is_empty():
		definition = {
			"id": enemy_id,
			"name": "Szkielet Wojownik",
			"maxHp": 420,
			"damage": 38,
			"armor": 45,
			"moveSpeed": 3.4,
			"aggroRange": 11.0,
			"attackRange": 2.1,
			"attackCooldown": 1.4,
			"xpReward": 65,
			"goldDropRange": [25, 60],
			"dropChance": 0.45,
		}
	var biome := GameStateManager.get_biome_info()
	var world_mult := float(biome.get("enemyWorldMult", 1.0))
	var diff := GameStateManager.get_difficulty_info()
	var diff_mult := float(diff.get("enemyMult", 1.0))
	var tier_hp_mult := 2.2 if is_boss else (1.55 if is_elite else 1.0)
	max_hp = int(round(float(definition.get("maxHp", 420)) * wave_scale * world_mult * diff_mult * tier_hp_mult))
	current_hp = max_hp
	armor = float(definition.get("armor", 45)) * (1.0 + (wave_scale - 1.0) * 0.4) * (1.0 + (world_mult * diff_mult - 1.0) * 0.3)
	if name_label:
		if is_boss:
			name_label.text = boss_title if boss_title != "" else "★ BOSS: WŁADCA OTCHŁANI ★"
			name_label.modulate = Color(0.45, 0.94, 1.0) if drop_keystone_id == "astral" else Color(1.0, 0.78, 0.24)
		elif is_elite:
			name_label.text = boss_title if boss_title != "" else "ELITARNY RYCERZ SZKIELETÓW"
			name_label.modulate = Color(1.0, 0.42, 0.44)
		else:
			var bid := str(biome.get("id", "ruined_forest"))
			if bid == "blood_cathedral":
				name_label.text = "Ogar Krwawej Katedry" if _is_quadruped else "Krwawy Templariusz"
			elif bid == "abyss_of_ashes":
				name_label.text = "Piekielny Ogar Popiołów" if _is_quadruped else "Demoniczny Legionista"
			else:
				name_label.text = str(definition.get("name", enemy_id))


func _compute_boids_separation() -> Vector3:
	var sep := Vector3.ZERO
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other) or other.get("is_dead"):
			continue
		var away: Vector3 = global_position - other.global_position
		away.y = 0.0
		var d := away.length()
		if d < 0.001:
			# Break exact overlap deterministically
			var a := float(get_instance_id() % 360) * PI / 180.0
			sep += Vector3(cos(a), 0.0, sin(a)) * SEPARATION_WEIGHT
		elif d < SEPARATION_RADIUS:
			var strength := (SEPARATION_RADIUS - d) / SEPARATION_RADIUS
			sep += (away / d) * (strength * strength * SEPARATION_WEIGHT + strength * 2.5)
	return sep


func _compute_flank_slot_position(player: PlayerController, attack_range: float) -> Vector3:
	# Gather all living enemies and sort by angle around the player so they encircle in a clean arc without crossing
	var living: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.get("is_dead"):
			living.append(e)

	var ppos := player.global_position
	var count := living.size()
	if count <= 1:
		var v := global_position - ppos
		v.y = 0.0
		var dir := v.normalized() if v.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
		return ppos + dir * maxf(MIN_PLAYER_DIST, attack_range * 0.9)

	living.sort_custom(func(a, b):
		var aa := atan2(a.global_position.z - ppos.z, a.global_position.x - ppos.x)
		var bb := atan2(b.global_position.z - ppos.z, b.global_position.x - ppos.x)
		return aa < bb
	)

	var my_idx := living.find(self)
	if my_idx < 0:
		my_idx = 0

	# Distribute slots around a full surrounding ring (at least ~1.35m chord spacing between neighbors!)
	var ring_radius := maxf(MIN_PLAYER_DIST + 0.35, attack_range * 0.94)
	var base_angle := atan2(living[0].global_position.z - ppos.z, living[0].global_position.x - ppos.x)
	var angle_step := TAU / float(count)
	var slot_angle := base_angle + float(my_idx) * angle_step
	return ppos + Vector3(cos(slot_angle) * ring_radius, 0.0, sin(slot_angle) * ring_radius)


func _physics_process(dt: float) -> void:
	if is_dead:
		if _footstep_dust:
			_footstep_dust.emitting = false
		return

	var player := _find_player()
	if player == null:
		velocity = velocity.move_toward(Vector3.ZERO, STEER_ACCEL * dt)
		if _footstep_dust:
			_footstep_dust.emitting = false
		_play_anim("Idle", 1.0)
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	# Distance Activation (18m): keep far-zone enemies dormant until the hero approaches!
	if not is_awake:
		if dist <= WAKE_DISTANCE:
			is_awake = true
		else:
			if _footstep_dust:
				_footstep_dust.emitting = false
			if hp_bar_root:
				hp_bar_root.visible = false
			return
	elif hp_bar_root and not hp_bar_root.visible:
		hp_bar_root.visible = true

	if hp_bar_root:
		var cam := get_viewport().get_camera_3d()
		if cam:
			hp_bar_root.look_at(cam.global_position, Vector3.UP)

	if _attack_timer > 0.0:
		_attack_timer -= dt
	if _attack_anim_timer > 0.0:
		_attack_anim_timer -= dt
	if _slow_timer > 0.0:
		_slow_timer -= dt
		if _slow_timer <= 0.0:
			_slow_factor = 1.0

	if _hit_stun_timer > 0.0:
		_hit_stun_timer -= dt
		velocity = velocity.move_toward(Vector3.ZERO, STEER_ACCEL * dt)
		if velocity.length() > 0.05:
			move_and_slide()
			global_position.y = 0.0
		if _footstep_dust:
			_footstep_dust.emitting = false
		if _hit_stun_timer <= 0.0:
			state = EnemyState.CHASE
		return

	var attack_range := float(definition.get("attackRange", 2.1))
	var aggro_range := maxf(WAKE_DISTANCE, float(definition.get("aggroRange", 11.0)))
	var move_speed := float(definition.get("moveSpeed", 3.4)) * _slow_factor

	var sep_force := _compute_boids_separation()
	# Keep personal space from player so enemy never clips inside Valerian
	if dist < MIN_PLAYER_DIST and dist > 0.001:
		sep_force -= (to_player / dist) * ((MIN_PLAYER_DIST - dist) * 6.5)

	var desired_vel := Vector3.ZERO
	var desired_yaw := rotation.y

	if dist <= attack_range + 0.35:
		state = EnemyState.ATTACK
		desired_yaw = atan2(to_player.x, to_player.z)
		# Gently slide toward assigned flank slot & honor Boids separation even while in melee range!
		var slot_pos := _compute_flank_slot_position(player, attack_range)
		var to_slot := slot_pos - global_position
		to_slot.y = 0.0
		var slot_steer := to_slot.normalized() * minf(move_speed * 0.55, to_slot.length() * 2.2) if to_slot.length() > 0.35 else Vector3.ZERO
		desired_vel = slot_steer + sep_force
		if desired_vel.length() > move_speed * 0.85:
			desired_vel = desired_vel.normalized() * (move_speed * 0.85)

		if _attack_timer <= 0.0 and dist <= attack_range + 0.45:
			_perform_attack(player)
			_attack_timer = float(definition.get("attackCooldown", 1.4))
	elif dist <= aggro_range:
		state = EnemyState.CHASE
		var slot_pos := _compute_flank_slot_position(player, attack_range)
		var to_slot := slot_pos - global_position
		to_slot.y = 0.0
		var seek := to_slot.normalized() * move_speed if to_slot.length() > 0.1 else Vector3.ZERO
		desired_vel = seek + sep_force
		if desired_vel.length() > move_speed:
			desired_vel = desired_vel.normalized() * move_speed
		if desired_vel.length() > 0.15:
			desired_yaw = atan2(desired_vel.x, desired_vel.z)
	else:
		state = EnemyState.PATROL
		_patrol_angle += dt * 0.45
		var patrol_target := _spawn_position + Vector3(cos(_patrol_angle) * 2.2, 0.0, sin(_patrol_angle) * 2.2)
		var p_diff := patrol_target - global_position
		p_diff.y = 0.0
		if p_diff.length() > 0.25:
			desired_vel = p_diff.normalized() * (move_speed * 0.45) + sep_force * 0.5
			desired_yaw = atan2(desired_vel.x, desired_vel.z)

	# Smooth steering velocity & turning
	velocity.x = move_toward(velocity.x, desired_vel.x, STEER_ACCEL * dt)
	velocity.z = move_toward(velocity.z, desired_vel.z, STEER_ACCEL * dt)
	velocity.y = 0.0

	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if flat_speed > 0.04:
		move_and_slide()
		global_position.y = 0.0

	rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(TURN_SPEED * dt, 0.0, 1.0))

	if _footstep_dust:
		_footstep_dust.emitting = (flat_speed > 0.5)

	# Velocity-driven skeletal animation transitions
	if _attack_anim_timer <= 0.0:
		if flat_speed > 0.1:
			var speed_scale := clampf(flat_speed / maxf(0.1, move_speed), 0.65, 1.45)
			if _is_quadruped:
				_play_anim("Run", speed_scale * 1.15)
			else:
				_play_anim("Run", speed_scale * 1.05)
		else:
			_play_anim("Idle", 0.55 if _is_quadruped else 1.0)


func _find_player() -> PlayerController:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	var p = players[0]
	if p is PlayerController and not p.preview_mode and not p.is_dead:
		return p
	return null


func _perform_attack(player: PlayerController) -> void:
	_attack_anim_timer = 0.52
	if _anim_player and _anim_player.has_animation("Attack"):
		_play_anim("Attack", 2.4, true)
	elif visual_root:
		# Quadruped shadow wolf ferocious pounce lunge
		var tw := create_tween()
		tw.tween_property(visual_root, "position", Vector3(0.0, -0.05, -0.25), 0.08)
		tw.tween_property(visual_root, "position", Vector3(0.0, 0.42, 0.65), 0.11)
		tw.parallel().tween_property(visual_root, "rotation_degrees:x", 22.0, 0.11)
		tw.tween_property(visual_root, "position", Vector3.ZERO, 0.18)
		tw.parallel().tween_property(visual_root, "rotation_degrees:x", 0.0, 0.18)

	var slash_col := Color(0.75, 0.28, 1.0) if _is_quadruped else Color(1.0, 0.36, 0.24)
	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(sin(rotation.y) * 1.1, 1.1, cos(rotation.y) * 1.1), slash_col, 9)
	var world_mult := float(GameStateManager.get_biome_info().get("enemyWorldMult", 1.0))
	var diff_mult := float(GameStateManager.get_difficulty_info().get("enemyMult", 1.0))
	var tier_dmg_mult := 1.45 if is_boss else (1.25 if is_elite else 1.0)
	var diff_dmg_mult := float(GameStateManager.get_difficulty_info().get("enemyDamageMult", 1.0)) if not (is_boss or is_elite) else 1.0
	player.receive_enemy_hit(float(definition.get("damage", 38.0)) * wave_scale * world_mult * diff_mult * tier_dmg_mult * diff_dmg_mult)


func apply_slow(duration: float, factor: float = 0.55) -> void:
	if is_dead:
		return
	_slow_timer = maxf(_slow_timer, duration)
	_slow_factor = minf(_slow_factor, factor)
	CombatSystem.emit_floating_notice(global_position + Vector3(0.0, 2.35, 0.0), "MRÓZ!", Color(0.32, 0.92, 1.0))


func take_damage(amount: int, is_crit: bool, element: String) -> void:
	if is_dead:
		return
	is_awake = true
	current_hp = maxi(0, current_hp - amount)
	_update_health_bar()

	var spark_col := Color(1.0, 0.82, 0.2) if is_crit else (Color(0.35, 0.88, 1.0) if element != "physical" else Color(0.75, 0.92, 1.0))
	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 1.2, 0.0), spark_col, 20 if is_crit else 10)

	if current_hp <= 0:
		_die()
	else:
		state = EnemyState.HIT_REACT
		_hit_stun_timer = 0.16
		if visual_root:
			var tw := create_tween()
			tw.tween_property(visual_root, "position:z", -0.25, 0.06)
			tw.tween_property(visual_root, "position:z", 0.0, 0.1)


func _update_health_bar() -> void:
	if hp_bar_fill == null:
		return
	var ratio := clampf(float(current_hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.001, ratio)
	hp_bar_fill.position.x = -(1.0 - ratio) * 0.68


func get_bestiary_species_id() -> String:
	if drop_keystone_id == "astral":
		return "miniboss_astral_warden"
	if is_boss:
		return "boss_altar_lord"
	if is_elite:
		return "elite_blood_knight"
	if _is_quadruped or enemy_id == "enemy_shadow_beast":
		return "enemy_shadow_beast"
	return "enemy_skeleton_warrior"


func _die() -> void:
	is_dead = true
	state = EnemyState.DEATH
	velocity = Vector3.ZERO
	if _footstep_dust:
		_footstep_dust.emitting = false
	if hp_bar_root:
		hp_bar_root.visible = false
	var col := get_node_or_null("CollisionShape3D")
	if col is CollisionShape3D:
		col.set_deferred("disabled", true)

	CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.32, 0.78, 1.0), 26)

	if _anim_player and _anim_player.has_animation("Death"):
		_play_anim("Death", 1.6, true)
	elif visual_root:
		var tw_fall := create_tween()
		tw_fall.set_parallel(true)
		tw_fall.tween_property(visual_root, "rotation_degrees:z" if _is_quadruped else "rotation_degrees:x", 90.0 if _is_quadruped else -88.0, 0.45)
		tw_fall.tween_property(visual_root, "position:y", -0.22, 0.45)

	var biome := GameStateManager.get_biome_info()
	var world_loot_mult := float(biome.get("goldXpMult", 1.0))
	var world_min_rar := str(biome.get("minDropRarity", "common"))
	var diff := GameStateManager.get_difficulty_info()
	var gold_mult := float(diff.get("goldMult", 1.0)) * world_loot_mult
	var xp_mult := float(diff.get("enemyMult", 1.0)) * world_loot_mult * (2.5 if is_boss else (1.5 if is_elite else 1.0))
	GameStateManager.add_xp(int(round(float(definition.get("xpReward", 65)) * wave_scale * xp_mult)))
	GameStateManager.record_bestiary_kill(get_bestiary_species_id())
	GameStateManager.register_enemy_kill()

	var gold_range: Array = definition.get("goldDropRange", [25, 60])
	var min_g := int(gold_range[0]) if gold_range.size() >= 1 else 25
	var max_g := int(gold_range[1]) if gold_range.size() >= 2 else 60
	var gold := int(round(float(randi_range(min_g, max_g)) * gold_mult * (3.2 if is_boss else (1.8 if is_elite else 1.0))))

	var dropped_item: Dictionary = {}
	var drop_chance := 1.0 if (is_boss or is_elite) else maxf(0.58, float(definition.get("dropChance", 0.35)))
	if randf() < drop_chance:
		var min_rar := "epic" if (is_boss or world_min_rar == "epic") else ("rare" if (is_elite or world_min_rar == "rare" or bool(diff.get("guaranteedRune", false))) else "common")
		dropped_item = GameStateManager.roll_random_gear_drop(maxi(1, int(round(wave_scale))) + (2 if is_boss else 0), min_rar)

	CombatSystem.emit_loot_drop(global_position, gold, dropped_item)

	# Health potion drop (more sustain while exploring)
	var potion_chance := 0.5 if (is_boss or is_elite) else 0.22
	if randf() < potion_chance:
		var pot := GameStateManager.get_item_template("potion_health_greater")
		if not pot.is_empty():
			var pot_copy := pot.duplicate(true)
			pot_copy["id"] = "potion_enemy_%d_%d" % [Time.get_ticks_msec(), randi() % 999]
			CombatSystem.emit_loot_drop(global_position + Vector3(0.45, 0.0, 0.45), 0, pot_copy)

	# Drop Portal Keystone if this Mini-Boss carries one!
	if is_in_group("keystone_sources"):
		remove_from_group("keystone_sources")
	if drop_keystone_id != "" and not GameStateManager.has_keystone(drop_keystone_id):
		var ks := KEYSTONE_SCENE.instantiate()
		ks.set("keystone_id", drop_keystone_id)
		ks.position = global_position + Vector3(0.0, 0.0, 0.5)
		get_parent().get_parent().add_child(ks)

	# Runestone drops (guaranteed on Hell, Bosses, and World 3!)
	var guaranteed_rune := bool(diff.get("guaranteedRune", false)) or is_boss or (int(biome.get("worldIndex", 1)) >= 3)
	if guaranteed_rune or randf() < 0.45:
		var rune_count := 2 if is_boss else 1
		for _ri in range(rune_count):
			var rune_drop := GameStateManager.roll_random_rune_drop()
			if not rune_drop.is_empty():
				CombatSystem.emit_loot_drop(global_position, 0, rune_drop)

	var tw := create_tween()
	tw.tween_interval(1.75)
	tw.tween_callback(queue_free)
