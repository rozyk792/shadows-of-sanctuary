class_name HeroPreviewViewport
extends PanelContainer

@export var auto_rotate_speed: float = 0.22
@export var camera_distance: float = 4.95
@export var camera_height: float = 1.48
@export var look_target_y: float = 0.98
@export var show_hint: bool = true

var _viewport: SubViewport
var _turntable: Node3D
var _rune_ring: MeshInstance3D
var _hero_instance: Node3D
var _dragging: bool = false
var _last_drag_x: float = 0.0
var _spin_velocity: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_frame_style()
	_build_preview()


func _apply_frame_style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.048, 0.075, 0.98)
	sb.border_color = Color(0.68, 0.54, 0.28, 0.92)
	sb.set_border_width_all(2)
	sb.border_width_top = 3
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	add_theme_stylebox_override("panel", sb)


func _build_preview() -> void:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(overlay)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(svc)

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.size = Vector2i(360, 460)
	svc.add_child(_viewport)

	var scene_root := Node3D.new()
	_viewport.add_child(scene_root)

	# Isolated moody dark-fantasy studio environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.032, 0.045, 0.072, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.32, 0.46, 1.0)
	env.ambient_light_energy = 0.82
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.1

	var we := WorldEnvironment.new()
	we.environment = env
	scene_root.add_child(we)

	# Warm golden key light (balanced so plate armor details pop without blowing out)
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.88, 0.72)
	key_light.light_energy = 0.95
	key_light.shadow_enabled = true
	key_light.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	scene_root.add_child(key_light)

	# Cool arcane blue rim light from behind-left
	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-1.8, 2.2, -1.6)
	rim_light.light_color = Color(0.26, 0.72, 1.0)
	rim_light.light_energy = 2.2
	rim_light.omni_range = 7.0
	scene_root.add_child(rim_light)

	# Pedestal rune glow uplight
	var rune_light := OmniLight3D.new()
	rune_light.position = Vector3(0.0, 0.45, 0.85)
	rune_light.light_color = Color(0.22, 0.74, 1.0)
	rune_light.light_energy = 1.35
	rune_light.omni_range = 4.5
	scene_root.add_child(rune_light)

	# Subtle warm side fill
	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(1.9, 1.6, 1.8)
	fill_light.light_color = Color(1.0, 0.68, 0.36)
	fill_light.light_energy = 0.85
	fill_light.omni_range = 6.0
	scene_root.add_child(fill_light)

	# Camera framing hero + stone rune pedestal
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, camera_height, camera_distance)
	scene_root.add_child(cam)
	cam.look_at(Vector3(0.0, look_target_y, 0.0), Vector3.UP)
	cam.current = true

	# Turntable carrying pedestal + hero
	_turntable = Node3D.new()
	_turntable.rotation.y = 0.24
	scene_root.add_child(_turntable)

	_build_stone_rune_pedestal(_turntable)

	var hero_scene: Variant = load("res://prefabs/player_warrior.tscn")
	if hero_scene is PackedScene:
		var inst: Node = (hero_scene as PackedScene).instantiate()
		if inst is Node3D:
			_hero_instance = inst as Node3D
			_hero_instance.set("preview_mode", true)
			_hero_instance.position = Vector3(0.0, 0.22, 0.0)
			_turntable.add_child(_hero_instance)

	if show_hint:
		var hint := Label.new()
		hint.text = "⟲ Przeciągnij, aby obrócić 3D"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.anchor_left = 0.0
		hint.anchor_right = 1.0
		hint.anchor_top = 1.0
		hint.anchor_bottom = 1.0
		hint.offset_top = -24
		hint.offset_bottom = -4
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", Color(0.66, 0.8, 0.94, 0.78))
		hint.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))
		hint.add_theme_constant_override("outline_size", 3)
		overlay.add_child(hint)


func _build_stone_rune_pedestal(parent_node: Node3D) -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.42, 0.46, 0.54, 1.0)
	var cobble_tex: Variant = load("res://art/textures/floor_cobble/img-a559dc12-b1e4-4fea-a63d-9d420fca8422-1789128506823-0_1789128506823_3nclicha.png")
	if cobble_tex is Texture2D:
		stone_mat.albedo_texture = cobble_tex
		stone_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)
	stone_mat.roughness = 0.78
	stone_mat.metallic = 0.14

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.24, 0.26, 0.32, 1.0)
	trim_mat.metallic = 0.55
	trim_mat.roughness = 0.42

	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.35, 0.84, 1.0, 1.0)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.2, 0.76, 1.0, 1.0)
	rune_mat.emission_energy_multiplier = 3.4

	# Lower wider stone base
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 1.08
	base_mesh.bottom_radius = 1.22
	base_mesh.height = 0.14
	base_mesh.radial_segments = 16
	base.mesh = base_mesh
	base.position = Vector3(0.0, 0.05, 0.0)
	base.material_override = stone_mat
	parent_node.add_child(base)

	# Upper octagonal altar slab
	var top_slab := MeshInstance3D.new()
	var slab_mesh := CylinderMesh.new()
	slab_mesh.top_radius = 0.88
	slab_mesh.bottom_radius = 0.96
	slab_mesh.height = 0.14
	slab_mesh.radial_segments = 12
	top_slab.mesh = slab_mesh
	top_slab.position = Vector3(0.0, 0.16, 0.0)
	top_slab.material_override = stone_mat
	parent_node.add_child(top_slab)

	# Forged iron rim collar
	var rim := MeshInstance3D.new()
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.86
	rim_mesh.outer_radius = 0.93
	rim.mesh = rim_mesh
	rim.position = Vector3(0.0, 0.22, 0.0)
	rim.material_override = trim_mat
	parent_node.add_child(rim)

	# Glowing arcane rune ring inlaid into pedestal top
	_rune_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.72
	ring_mesh.outer_radius = 0.76
	_rune_ring.mesh = ring_mesh
	_rune_ring.position = Vector3(0.0, 0.235, 0.0)
	_rune_ring.material_override = rune_mat
	parent_node.add_child(_rune_ring)

	# 8 carved glowing rune tablets inlaid around pedestal rim
	var rune_box := BoxMesh.new()
	rune_box.size = Vector3(0.11, 0.055, 0.04)
	for i in range(8):
		var ang := float(i) * (TAU / 8.0)
		var rnode := MeshInstance3D.new()
		rnode.mesh = rune_box
		rnode.material_override = rune_mat
		rnode.position = Vector3(sin(ang) * 0.94, 0.16, cos(ang) * 0.94)
		rnode.rotation.y = ang
		parent_node.add_child(rnode)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_last_drag_x = mb.position.x
			if _dragging:
				_spin_velocity = 0.0
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var dx := mm.position.x - _last_drag_x
		_last_drag_x = mm.position.x
		if _turntable:
			_turntable.rotate_y(dx * 0.014)
		_spin_velocity = dx * 0.045
		accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _turntable:
			_turntable.rotate_y(sd.relative.x * 0.015)
		_spin_velocity = sd.relative.x * 0.045
		accept_event()


func _process(dt: float) -> void:
	_time += dt
	if not is_visible_in_tree():
		return
	if _turntable:
		if not _dragging:
			if absf(_spin_velocity) > 0.002:
				_turntable.rotate_y(_spin_velocity * dt * 6.0)
				_spin_velocity = lerpf(_spin_velocity, 0.0, clampf(dt * 4.5, 0.0, 1.0))
			elif auto_rotate_speed != 0.0:
				_turntable.rotate_y(auto_rotate_speed * dt)
	if _rune_ring:
		var pulse := 0.97 + sin(_time * 2.6) * 0.03
		_rune_ring.scale = Vector3(pulse, 1.0, pulse)
