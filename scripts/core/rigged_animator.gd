class_name RiggedAnimator
extends RefCounted

const SOFT_PARTICLE_SHADER := preload("res://shaders/soft_particle.gdshader")
const HUMANOID_ATTACK_DONOR := "res://art/anims/humanoid_idle/rig.glb"
const HUMANOID_DEATH_DONOR := "res://art/anims/humanoid_death/rig.glb"
const WOLF_WALK_DONOR := "res://art/rigged/shadow_wolf/walk.glb"

static var _donor_cache: Dictionary = {} # path -> Dictionary of clip_name -> Animation


static func setup_humanoid(rig_root: Node3D) -> AnimationPlayer:
	var anim_player := _find_animation_player(rig_root)
	var skel := _find_skeleton(rig_root)
	if anim_player == null or skel == null:
		return anim_player

	var target_skel_path := _get_skeleton_track_prefix(anim_player, skel)
	var lib := _ensure_default_library(anim_player)

	# Normalize built-in Idle / Walk / Run clips to loop cleanly
	for clip_name in anim_player.get_animation_list():
		var anim := anim_player.get_animation(clip_name)
		if anim == null:
			continue
		var lower := clip_name.to_lower()
		if lower.contains("idle") or lower.contains("run") or lower.contains("walk"):
			anim.loop_mode = Animation.LOOP_LINEAR
		else:
			anim.loop_mode = Animation.LOOP_NONE

	# Ensure Attack clip exists (donor from Swordsman Hero fal-meshy rig)
	if not anim_player.has_animation("Attack"):
		var donor_attack := _extract_donor_clip(HUMANOID_ATTACK_DONOR, "Attack")
		if donor_attack:
			var retargeted := _retarget_clip(donor_attack, target_skel_path, false, false)
			lib.add_animation("Attack", retargeted)

	# Ensure Death clip exists (donor from Hero Etherien fal-meshy rig)
	if not anim_player.has_animation("Death"):
		var donor_dead := _extract_donor_clip(HUMANOID_DEATH_DONOR, "Dead")
		if donor_dead:
			var retargeted := _retarget_clip(donor_dead, target_skel_path, false, true)
			lib.add_animation("Death", retargeted)

	# Ensure Run clip exists
	if not anim_player.has_animation("Run"):
		var donor_run := _extract_donor_clip(HUMANOID_ATTACK_DONOR, "Run")
		if donor_run:
			var retargeted := _retarget_clip(donor_run, target_skel_path, true, false)
			lib.add_animation("Run", retargeted)

	# Ensure Idle clip exists
	if not anim_player.has_animation("Idle"):
		var donor_idle := _extract_donor_clip(HUMANOID_ATTACK_DONOR, "Idle")
		if donor_idle:
			var retargeted := _retarget_clip(donor_idle, target_skel_path, true, false)
			lib.add_animation("Idle", retargeted)

	return anim_player


static func setup_wolf(rig_root: Node3D) -> AnimationPlayer:
	var anim_player := _find_animation_player(rig_root)
	var skel := _find_skeleton(rig_root)
	if anim_player == null or skel == null:
		return anim_player

	var target_skel_path := _get_skeleton_track_prefix(anim_player, skel)
	var lib := _ensure_default_library(anim_player)

	# Map existing running clip -> "Run"
	for clip_name in anim_player.get_animation_list():
		var anim := anim_player.get_animation(clip_name)
		if anim == null:
			continue
		anim.loop_mode = Animation.LOOP_LINEAR
		if clip_name.to_lower().contains("run") and not anim_player.has_animation("Run"):
			var dup := anim.duplicate(true) as Animation
			dup.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation("Run", dup)

	# Load walking clip from walk.glb -> "Walk" and slow idle fallback -> "Idle"
	if not anim_player.has_animation("Walk"):
		var donor_walk := _extract_first_donor_clip(WOLF_WALK_DONOR)
		if donor_walk:
			var walk_clip := _retarget_clip(donor_walk, target_skel_path, true, false)
			lib.add_animation("Walk", walk_clip)
			if not anim_player.has_animation("Idle"):
				var idle_clip := walk_clip.duplicate(true) as Animation
				idle_clip.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation("Idle", idle_clip)

	return anim_player


static func attach_weapon_to_hand(rig_root: Node3D, weapon_node: Node3D, bone_name: String = "RightHand") -> void:
	var skel := _find_skeleton(rig_root)
	if skel == null or weapon_node == null:
		return
	var bone_idx := skel.find_bone(bone_name)
	if bone_idx == -1:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "WeaponAttachment_" + bone_name
	ba.bone_name = bone_name
	skel.add_child(ba)
	ba.add_child(weapon_node)


static func build_flame_sword() -> Node3D:
	var sword := Node3D.new()
	sword.name = "FlameGreatsword"

	var hilt_mat := StandardMaterial3D.new()
	hilt_mat.albedo_color = Color(0.84, 0.66, 0.28)
	hilt_mat.metallic = 0.9
	hilt_mat.roughness = 0.24

	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_color = Color(0.75, 0.88, 1.0)
	blade_mat.metallic = 0.85
	blade_mat.roughness = 0.16
	blade_mat.emission_enabled = true
	blade_mat.emission = Color(0.24, 0.72, 1.0)
	blade_mat.emission_energy_multiplier = 2.4

	var guard := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(34.0, 5.0, 7.0) # Armature scale is 0.01 -> 0.34m wide
	guard.mesh = gm
	guard.position = Vector3(0.0, 12.0, 0.0)
	guard.material_override = hilt_mat
	sword.add_child(guard)

	var blade := MeshInstance3D.new()
	blade.name = "BladeMesh"
	var bm := BoxMesh.new()
	bm.size = Vector3(9.5, 118.0, 3.2) # ~1.18m long greatsword blade
	blade.mesh = bm
	blade.position = Vector3(0.0, 72.0, 0.0)
	blade.material_override = blade_mat
	sword.add_child(blade)

	var glow := OmniLight3D.new()
	glow.name = "BladeLight"
	glow.position = Vector3(0.0, 80.0, 0.0)
	glow.light_color = Color(0.32, 0.8, 1.0)
	glow.light_energy = 1.4
	glow.omni_range = 3.8
	sword.add_child(glow)

	sword.position = Vector3(0.0, 10.0, 2.0)
	sword.rotation_degrees = Vector3(88.0, 0.0, -8.0)
	return sword


static func update_sword_glow(sword_root: Node3D, weapon_element: String, upgrade_level: int) -> void:
	if sword_root == null or not is_instance_valid(sword_root):
		return
	var blade := sword_root.get_node_or_null("BladeMesh") as MeshInstance3D
	var glow := sword_root.get_node_or_null("BladeLight") as OmniLight3D

	var col := Color(0.24, 0.72, 1.0)
	var base_col := Color(0.75, 0.88, 1.0)
	match weapon_element:
		"fire":
			col = Color(1.0, 0.38, 0.06)
			base_col = Color(1.0, 0.78, 0.52)
		"cold":
			col = Color(0.2, 0.88, 1.0)
			base_col = Color(0.82, 0.96, 1.0)
		"lightning":
			col = Color(0.55, 0.42, 1.0)
			base_col = Color(0.84, 0.82, 1.0)
		"blood":
			col = Color(0.95, 0.1, 0.24)
			base_col = Color(1.0, 0.65, 0.68)
		"iron":
			col = Color(0.95, 0.78, 0.34)
			base_col = Color(0.96, 0.92, 0.78)
		_:
			if upgrade_level >= 5:
				col = Color(1.0, 0.72, 0.22)
				base_col = Color(1.0, 0.92, 0.76)

	var energy := 1.4 + float(upgrade_level) * 0.38 + (1.2 if weapon_element != "" else 0.0)
	if blade and blade.material_override is StandardMaterial3D:
		var mat := blade.material_override as StandardMaterial3D
		mat.albedo_color = base_col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = energy
	if glow:
		glow.light_color = col
		glow.light_energy = 1.2 + float(upgrade_level) * 0.25 + (0.9 if weapon_element != "" else 0.0)
		glow.omni_range = 3.8 + float(upgrade_level) * 0.25


static func build_skeleton_blade() -> Node3D:
	var sword := Node3D.new()
	sword.name = "CryptBlade"

	var rust_mat := StandardMaterial3D.new()
	rust_mat.albedo_color = Color(0.45, 0.36, 0.32)
	rust_mat.metallic = 0.72
	rust_mat.roughness = 0.52

	var guard := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(24.0, 4.0, 5.0)
	guard.mesh = gm
	guard.position = Vector3(0.0, 10.0, 0.0)
	guard.material_override = rust_mat
	sword.add_child(guard)

	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(7.0, 88.0, 2.5)
	blade.mesh = bm
	blade.position = Vector3(0.0, 56.0, 0.0)
	blade.material_override = rust_mat
	sword.add_child(blade)

	sword.rotation_degrees = Vector3(84.0, 0.0, 0.0)
	return sword


static func attach_footstep_dust(owner_node: Node3D, tint: Color = Color(0.36, 0.48, 0.65, 0.42)) -> GPUParticles3D:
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


static func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


static func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


static func _get_skeleton_track_prefix(anim_player: AnimationPlayer, skel: Skeleton3D) -> String:
	var root_node := anim_player.get_node_or_null(anim_player.root_node)
	if root_node == null:
		root_node = anim_player.get_parent()
	if root_node:
		return str(root_node.get_path_to(skel))
	return "Armature/Skeleton3D"


static func _ensure_default_library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if anim_player.has_animation_library(""):
		var lib := anim_player.get_animation_library("")
		var dup_lib := lib.duplicate(true) as AnimationLibrary
		anim_player.remove_animation_library("")
		anim_player.add_animation_library("", dup_lib)
		return dup_lib
	var new_lib := AnimationLibrary.new()
	anim_player.add_animation_library("", new_lib)
	return new_lib


static func _load_donor_clips(glb_path: String) -> Dictionary:
	if _donor_cache.has(glb_path):
		return _donor_cache[glb_path]
	var result: Dictionary = {}
	var packed: Resource = load(glb_path)
	if packed is PackedScene:
		var inst: Node = (packed as PackedScene).instantiate()
		var ap := _find_animation_player(inst)
		if ap:
			for cname in ap.get_animation_list():
				var anim := ap.get_animation(cname)
				if anim:
					result[cname] = anim.duplicate(true)
		inst.free()
	_donor_cache[glb_path] = result
	return result


static func _extract_donor_clip(glb_path: String, clip_name: String) -> Animation:
	var clips := _load_donor_clips(glb_path)
	if clips.has(clip_name):
		return clips[clip_name]
	for k in clips.keys():
		if str(k).to_lower().contains(clip_name.to_lower()):
			return clips[k]
	return null


static func _extract_first_donor_clip(glb_path: String) -> Animation:
	var clips := _load_donor_clips(glb_path)
	for k in clips.keys():
		return clips[k]
	return null


static func _retarget_clip(src: Animation, target_skel_prefix: String, loop: bool, keep_position_tracks: bool) -> Animation:
	var out := Animation.new()
	out.length = src.length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	out.step = src.step

	for i in range(src.get_track_count()):
		var ttype := src.track_get_type(i)
		var orig_path := str(src.track_get_path(i))
		var colon_idx := orig_path.find(":")
		if colon_idx == -1:
			continue
		var bone_part := orig_path.substr(colon_idx) # e.g. ":Hips"
		# For retargeted clips across slightly different bone lengths, keep rotation tracks (and optionally Hips pos for Death)
		if ttype == Animation.TYPE_POSITION_3D:
			if not keep_position_tracks:
				continue
			if bone_part != ":Hips":
				continue
		elif ttype == Animation.TYPE_SCALE_3D:
			continue

		var dst_idx := out.add_track(ttype)
		out.track_set_path(dst_idx, NodePath(target_skel_prefix + bone_part))
		out.track_set_interpolation_type(dst_idx, src.track_get_interpolation_type(i))
		for k in range(src.track_get_key_count(i)):
			var kt := src.track_get_key_time(i, k)
			var kv = src.track_get_key_value(i, k)
			out.track_insert_key(dst_idx, kt, kv)

	return out


# === ARMOR VISUALS: character look follows equipped armor ===
static func _armor_theme(item: Dictionary) -> Dictionary:
	var iid := str(item.get("id", "")).to_lower()
	var rar := str(item.get("rarity", "common"))
	# tint multiplies the white armor texture; accent drives gem/pauldrons/glow
	if iid.contains("blood"):
		return {"tint": Color(0.74, 0.36, 0.38), "accent": Color(1.0, 0.2, 0.28)}
	if iid.contains("frost") or iid.contains("ice"):
		return {"tint": Color(0.62, 0.85, 1.05), "accent": Color(0.35, 0.9, 1.0)}
	if iid.contains("ember") or iid.contains("flame"):
		return {"tint": Color(0.92, 0.56, 0.36), "accent": Color(1.0, 0.5, 0.12)}
	if iid.contains("obsidian") or iid.contains("abyss"):
		return {"tint": Color(0.46, 0.4, 0.64), "accent": Color(0.72, 0.4, 1.0)}
	if iid.contains("sovereign") or iid.contains("sanctuary"):
		return {"tint": Color(1.05, 0.88, 0.5), "accent": Color(1.0, 0.8, 0.3)}
	if iid.contains("shadow") or iid.contains("dusk") or iid.contains("crypt") or iid.contains("grave"):
		return {"tint": Color(0.58, 0.66, 0.78), "accent": Color(0.4, 0.95, 0.8)}
	if iid.contains("storm"):
		return {"tint": Color(0.5, 0.62, 0.95), "accent": Color(0.6, 0.55, 1.0)}
	if iid.contains("iron") or iid.contains("steel"):
		return {"tint": Color(0.72, 0.74, 0.78), "accent": Color(0.85, 0.88, 0.95)}
	match rar:
		"legendary":
			return {"tint": Color(1.0, 0.85, 0.55), "accent": Color(1.0, 0.78, 0.3)}
		"epic":
			return {"tint": Color(0.72, 0.58, 0.95), "accent": Color(0.78, 0.45, 1.0)}
		"rare":
			return {"tint": Color(0.62, 0.78, 1.0), "accent": Color(0.4, 0.75, 1.0)}
	return {"tint": Color(0.92, 0.9, 0.86), "accent": Color(0.8, 0.8, 0.8)}


static func _decor_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _attach_decor(skel: Skeleton3D, bone: String, node: Node3D) -> void:
	if skel.find_bone(bone) == -1:
		node.queue_free()
		return
	var ba := BoneAttachment3D.new()
	ba.name = "ArmorDecor_" + bone
	ba.bone_name = bone
	skel.add_child(ba)
	ba.add_child(node)


static func apply_armor_visual(rig_root: Node3D, equipped: Dictionary) -> void:
	if rig_root == null:
		return
	var skel := _find_skeleton(rig_root)
	if skel == null:
		return
	var chest: Dictionary = equipped.get("chest", {}) if equipped.get("chest", {}) is Dictionary else {}
	var helm: Dictionary = equipped.get("helmet", {}) if equipped.get("helmet", {}) is Dictionary else {}
	var shoulders: Dictionary = equipped.get("shoulders", {}) if equipped.get("shoulders", {}) is Dictionary else {}
	var theme := _armor_theme(chest)
	var tint: Color = theme["tint"]
	var accent: Color = theme["accent"]
	var chest_rar := str(chest.get("rarity", ""))
	var order := {"": 0, "common": 1, "rare": 2, "epic": 3, "legendary": 4}

	# Tint the armor mesh (white texture takes the tint well); keep weapon untouched
	for node in skel.get_children():
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			for s in range(maxi(mi.mesh.get_surface_count(), 1)):
				var src: Material = mi.get_surface_override_material(s)
				if src == null and mi.mesh:
					src = mi.mesh.surface_get_material(s)
				if src is BaseMaterial3D:
					var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
					mat.albedo_color = tint
					mat.emission_enabled = true
					mat.emission = tint
					mat.emission_energy_multiplier = 0.22
					mi.set_surface_override_material(s, mat)

	# Clear previous decorations
	for node in skel.get_children():
		if str(node.name).begins_with("ArmorDecor_"):
			node.queue_free()

	if chest.is_empty():
		return

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = accent
	accent_mat.metallic = 0.85
	accent_mat.roughness = 0.22
	accent_mat.emission_enabled = true
	accent_mat.emission = accent
	accent_mat.emission_energy_multiplier = 1.05 if int(order.get(chest_rar, 0)) >= 3 else 0.7

	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(tint.r * 0.75, tint.g * 0.75, tint.b * 0.8)
	plate_mat.metallic = 0.9
	plate_mat.roughness = 0.3

	# Chest gem + glow (rare and above), bigger/brighter with rarity
	if int(order.get(chest_rar, 0)) >= 2:
		var gem_root := Node3D.new()
		var gem := SphereMesh.new()
		var gr := 2.0 + float(int(order.get(chest_rar, 0))) * 0.55
		gem.radius = gr
		gem.height = gr * 2.0
		_decor_mesh(gem_root, gem, Vector3(0, -2, 13), Vector3.ZERO, accent_mat)
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, -2, 19)
		glow.light_color = accent
		glow.light_energy = 0.55 + float(int(order.get(chest_rar, 0))) * 0.22
		glow.omni_range = 2.6
		gem_root.add_child(glow)
		_attach_decor(skel, "Spine", gem_root)

	# Pauldrons when shoulders equipped (or epic+ chest): scaled spheres + spike on epic+
	var sh_rar := str(shoulders.get("rarity", ""))
	if not shoulders.is_empty() or int(order.get(chest_rar, 0)) >= 3:
		var big := int(order.get(sh_rar, 0)) >= 3 or int(order.get(chest_rar, 0)) >= 4
		for bone in ["LeftArm", "RightArm"]:
			var root := Node3D.new()
			var dome := SphereMesh.new()
			dome.radius = 11.5 if big else 9.5
			dome.height = (11.5 if big else 9.5) * 1.5
			var mi := _decor_mesh(root, dome, Vector3(0, 4, 0), Vector3.ZERO, plate_mat)
			mi.scale = Vector3(1.2, 0.62, 1.2)
			if big:
				var spike := CylinderMesh.new()
				spike.top_radius = 0.4
				spike.bottom_radius = 3.4
				spike.height = 16.0
				_decor_mesh(root, spike, Vector3(0, 12, 0), Vector3(0, 0, 12 if bone == "LeftArm" else -12), accent_mat)
			_attach_decor(skel, bone, root)

	# Helmet horns on epic/legendary helmets
	if int(order.get(str(helm.get("rarity", "")), 0)) >= 3:
		var root := Node3D.new()
		for side in [-1.0, 1.0]:
			var horn := CylinderMesh.new()
			horn.top_radius = 0.3
			horn.bottom_radius = 2.8
			horn.height = 18.0
			_decor_mesh(root, horn, Vector3(side * 8.0, 16, 2), Vector3(0, 0, side * -52.0), plate_mat)
		_attach_decor(skel, "Head", root)
