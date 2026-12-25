class_name CharacterAnimator
extends RefCounted

const SOFT_PARTICLE_SHADER := preload("res://shaders/soft_particle.gdshader")


static func attach_animator(owner_node: Node3D, target_rel_path: String, archetype: String = "humanoid") -> AnimationPlayer:
	var existing := owner_node.get_node_or_null("AnimationPlayer")
	var anim_player: AnimationPlayer
	if existing is AnimationPlayer:
		anim_player = existing
	else:
		anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		owner_node.add_child(anim_player)

	var lib := AnimationLibrary.new()
	if archetype == "quadruped":
		lib.add_animation("Idle", _build_quadruped_idle(target_rel_path))
		lib.add_animation("Run", _build_quadruped_run(target_rel_path))
		lib.add_animation("Attack", _build_quadruped_attack(target_rel_path))
		lib.add_animation("HitReact", _build_hit_react(target_rel_path))
		lib.add_animation("Death", _build_quadruped_death(target_rel_path))
	else:
		lib.add_animation("Idle", _build_humanoid_idle(target_rel_path))
		lib.add_animation("Run", _build_humanoid_run(target_rel_path))
		lib.add_animation("Attack", _build_humanoid_attack(target_rel_path, 1))
		lib.add_animation("Attack_Combo_1", _build_humanoid_attack(target_rel_path, 1))
		lib.add_animation("Attack_Combo_2", _build_humanoid_attack(target_rel_path, 2))
		lib.add_animation("Attack_Combo_3", _build_humanoid_attack(target_rel_path, 3))
		lib.add_animation("HitReact", _build_hit_react(target_rel_path))
		lib.add_animation("Death", _build_humanoid_death(target_rel_path))

	if anim_player.has_animation_library(""):
		anim_player.remove_animation_library("")
	anim_player.add_animation_library("", lib)
	return anim_player


static func attach_footstep_dust(owner_node: Node3D, tint: Color = Color(0.36, 0.46, 0.6, 0.42)) -> GPUParticles3D:
	var existing := owner_node.get_node_or_null("FootstepDust")
	if existing is GPUParticles3D:
		return existing
	var p := GPUParticles3D.new()
	p.name = "FootstepDust"
	p.position = Vector3(0.0, 0.12, -0.15)
	p.amount = 14
	p.lifetime = 0.45
	p.emitting = false

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.25
	pmat.direction = Vector3(0.0, 0.6, -1.0)
	pmat.spread = 35.0
	pmat.initial_velocity_min = 0.7
	pmat.initial_velocity_max = 1.6
	pmat.gravity = Vector3(0.0, 0.4, 0.0)
	pmat.scale_min = 0.6
	pmat.scale_max = 1.25
	pmat.color = tint
	p.process_material = pmat

	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	var m := ShaderMaterial.new()
	m.shader = SOFT_PARTICLE_SHADER
	m.set_shader_parameter("tint_color", tint)
	m.set_shader_parameter("intensity", 1.1)
	q.material = m
	p.draw_pass_1 = q
	owner_node.add_child(p)
	return p


static func _add_vec3_track(anim: Animation, path: String, keys: Array) -> void:
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, path)
	anim.value_track_set_update_mode(idx, Animation.UPDATE_CONTINUOUS)
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_CUBIC)
	for pair in keys:
		anim.track_insert_key(idx, float(pair[0]), pair[1])


static func _build_humanoid_idle(p: String) -> Animation:
	var a := Animation.new()
	a.length = 1.8
	a.loop_mode = Animation.LOOP_LINEAR
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.9, Vector3(0.0, 0.045, 0.0)],
		[1.8, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(0.0, 0.0, -1.2)],
		[0.9, Vector3(1.5, 0.0, 1.2)],
		[1.8, Vector3(0.0, 0.0, -1.2)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.0, 1.0, 1.0)],
		[0.9, Vector3(1.015, 1.02, 1.015)],
		[1.8, Vector3(1.0, 1.0, 1.0)],
	])
	return a


static func _build_humanoid_run(p: String) -> Animation:
	var a := Animation.new()
	a.length = 0.44
	a.loop_mode = Animation.LOOP_LINEAR
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.11, Vector3(0.06, 0.18, 0.04)],
		[0.22, Vector3(0.0, 0.0, 0.0)],
		[0.33, Vector3(-0.06, 0.18, 0.04)],
		[0.44, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(12.0, -9.0, -6.5)],
		[0.11, Vector3(16.5, 0.0, 0.0)],
		[0.22, Vector3(12.0, 9.0, 6.5)],
		[0.33, Vector3(16.5, 0.0, 0.0)],
		[0.44, Vector3(12.0, -9.0, -6.5)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.04, 0.95, 1.04)],
		[0.11, Vector3(0.97, 1.05, 0.97)],
		[0.22, Vector3(1.04, 0.95, 1.04)],
		[0.33, Vector3(0.97, 1.05, 0.97)],
		[0.44, Vector3(1.04, 0.95, 1.04)],
	])
	return a


static func _build_humanoid_attack(p: String, step: int) -> Animation:
	var a := Animation.new()
	var dur := 0.38 if step == 3 else 0.30
	a.length = dur
	a.loop_mode = Animation.LOOP_NONE
	if step == 2:
		_add_vec3_track(a, p + ":position", [
			[0.0, Vector3(0.0, 0.0, -0.18)],
			[0.11, Vector3(0.0, 0.12, 0.42)],
			[dur, Vector3(0.0, 0.0, 0.0)],
		])
		_add_vec3_track(a, p + ":rotation_degrees", [
			[0.0, Vector3(-10.0, 56.0, 8.0)],
			[0.12, Vector3(22.0, -72.0, -10.0)],
			[dur, Vector3(0.0, 0.0, 0.0)],
		])
	elif step == 3:
		_add_vec3_track(a, p + ":position", [
			[0.0, Vector3(0.0, 0.08, -0.25)],
			[0.14, Vector3(0.0, 0.42, 0.56)],
			[0.26, Vector3(0.0, 0.0, 0.38)],
			[dur, Vector3(0.0, 0.0, 0.0)],
		])
		_add_vec3_track(a, p + ":rotation_degrees", [
			[0.0, Vector3(-20.0, -74.0, -12.0)],
			[0.15, Vector3(30.0, 82.0, 12.0)],
			[dur, Vector3(0.0, 0.0, 0.0)],
		])
	else:
		_add_vec3_track(a, p + ":position", [
			[0.0, Vector3(0.0, 0.0, -0.18)],
			[0.11, Vector3(0.0, 0.1, 0.4)],
			[dur, Vector3(0.0, 0.0, 0.0)],
		])
		_add_vec3_track(a, p + ":rotation_degrees", [
			[0.0, Vector3(-12.0, -52.0, -8.0)],
			[0.12, Vector3(20.0, 68.0, 8.0)],
			[dur, Vector3(0.0, 0.0, 0.0)],
		])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.04, 0.96, 1.04)],
		[0.12, Vector3(0.95, 1.08, 1.08)],
		[dur, Vector3(1.0, 1.0, 1.0)],
	])
	return a


static func _build_quadruped_idle(p: String) -> Animation:
	var a := Animation.new()
	a.length = 1.5
	a.loop_mode = Animation.LOOP_LINEAR
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.75, Vector3(0.0, 0.05, 0.0)],
		[1.5, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(0.0, -2.5, 0.0)],
		[0.75, Vector3(2.5, 2.5, 0.0)],
		[1.5, Vector3(0.0, -2.5, 0.0)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.0, 1.0, 1.0)],
		[0.75, Vector3(1.02, 0.98, 1.02)],
		[1.5, Vector3(1.0, 1.0, 1.0)],
	])
	return a


static func _build_quadruped_run(p: String) -> Animation:
	var a := Animation.new()
	a.length = 0.36
	a.loop_mode = Animation.LOOP_LINEAR
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.16, Vector3(0.0, 0.24, 0.08)],
		[0.36, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(14.0, 0.0, -3.5)],
		[0.16, Vector3(-13.0, 0.0, 3.5)],
		[0.36, Vector3(14.0, 0.0, -3.5)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.06, 0.9, 0.94)],
		[0.16, Vector3(0.94, 1.06, 1.1)],
		[0.36, Vector3(1.06, 0.9, 0.94)],
	])
	return a


static func _build_quadruped_attack(p: String) -> Animation:
	var a := Animation.new()
	a.length = 0.36
	a.loop_mode = Animation.LOOP_NONE
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, -0.06, -0.32)],
		[0.14, Vector3(0.0, 0.44, 0.72)],
		[0.25, Vector3(0.0, 0.0, 0.42)],
		[0.36, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(-14.0, 0.0, 0.0)],
		[0.14, Vector3(24.0, 0.0, 0.0)],
		[0.36, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.08, 0.84, 0.92)],
		[0.14, Vector3(0.92, 1.08, 1.14)],
		[0.36, Vector3(1.0, 1.0, 1.0)],
	])
	return a


static func _build_hit_react(p: String) -> Animation:
	var a := Animation.new()
	a.length = 0.18
	a.loop_mode = Animation.LOOP_NONE
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.06, Vector3(0.0, 0.08, -0.3)],
		[0.18, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.06, Vector3(-18.0, 0.0, 8.0)],
		[0.18, Vector3(0.0, 0.0, 0.0)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.0, 1.0, 1.0)],
		[0.06, Vector3(1.14, 0.88, 1.14)],
		[0.18, Vector3(1.0, 1.0, 1.0)],
	])
	return a


static func _build_humanoid_death(p: String) -> Animation:
	var a := Animation.new()
	a.length = 0.55
	a.loop_mode = Animation.LOOP_NONE
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.16, Vector3(0.0, 0.14, -0.34)],
		[0.45, Vector3(0.0, -0.22, -0.52)],
		[0.55, Vector3(0.0, -0.28, -0.52)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.16, Vector3(-26.0, 14.0, 0.0)],
		[0.45, Vector3(-92.0, 18.0, 6.0)],
		[0.55, Vector3(-88.0, 18.0, 6.0)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.0, 1.0, 1.0)],
		[0.55, Vector3(1.0, 0.9, 1.0)],
	])
	return a


static func _build_quadruped_death(p: String) -> Animation:
	var a := Animation.new()
	a.length = 0.52
	a.loop_mode = Animation.LOOP_NONE
	_add_vec3_track(a, p + ":position", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.15, Vector3(0.0, 0.18, -0.25)],
		[0.52, Vector3(0.0, -0.28, -0.3)],
	])
	_add_vec3_track(a, p + ":rotation_degrees", [
		[0.0, Vector3(0.0, 0.0, 0.0)],
		[0.15, Vector3(-16.0, 0.0, 28.0)],
		[0.52, Vector3(-8.0, 0.0, 92.0)],
	])
	_add_vec3_track(a, p + ":scale", [
		[0.0, Vector3(1.0, 1.0, 1.0)],
		[0.52, Vector3(0.95, 0.92, 0.98)],
	])
	return a
