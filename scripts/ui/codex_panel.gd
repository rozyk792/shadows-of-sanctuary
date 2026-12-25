class_name CodexPanel
extends Control

signal closed

const SKELETON_RIG := "res://art/rigged/crypt_skeleton/rig.glb"
const WOLF_RIG := "res://art/rigged/shadow_wolf/run.glb"

var _active_section: String = "bestiary" # "bestiary" | "items"
var _selected_species: String = "enemy_skeleton_warrior"
var _selected_item_id: String = ""

var _tab_bestiary_btn: Button
var _tab_items_btn: Button
var _status_label: Label
var _section_bestiary: Control
var _section_items: Control

# Bestiary widgets
var _species_list: VBoxContainer
var _preview_turntable: Node3D
var _preview_rim_light: OmniLight3D
var _bestiary_title: Label
var _bestiary_stats: Label
var _bestiary_milestones: VBoxContainer

# Item Codex widgets
var _codex_header: Label
var _codex_grid: GridContainer
var _codex_detail_icon: TextureRect
var _codex_detail_title: Label
var _codex_detail_body: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	GameStateManager.subscribe_state(refresh)
	refresh()


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(refresh)


func _process(dt: float) -> void:
	if visible and _preview_turntable:
		_preview_turntable.rotate_y(dt * 0.55)


func _make_box(bg: Color, border: Color, radius: int = 8, bw: int = 2, pad_h: int = 10, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.border_width_top = bw + 1
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.04
	frame.anchor_right = 0.96
	frame.anchor_top = 0.04
	frame.anchor_bottom = 0.96
	frame.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.098, 0.985), Color(0.78, 0.62, 0.32, 0.96), 10, 2, 14, 12))
	add_child(frame)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	frame.add_child(root_v)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_v.add_child(header)

	var title := Label.new()
	title.text = "KODEKS SANKTUARIUM — BESTIARIUSZ I ZBIORY"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "  X  "
	close_btn.custom_minimum_size = Vector2(44, 34)
	close_btn.add_theme_stylebox_override("normal", _make_box(Color(0.36, 0.1, 0.1), Color(0.88, 0.56, 0.34), 6, 1))
	close_btn.pressed.connect(func():
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)

	# Section Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_v.add_child(tab_row)

	_tab_bestiary_btn = Button.new()
	_tab_bestiary_btn.text = "BESTIARIUSZ (MODELE 3D I PREMIE)"
	_tab_bestiary_btn.custom_minimum_size = Vector2(240, 36)
	_tab_bestiary_btn.add_theme_font_size_override("font_size", 13)
	_tab_bestiary_btn.pressed.connect(func(): _switch_section("bestiary"))
	tab_row.add_child(_tab_bestiary_btn)

	_tab_items_btn = Button.new()
	_tab_items_btn.text = "KODEKS ZESTAWÓW I RUN"
	_tab_items_btn.custom_minimum_size = Vector2(220, 36)
	_tab_items_btn.add_theme_font_size_override("font_size", 13)
	_tab_items_btn.pressed.connect(func(): _switch_section("items"))
	tab_row.add_child(_tab_items_btn)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.62, 0.94, 1.0))
	tab_row.add_child(_status_label)

	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body)

	_section_bestiary = _build_bestiary_section()
	_section_bestiary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_child(_section_bestiary)

	_section_items = _build_items_section()
	_section_items.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_section_items.visible = false
	body.add_child(_section_items)


func _build_bestiary_section() -> Control:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)

	# Left: Enemy list
	var left_p := PanelContainer.new()
	left_p.custom_minimum_size = Vector2(250, 0)
	left_p.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.42, 0.36, 0.25, 0.88), 8, 1))
	cols.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_p.add_child(lv)

	var lh := Label.new()
	lh.text = "GATUNKI I BOSSOWIE"
	lh.add_theme_font_size_override("font_size", 13)
	lh.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48))
	lv.add_child(lh)

	_species_list = VBoxContainer.new()
	_species_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_species_list.add_theme_constant_override("separation", 6)
	lv.add_child(_species_list)

	# Middle: 3D Enemy Model Showcase SubViewport
	var mid_p := PanelContainer.new()
	mid_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_p.add_theme_stylebox_override("panel", _make_box(Color(0.032, 0.042, 0.068, 0.98), Color(0.56, 0.46, 0.28, 0.9), 8, 2, 3, 3))
	cols.add_child(mid_p)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_p.add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(320, 420)
	svc.add_child(vp)

	var sroot := Node3D.new()
	vp.add_child(sroot)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.34, 0.46)
	env.ambient_light_energy = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	sroot.add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.9, 0.78)
	key.light_energy = 1.2
	key.rotation_degrees = Vector3(-32.0, 34.0, 0.0)
	sroot.add_child(key)

	_preview_rim_light = OmniLight3D.new()
	_preview_rim_light.position = Vector3(-1.5, 2.0, -1.2)
	_preview_rim_light.light_color = Color(0.75, 0.38, 1.0)
	_preview_rim_light.light_energy = 3.0
	_preview_rim_light.omni_range = 7.0
	sroot.add_child(_preview_rim_light)

	var cam := Camera3D.new()
	cam.fov = 38.0
	sroot.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.55, 4.35), Vector3(0.0, 1.0, 0.0), Vector3.UP)
	cam.current = true

	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.05
	pm.bottom_radius = 1.2
	pm.height = 0.2
	ped.mesh = pm
	ped.position = Vector3(0.0, 0.08, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.22, 0.25, 0.32)
	pmat.roughness = 0.78
	ped.material_override = pmat
	sroot.add_child(ped)

	_preview_turntable = Node3D.new()
	_preview_turntable.position = Vector3(0.0, 0.18, 0.0)
	sroot.add_child(_preview_turntable)

	# Right: Stats, Weaknesses & 10/50/100 Mastery Milestone Claims
	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.size_flags_stretch_ratio = 1.15
	right_p.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.48, 0.4, 0.26, 0.88), 8, 1))
	cols.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_p.add_child(rv)

	_bestiary_title = Label.new()
	_bestiary_title.add_theme_font_size_override("font_size", 19)
	_bestiary_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44))
	rv.add_child(_bestiary_title)

	_bestiary_stats = Label.new()
	_bestiary_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bestiary_stats.add_theme_font_size_override("font_size", 13)
	_bestiary_stats.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
	rv.add_child(_bestiary_stats)

	var mhdr := Label.new()
	mhdr.text = "PROGI MISTRZOSTWA ŁOWCY (10 / 50 / 100 ZABÓJSTW):"
	mhdr.add_theme_font_size_override("font_size", 12)
	mhdr.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	rv.add_child(mhdr)

	_bestiary_milestones = VBoxContainer.new()
	_bestiary_milestones.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bestiary_milestones.add_theme_constant_override("separation", 6)
	rv.add_child(_bestiary_milestones)

	return cols


func _build_items_section() -> Control:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)

	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.size_flags_stretch_ratio = 1.6
	left_p.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.42, 0.36, 0.25, 0.88), 8, 1))
	cols.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_p.add_child(lv)

	_codex_header = Label.new()
	_codex_header.add_theme_font_size_override("font_size", 14)
	_codex_header.add_theme_color_override("font_color", Color(0.96, 0.84, 0.48))
	lv.add_child(_codex_header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)

	_codex_grid = GridContainer.new()
	_codex_grid.columns = 6
	_codex_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_grid.add_theme_constant_override("h_separation", 8)
	_codex_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_codex_grid)

	# Right: Selected Codex Item Inspector
	var right_p := PanelContainer.new()
	right_p.custom_minimum_size = Vector2(280, 0)
	right_p.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.56, 0.46, 0.28, 0.9), 8, 1))
	cols.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_p.add_child(rv)

	var ico_c := CenterContainer.new()
	rv.add_child(ico_c)

	var ico_f := PanelContainer.new()
	ico_f.custom_minimum_size = Vector2(118, 118)
	ico_f.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.04, 0.06), Color(0.76, 0.62, 0.34), 10, 2, 4, 4))
	ico_c.add_child(ico_f)

	_codex_detail_icon = TextureRect.new()
	_codex_detail_icon.custom_minimum_size = Vector2(104, 104)
	_codex_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_codex_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_f.add_child(_codex_detail_icon)

	_codex_detail_title = Label.new()
	_codex_detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codex_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_codex_detail_title.add_theme_font_size_override("font_size", 16)
	rv.add_child(_codex_detail_title)

	_codex_detail_body = Label.new()
	_codex_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_codex_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_codex_detail_body.add_theme_font_size_override("font_size", 13)
	_codex_detail_body.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96))
	rv.add_child(_codex_detail_body)

	return cols


func _switch_section(sec: String) -> void:
	_active_section = sec
	_section_bestiary.visible = (sec == "bestiary")
	_section_items.visible = (sec == "items")
	refresh()


func _rebuild_3d_species_model(species_id: String) -> void:
	if _preview_turntable == null:
		return
	for ch in _preview_turntable.get_children():
		ch.queue_free()

	var info: Dictionary = GameStateManager.BESTIARY_DB.get(species_id, {})
	var accent: Color = info.get("accent", Color(0.5, 0.8, 1.0))
	if _preview_rim_light:
		_preview_rim_light.light_color = accent

	var is_wolf := (species_id == "enemy_shadow_beast")
	var rig_path := WOLF_RIG if is_wolf else SKELETON_RIG
	var res: Variant = load(rig_path)
	if res is PackedScene:
		var inst: Node = (res as PackedScene).instantiate()
		if inst is Node3D:
			var n := inst as Node3D
			var sc := 0.95 if is_wolf else (0.98 * clampf(float(info.get("scale", 1.0)), 1.0, 1.32))
			n.scale = Vector3(sc, sc, sc)
			_preview_turntable.add_child(n)
			var ap: AnimationPlayer = null
			if is_wolf:
				ap = RiggedAnimator.setup_wolf(n)
			else:
				ap = RiggedAnimator.setup_humanoid(n)
				RiggedAnimator.attach_weapon_to_hand(n, RiggedAnimator.build_skeleton_blade(), "RightHand")
			if ap and ap.has_animation("Idle"):
				ap.play("Idle")


func refresh() -> void:
	if not is_inside_tree():
		return
	var b_act := (_active_section == "bestiary")
	_tab_bestiary_btn.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.18, 0.08) if b_act else Color(0.08, 0.1, 0.14), Color(0.98, 0.78, 0.34) if b_act else Color(0.38, 0.42, 0.52), 6, 2 if b_act else 1))
	_tab_items_btn.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.18, 0.08) if not b_act else Color(0.08, 0.1, 0.14), Color(0.98, 0.78, 0.34) if not b_act else Color(0.38, 0.42, 0.52), 6, 2 if not b_act else 1))

	if _active_section == "bestiary":
		_refresh_bestiary()
	else:
		_refresh_items_codex()


func _refresh_bestiary() -> void:
	for ch in _species_list.get_children():
		ch.queue_free()

	for sp_v in GameStateManager.BESTIARY_ORDER:
		var sp_id: String = str(sp_v)
		var info: Dictionary = GameStateManager.BESTIARY_DB[sp_id]
		var entry := GameStateManager.get_bestiary_entry(sp_id)
		var kills := int(entry.get("kills", 0))
		var is_sel := (_selected_species == sp_id)
		var col: Color = info.get("accent", Color.WHITE)

		var btn := Button.new()
		btn.text = "%s\n[%s] • Pokonano: %d" % [str(info["name"]), str(info["tier"]), kills]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 52)
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", col if is_sel else Color(0.86, 0.9, 0.95))
		btn.add_theme_stylebox_override("normal", _make_box(Color(0.11, 0.13, 0.18) if is_sel else Color(0.06, 0.072, 0.102), Color(1.0, 0.9, 0.52) if is_sel else col, 6, 2 if is_sel else 1, 8, 6))
		btn.pressed.connect(func():
			_selected_species = sp_id
			_rebuild_3d_species_model(sp_id)
			_refresh_bestiary()
		)
		_species_list.add_child(btn)

	if _preview_turntable and _preview_turntable.get_child_count() == 0:
		_rebuild_3d_species_model(_selected_species)

	var sel_info: Dictionary = GameStateManager.BESTIARY_DB.get(_selected_species, GameStateManager.BESTIARY_DB["enemy_skeleton_warrior"])
	var sel_entry := GameStateManager.get_bestiary_entry(_selected_species)
	var sel_kills := int(sel_entry.get("kills", 0))
	var claimed: Array = sel_entry.get("claimedTiers", [])
	var cur_bonus := int(round(GameStateManager.get_bestiary_damage_bonus(_selected_species) * 100.0))

	_bestiary_title.text = "%s  [%s]" % [str(sel_info["name"]).to_upper(), str(sel_info["tier"])]
	_bestiary_title.add_theme_color_override("font_color", sel_info.get("accent", Color(1.0, 0.84, 0.44)))
	_bestiary_stats.text = (
		"%s\n\n" % str(sel_info["lore"]) +
		"Bazowe HP: %d   •   Obrażenia: %d   •   Pancerz: %d\n" % [int(sel_info["hp"]), int(sel_info["dmg"]), int(sel_info["armor"])] +
		"Słabość na żywioł: %s\n" % str(sel_info["weakness"]) +
		"Pokonano łącznie: %d   |   Aktywny bonus Łowcy: +%d%% OBR" % [sel_kills, cur_bonus]
	)

	for ch in _bestiary_milestones.get_children():
		ch.queue_free()

	for th_v in GameStateManager.BESTIARY_THRESHOLDS:
		var th: int = int(th_v)
		var is_claimed := false
		for c in claimed:
			if int(c) == th:
				is_claimed = true
				break
		var rub := int(GameStateManager.BESTIARY_REWARDS.get(th, 100))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_bestiary_milestones.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "Próg %d zabójstw (%d/%d) — +2%% OBR + %d Rubinów" % [th, mini(sel_kills, th), th, rub]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.65) if is_claimed else (Color(1.0, 0.88, 0.36) if sel_kills >= th else Color(0.76, 0.8, 0.88)))
		row.add_child(lbl)

		var cbtn := Button.new()
		cbtn.custom_minimum_size = Vector2(138, 32)
		cbtn.add_theme_font_size_override("font_size", 11)
		if is_claimed:
			cbtn.text = "✓ ODEBRANO"
			cbtn.disabled = true
			cbtn.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.14, 0.1), Color(0.35, 0.6, 0.42), 5, 1, 6, 4))
		elif sel_kills >= th:
			cbtn.text = "ODBIERZ NAGRODĘ"
			cbtn.add_theme_stylebox_override("normal", _make_box(Color(0.45, 0.24, 0.06), Color(1.0, 0.82, 0.28), 5, 2, 6, 4))
			cbtn.pressed.connect(func():
				var res := GameStateManager.claim_bestiary_tier(_selected_species, th)
				_status_label.text = str(res.get("msg", ""))
				refresh()
			)
		else:
			cbtn.text = "ZABLOKOWANE"
			cbtn.disabled = true
			cbtn.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.09, 0.12), Color(0.28, 0.32, 0.4), 5, 1, 6, 4))
		row.add_child(cbtn)


func _refresh_items_codex() -> void:
	for ch in _codex_grid.get_children():
		ch.queue_free()

	var all_items: Array = GameStateManager.items_db
	var disc_count := GameStateManager.get_discovered_count()
	_codex_header.text = "KODEKS ZESTAWÓW, BRONI I RUN  —  ODKRYTO: %d / %d" % [disc_count, all_items.size()]

	var selected_tpl: Dictionary = {}
	for it_v in all_items:
		if not (it_v is Dictionary):
			continue
		var tpl: Dictionary = it_v
		var tid := str(tpl.get("id", ""))
		if _selected_item_id == "":
			_selected_item_id = tid
		if tid == _selected_item_id:
			selected_tpl = tpl

		var unlocked := GameStateManager.is_item_discovered(tid)
		var rar := str(tpl.get("rarity", "common"))
		var rcol := InventorySystem.rarity_color(rar)
		var is_sel := (tid == _selected_item_id)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(74, 74)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		var border := Color(1.0, 0.94, 0.58) if is_sel else (rcol if unlocked else Color(0.22, 0.25, 0.32))
		var bg := Color(0.08, 0.09, 0.13) if unlocked else Color(0.035, 0.04, 0.055)
		btn.add_theme_stylebox_override("normal", _make_box(bg, border, 6, 2 if (unlocked or is_sel) else 1, 3, 3))
		btn.pressed.connect(func():
			_selected_item_id = tid
			_refresh_items_codex()
		)

		var icon_rect := TextureRect.new()
		icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 5
		icon_rect.offset_top = 5
		icon_rect.offset_right = -5
		icon_rect.offset_bottom = -5
		icon_rect.texture = InventorySystem.get_item_icon_texture(tpl)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Undiscovered items rendered as dark shadowy silhouettes!
		icon_rect.modulate = Color.WHITE if unlocked else Color(0.08, 0.09, 0.13, 0.85)
		btn.add_child(icon_rect)

		if not unlocked:
			var q := Label.new()
			q.text = "?"
			q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			q.add_theme_font_size_override("font_size", 22)
			q.add_theme_color_override("font_color", Color(0.45, 0.5, 0.62, 0.7))
			q.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(q)

		_codex_grid.add_child(btn)

	if not selected_tpl.is_empty():
		var tid := str(selected_tpl.get("id", ""))
		var unlocked := GameStateManager.is_item_discovered(tid)
		var rar := str(selected_tpl.get("rarity", "common"))
		var rcol := InventorySystem.rarity_color(rar)

		_codex_detail_icon.texture = InventorySystem.get_item_icon_texture(selected_tpl)
		_codex_detail_icon.modulate = Color.WHITE if unlocked else Color(0.08, 0.09, 0.13, 0.85)
		_codex_detail_title.text = str(selected_tpl.get("name", "")) if unlocked else "NIEODKRYTY PRZEDMIOT (???)"
		_codex_detail_title.add_theme_color_override("font_color", rcol if unlocked else Color(0.55, 0.6, 0.7))

		var lines: Array[String] = [
			"Rzadkość: %s" % InventorySystem.rarity_label_pl(rar),
			"Status: %s" % ("✓ ODKRYTO W KOLEKCJI" if unlocked else "🔒 NIEODKRYTY (zdobądź w lochu lub sklepie)"),
			"",
			"STATYSTYKI BAZOWE:",
		]
		for mod in selected_tpl.get("modifiers", []):
			if mod is Dictionary:
				var st := str((mod as Dictionary).get("stat", ""))
				var v := float((mod as Dictionary).get("value", 0.0))
				if st == "critChance" or st == "attackSpeed" or st == "lifeSteal" or st == "slowChance":
					lines.append("  • +%d%% %s" % [int(round(v * 100.0)), st])
				else:
					lines.append("  • +%d %s" % [int(round(v)), st])
		if selected_tpl.has("healAmount"):
			lines.append("  • Leczenie: +%d HP" % int(selected_tpl["healAmount"]))
		_codex_detail_body.text = "\n".join(lines)
