class_name PlayerController
extends CharacterBody3D

signal attack_triggered(combo_name: String)
signal skill_used(slot: int, skill_name: String)
signal player_died

const ACCELERATION := 30.0
const DECELERATION := 24.0
const TURN_SPEED := 13.5

@export var preview_mode: bool = false
@export var arena_limit: float = 24.0

var move_input := Vector2.ZERO
var combo_step: int = 0
var combo_reset_timer: float = 0.0
var attack_cooldown_timer: float = 0.0

var dash_timer: float = 0.0
var dash_direction := Vector3(0.0, 0.0, 1.0)
var is_invulnerable: bool = false
var is_dead: bool = false

var shield_buff_timer: float = 0.0
var fury_buff_timer: float = 0.0
var damage_reduction_multiplier: float = 1.0

var skills: Dictionary = {} # slot (int) -> Dictionary
var skill_cooldowns: Dictionary = {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}

var _swing_timer: float = 0.0
var _swing_duration: float = 0.42
var _swing_combo_step: int = 1
var _whirlwind_timer: float = 0.0
var _target_yaw: float = 0.0

var _anim_player: AnimationPlayer
var _footstep_dust: GPUParticles3D
var _weapon_node: Node3D
var _current_anim: String = ""

@onready var visual_root: Node3D = get_node_or_null("VisualRoot")
@onready var model_pivot: Node3D = get_node_or_null("VisualRoot/ModelPivot")
@onready var knight_rig: Node3D = get_node_or_null("VisualRoot/ModelPivot/KnightRig")
@onready var shield_aura: MeshInstance3D = get_node_or_null("ShieldAura")
@onready var whirlwind_ring: MeshInstance3D = get_node_or_null("WhirlwindRing")


func _ready() -> void:
	if not preview_mode:
		add_to_group("player")
	is_dead = false
	_target_yaw = rotation.y
	if not preview_mode:
		GameStateManager.restore_full_vitals()
	_load_skills()

	if knight_rig:
		_anim_player = RiggedAnimator.setup_humanoid(knight_rig)
		_weapon_node = RiggedAnimator.build_flame_sword()
		RiggedAnimator.attach_weapon_to_hand(knight_rig, _weapon_node, "RightHand")
	if _anim_player == null:
		var target_path := "VisualRoot/ModelPivot" if model_pivot else "VisualRoot"
		_anim_player = CharacterAnimator.attach_animator(self, target_path, "humanoid")

	GameStateManager.subscribe_state(_refresh_weapon_visuals)
	_refresh_weapon_visuals()

	_footstep_dust = RiggedAnimator.attach_footstep_dust(self, Color(0.32, 0.56, 0.82, 0.45))
	_play_anim("Idle", 1.0)

	if shield_aura:
		shield_aura.visible = false
	if whirlwind_ring:
		whirlwind_ring.visible = false


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(_refresh_weapon_visuals)


func _refresh_weapon_visuals() -> void:
	var stats := GameStateManager.get_stats()
	var elem := str(stats.get("weaponElement", ""))
	var upg := int(stats.get("weaponUpgradeLevel", 0))
	RiggedAnimator.update_sword_glow(_weapon_node, elem, upg)
	if knight_rig:
		var eq: Dictionary = GameStateManager.get_save_data().get("equipped", {})
		RiggedAnimator.apply_armor_visual(knight_rig, eq)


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


func _load_skills() -> void:
	skills.clear()
	for s in GameStateManager.get_skills():
		if s is Dictionary and s.has("slot"):
			skills[int(s["slot"])] = s


func set_move_input(x: float, y: float) -> void:
	var v := Vector2(x, y)
	if v.length() > 1.0:
		v = v.normalized()
	move_input = v


func get_skill_definition(slot: int) -> Dictionary:
	return skills.get(slot, {})


func get_skill_cooldown_remaining(slot: int) -> float:
	return maxf(0.0, float(skill_cooldowns.get(slot, 0.0)))


func get_skill_cooldown_ratio(slot: int) -> float:
	var skill: Dictionary = skills.get(slot, {})
	var base_cd := float(skill.get("cooldown", 0.0))
	if base_cd <= 0.0:
		return 0.0
	var cdr := clampf(float(GameStateManager.get_stats().get("cooldownReduction", 0.0)), 0.0, 0.6)
	var eff_cd := maxf(0.4, base_cd * (1.0 - cdr))
	return clampf(get_skill_cooldown_remaining(slot) / eff_cd, 0.0, 1.0)


func _physics_process(dt: float) -> void:
	var pivot := model_pivot if model_pivot else visual_root
	if preview_mode:
		_play_anim("Idle", 1.0)
		return

	if is_dead:
		if _footstep_dust:
			_footstep_dust.emitting = false
		return

	var stats := GameStateManager.get_stats()
	if int(stats.get("currentHp", 1)) <= 0:
		_trigger_death()
		return

	GameStateManager.regenerate_mana(dt)

	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= dt
	if combo_reset_timer > 0.0:
		combo_reset_timer -= dt
		if combo_reset_timer <= 0.0:
			combo_step = 0

	for slot in [1, 2, 3, 4]:
		var rem := float(skill_cooldowns.get(slot, 0.0))
		if rem > 0.0:
			skill_cooldowns[slot] = maxf(0.0, rem - dt)

	# Iron Aegis shield aura & Fury Shrine buff timer
	if fury_buff_timer > 0.0:
		fury_buff_timer = maxf(0.0, fury_buff_timer - dt)
	if shield_buff_timer > 0.0:
		shield_buff_timer -= dt
		if shield_aura:
			shield_aura.visible = true
			shield_aura.rotate_y(dt * 1.4)
		if shield_buff_timer <= 0.0:
			damage_reduction_multiplier = 1.0
			if shield_aura:
				shield_aura.visible = false

	# Whirlwind high-speed spin
	if _whirlwind_timer > 0.0:
		_whirlwind_timer -= dt
		if pivot:
			pivot.rotate_y(dt * 22.0)
			pivot.rotation_degrees.x = 10.0
		if whirlwind_ring:
			whirlwind_ring.visible = true
			whirlwind_ring.rotate_y(-dt * 14.0)
		if _whirlwind_timer <= 0.0:
			if pivot:
				pivot.rotation = Vector3.ZERO
			if whirlwind_ring:
				whirlwind_ring.visible = false

	# Layered combo torso swing polish on top of skeletal Attack animation
	if _swing_timer > 0.0:
		_swing_timer -= dt
		if pivot and _whirlwind_timer <= 0.0:
			var t := 1.0 - clampf(_swing_timer / maxf(0.01, _swing_duration), 0.0, 1.0)
			var ease_t := sin(t * PI)
			if _swing_combo_step == 2:
				pivot.rotation_degrees.y = lerpf(28.0, -34.0, t)
			elif _swing_combo_step == 3:
				pivot.rotation_degrees.y = lerpf(-38.0, 44.0, t)
				pivot.position.y = ease_t * 0.22
			else:
				pivot.rotation_degrees.y = lerpf(-26.0, 32.0, t)
			pivot.position.z = ease_t * 0.22
	elif pivot and _whirlwind_timer <= 0.0:
		pivot.rotation_degrees.y = lerpf(pivot.rotation_degrees.y, 0.0, clampf(dt * 14.0, 0.0, 1.0))
		pivot.position.y = lerpf(pivot.position.y, 0.0, clampf(dt * 14.0, 0.0, 1.0))
		pivot.position.z = lerpf(pivot.position.z, 0.0, clampf(dt * 14.0, 0.0, 1.0))

	# Handle Dash (Skill 2)
	if dash_timer > 0.0:
		dash_timer -= dt
		velocity = dash_direction * 22.0
		move_and_slide()
		_clamp_to_arena()
		if _footstep_dust:
			_footstep_dust.emitting = true
		if pivot:
			pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, 18.0, clampf(dt * 18.0, 0.0, 1.0))
		_play_anim("Run", 2.0)
		if dash_timer <= 0.0:
			is_invulnerable = false
		return

	# Combine virtual joystick with keyboard input
	var input_vec := move_input
	if input_vec.length() < 0.05:
		var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if kb.length() > 0.05:
			input_vec = kb

	var max_spd := float(stats.get("moveSpeed", 6.2))
	var target_vel := Vector3.ZERO
	if input_vec.length() > 0.05:
		var move_dir := _screen_input_to_world_dir(input_vec)
		var mag := clampf(input_vec.length(), 0.0, 1.0)
		target_vel = Vector3(move_dir.x * max_spd * mag, 0.0, move_dir.z * max_spd * mag)
		if _swing_timer <= 0.0:
			_target_yaw = atan2(move_dir.x, move_dir.z)

	# Smooth acceleration & deceleration
	var rate := ACCELERATION if target_vel.length() > 0.05 else DECELERATION
	velocity.x = move_toward(velocity.x, target_vel.x, rate * dt)
	velocity.z = move_toward(velocity.z, target_vel.z, rate * dt)
	velocity.y = 0.0

	if Vector2(velocity.x, velocity.z).length() > 0.02:
		move_and_slide()
		_clamp_to_arena()

	# Smooth model rotation (lerp_angle)
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(TURN_SPEED * dt, 0.0, 1.0))

	# Velocity-driven skeletal animation switching (velocity > 0.1 -> Run, else Idle)
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	var speed_ratio := clampf(flat_speed / maxf(0.1, max_spd), 0.0, 1.0)

	if _footstep_dust:
		_footstep_dust.emitting = (flat_speed > 0.6)

	if pivot and _whirlwind_timer <= 0.0:
		# Subtle natural forward sprint lean proportional to velocity
		var target_lean := speed_ratio * 8.5
		pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, target_lean, clampf(dt * 10.0, 0.0, 1.0))

	if _swing_timer <= 0.0 and _whirlwind_timer <= 0.0:
		if flat_speed > 0.1:
			_play_anim("Run", lerpf(0.75, 1.35, speed_ratio))
		else:
			_play_anim("Idle", 1.0)


func _trigger_death() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector3.ZERO
	if _footstep_dust:
		_footstep_dust.emitting = false
	_play_anim("Death", 1.35, true)
	player_died.emit()


func _unhandled_input(event: InputEvent) -> void:
	if preview_mode or is_dead:
		return
	if event.is_action_pressed("primary_attack"):
		trigger_primary_attack()
	elif event.is_action_pressed("skill_1"):
		use_skill(1)
	elif event.is_action_pressed("skill_2"):
		use_skill(2)
	elif event.is_action_pressed("skill_3"):
		use_skill(3)
	elif event.is_action_pressed("skill_4"):
		use_skill(4)
	elif event.is_action_pressed("use_potion"):
		if InventorySystem.use_first_health_potion():
			CombatSystem.emit_floating_notice(global_position + Vector3(0, 2.2, 0), "+350 HP", Color(0.25, 0.95, 0.45))


func _screen_input_to_world_dir(inp: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var cam_fwd := -cam.global_transform.basis.z
		cam_fwd.y = 0.0
		cam_fwd = cam_fwd.normalized()
		var cam_right := cam.global_transform.basis.x
		cam_right.y = 0.0
		cam_right = cam_right.normalized()
		var dir := (cam_right * inp.x) + (cam_fwd * (-inp.y))
		if dir.length() > 0.001:
			return dir.normalized()
	var iso := PI / 4.0
	var wx := inp.x * cos(iso) - inp.y * sin(iso)
	var wz := inp.x * sin(iso) + inp.y * cos(iso)
	return Vector3(wx, 0.0, wz).normalized()


func activate_fury_shrine(duration: float = 20.0) -> void:
	fury_buff_timer = maxf(fury_buff_timer, duration)


func _smash_destructibles_in_range(radius: float) -> void:
	for prop in get_tree().get_nodes_in_group("destructibles"):
		if is_instance_valid(prop) and prop.has_method("smash"):
			if _flat_distance_to(prop.global_position) <= radius:
				prop.call("smash")


func _clamp_to_arena() -> void:
	global_position.x = clampf(global_position.x, -26.0, 26.0)
	global_position.z = clampf(global_position.z, -14.0, 124.5)
	global_position.y = 0.0


func _get_enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")


func trigger_primary_attack() -> String:
	if preview_mode or is_dead or attack_cooldown_timer > 0.0:
		return "cooldown"

	var stats := GameStateManager.get_stats()
	var nearby := _get_enemies()

	# Soft-Lock nearest living enemy within 4.8m
	var target := _find_nearest_target(nearby, 4.8)
	if target:
		var diff: Vector3 = target.global_position - global_position
		_target_yaw = atan2(diff.x, diff.z)

	var fury_mult := 1.5 if fury_buff_timer > 0.0 else 1.0
	var atk_spd := maxf(1.0, float(stats.get("attackSpeed", 1.0))) * fury_mult
	combo_step = (combo_step % 3) + 1
	combo_reset_timer = 1.4
	attack_cooldown_timer = 0.36 / atk_spd
	_swing_combo_step = combo_step
	_swing_duration = (0.46 if combo_step == 3 else 0.38) / atk_spd
	_swing_timer = _swing_duration

	_play_anim("Attack", (2.8 if combo_step != 3 else 2.4) * atk_spd, true)

	var combo_mult := (1.45 if combo_step == 3 else 1.0) * fury_mult
	var hit_targets: Array = []
	for e in nearby:
		if is_instance_valid(e) and not e.get("is_dead") and _flat_distance_to(e.global_position) <= 3.3:
			hit_targets.append(e)

	_smash_destructibles_in_range(3.6)
	var weapon_elem := str(stats.get("weaponElement", ""))
	CombatSystem.apply_player_attack_to_targets(stats, hit_targets, combo_mult, "physical")
	CombatVFX.spawn_sword_slash(get_parent(), global_position, _target_yaw, combo_step, weapon_elem)

	var anim_name := "Attack_Combo_%d" % combo_step
	attack_triggered.emit(anim_name)
	return anim_name


func use_skill(slot: int) -> bool:
	if preview_mode or is_dead:
		return false
	var skill: Dictionary = skills.get(slot, {})
	if skill.is_empty():
		return false
	if get_skill_cooldown_remaining(slot) > 0.0:
		return false

	var mana_cost := float(skill.get("manaCost", 0.0))
	if not GameStateManager.consume_mana(mana_cost):
		CombatSystem.emit_floating_notice(global_position + Vector3(0, 2.2, 0), "Brak Many!", Color(0.4, 0.72, 1.0))
		return false

	var stats := GameStateManager.get_stats()
	var cdr := clampf(float(stats.get("cooldownReduction", 0.0)), 0.0, 0.6)
	var eff_cd := maxf(0.4, float(skill.get("cooldown", 3.0)) * (1.0 - cdr))
	skill_cooldowns[slot] = eff_cd
	var nearby := _get_enemies()
	var elem := str(skill.get("element", "physical"))
	var fury_mult := 1.5 if fury_buff_timer > 0.0 else 1.0
	var dmg_mult := float(skill.get("damageMultiplier", 1.0)) * fury_mult

	match slot:
		1:
			var radius := float(skill.get("aoeRadius", 4.2))
			_whirlwind_timer = 0.65
			_play_anim("Attack", 2.2, true)
			GameStateManager.progress_bounty("cast_whirlwind", 1)
			_smash_destructibles_in_range(radius + 0.8)
			var targets: Array = []
			for e in nearby:
				if is_instance_valid(e) and not e.get("is_dead") and _flat_distance_to(e.global_position) <= radius:
					targets.append(e)
			CombatSystem.apply_player_attack_to_targets(stats, targets, dmg_mult, elem)
			CombatVFX.spawn_whirlwind_vortex(get_parent(), self, radius, 0.68)
		2:
			dash_timer = 0.22
			is_invulnerable = true
			dash_direction = Vector3(sin(_target_yaw), 0.0, cos(_target_yaw)).normalized()
			CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 0.9, 0.0), Color(0.58, 0.35, 1.0), 22)
		3:
			shield_buff_timer = float(skill.get("buffDuration", 6.0))
			damage_reduction_multiplier = 1.0 - float(skill.get("damageReduction", 0.45))
			if shield_aura:
				shield_aura.visible = true
			CombatVFX.spawn_spark_burst(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(0.98, 0.8, 0.3), 20)
			CombatSystem.emit_floating_notice(global_position + Vector3(0, 2.3, 0), "ŻELAZNA EGIDA!", Color(0.98, 0.84, 0.35))
		4:
			var skill_range := float(skill.get("range", 9.0))
			var target := _find_nearest_target(nearby, skill_range)
			if target:
				var diff: Vector3 = target.global_position - global_position
				_target_yaw = atan2(diff.x, diff.z)
			_swing_combo_step = 3
			_swing_duration = 0.44
			_swing_timer = 0.44
			_play_anim("Attack", 2.4, true)
			_smash_destructibles_in_range(skill_range)
			var targets: Array = []
			for e in nearby:
				if is_instance_valid(e) and not e.get("is_dead") and _flat_distance_to(e.global_position) <= skill_range:
					targets.append(e)
			CombatSystem.apply_player_attack_to_targets(stats, targets, dmg_mult, elem)
			CombatVFX.spawn_arcane_wave(get_parent(), global_position, _target_yaw, skill_range)

	skill_used.emit(slot, str(skill.get("name", "Skill")))
	return true


func receive_enemy_hit(raw_damage: float) -> void:
	if is_invulnerable or preview_mode or is_dead:
		return
	var stats := GameStateManager.get_stats()
	var armor := float(stats.get("armor", 30.0))
	var armor_red := armor / (armor + 500.0)
	var dmg := maxi(1, int(round(raw_damage * (1.0 - armor_red) * damage_reduction_multiplier)))
	GameStateManager.modify_hp(-dmg)
	CombatSystem.emit_floating_notice(global_position + Vector3(0, 2.2, 0), "-%d" % dmg, Color(1.0, 0.3, 0.28))
	if int(GameStateManager.get_stats().get("currentHp", 0)) <= 0:
		_trigger_death()


func _find_nearest_target(enemies: Array, max_range: float) -> Node3D:
	var best: Node3D = null
	var best_dist := max_range
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.get("is_dead"):
			continue
		var d := _flat_distance_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best


func _flat_distance_to(pos: Vector3) -> float:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length()
