extends CanvasLayer

@export var portal_ring_path: NodePath = NodePath("../Sanctuary_Portal/PortalRuneGlow")
@export var portal_core_path: NodePath = NodePath("../Sanctuary_Portal/PortalVortex")

var _inventory_panel: InventoryPanel
var _codex_panel: CodexPanel
var _settings_panel: SettingsPanel
var _modal_overlay: Control
var _modal_title: Label
var _modal_content: VBoxContainer
var _currency_label: Label
var _daily_btn: Button
var _hero_meta_label: Label
var _career_label: Label

var _portal_ring: Node3D
var _portal_core: Node3D
var _time: float = 0.0


func _ready() -> void:
	layer = 10
	if int(GameStateManager.get_stats().get("currentHp", 0)) <= 0:
		GameStateManager.restore_full_vitals()
	_portal_ring = get_node_or_null(portal_ring_path)
	_portal_core = get_node_or_null(portal_core_path)
	_build_ui()
	GameStateManager.apply_settings_to_tree(get_tree())
	GameStateManager.subscribe_state(_refresh_header)
	_refresh_header()
	if bool(GameStateManager.get_daily_reward_state()["claimable"]):
		_open_daily_modal.call_deferred()


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(_refresh_header)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			_modal_overlay.visible = false
			if _inventory_panel:
				_inventory_panel.visible = false
			if _codex_panel:
				_codex_panel.visible = false
			if _settings_panel:
				_settings_panel.visible = false
		elif kc == KEY_I or kc == KEY_TAB:
			_open_inventory()
		elif kc == KEY_C:
			_open_characters_modal()
		elif kc == KEY_B:
			_open_shop_modal()
		elif kc == KEY_G:
			_open_portal_modal()
		elif kc == KEY_T:
			_open_inventory("talents")
		elif kc == KEY_K:
			_open_codex()
		elif kc == KEY_O:
			_open_settings()


func _process(dt: float) -> void:
	_time += dt
	GameStateManager.add_play_time(dt)
	if _portal_ring:
		var pulse := 1.0 + sin(_time * 2.4) * 0.025
		_portal_ring.scale = Vector3(pulse, pulse, 1.0)
	if _portal_core:
		var s := 1.0 + sin(_time * 3.0) * 0.035
		_portal_core.scale = Vector3(s, s, 1.0)


func _make_box(bg: Color, border: Color, radius: int = 8, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_top = border_w + 1
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb



var _serif: Font

func _serif_font() -> Font:
	if _serif == null:
		var f: Variant = load("res://art/fonts/serif_bold.ttf")
		if f is Font:
			_serif = f
	return _serif

func _ornament(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
	l.add_theme_constant_override("outline_size", 4)
	var sf := _serif_font()
	if sf:
		l.add_theme_font_override("font", sf)
	return l

func _glow_rect(col_center: Color, from: Vector2, to: Vector2) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([col_center, Color(col_center.r, col_center.g, col_center.b, col_center.a * 0.35), Color(col_center.r, col_center.g, col_center.b, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = from
	t.fill_to = to
	t.width = 512
	t.height = 288
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# === SIDE FOG VIGNETTE (denser dark fog at screen edges) ===
	var vignette := TextureRect.new()
	var vgrad := Gradient.new()
	vgrad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	vgrad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.01, 0.02, 0.04, 0.18), Color(0.002, 0.004, 0.012, 0.88)])
	var vtex := GradientTexture2D.new()
	vtex.gradient = vgrad
	vtex.fill = GradientTexture2D.FILL_RADIAL
	vtex.fill_from = Vector2(0.5, 0.45)
	vtex.fill_to = Vector2(1.05, 0.45)
	vtex.width = 512
	vtex.height = 288
	vignette.texture = vtex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(vignette)

	# === ATMOSPHERE: portal glow, bottom shade, rising embers ===
	root.add_child(_glow_rect(Color(0.25, 0.65, 1.0, 0.30), Vector2(0.56, 0.42), Vector2(1.0, 0.42)))
	root.add_child(_glow_rect(Color(0.85, 0.55, 0.18, 0.16), Vector2(0.5, 1.05), Vector2(1.05, 1.05)))
	var embers := CPUParticles2D.new()
	embers.amount = 42
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(640, 10)
	embers.position = Vector2(640, 730)
	embers.direction = Vector2(0, -1)
	embers.spread = 14.0
	embers.gravity = Vector2(0, -14)
	embers.initial_velocity_min = 16.0
	embers.initial_velocity_max = 42.0
	embers.scale_amount_min = 1.2
	embers.scale_amount_max = 2.6
	embers.color = Color(1.0, 0.72, 0.3, 0.75)
	root.add_child(embers)

	# === TOP TITLE BANNER (raised, on a soft dark gradient) ===
	var title_shade := TextureRect.new()
	var tgrad := Gradient.new()
	tgrad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	tgrad.colors = PackedColorArray([Color(0.01, 0.015, 0.03, 0.78), Color(0.01, 0.015, 0.03, 0.45), Color(0.01, 0.015, 0.03, 0.0)])
	var ttex := GradientTexture2D.new()
	ttex.gradient = tgrad
	ttex.fill = GradientTexture2D.FILL_LINEAR
	ttex.fill_from = Vector2(0.5, 0.0)
	ttex.fill_to = Vector2(0.5, 1.0)
	ttex.width = 64
	ttex.height = 192
	title_shade.texture = ttex
	title_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_shade.stretch_mode = TextureRect.STRETCH_SCALE
	title_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_shade.anchor_right = 1.0
	title_shade.offset_bottom = 185
	root.add_child(title_shade)

	var top_vbox := VBoxContainer.new()
	top_vbox.anchor_left = 0.06
	top_vbox.anchor_right = 0.94
	top_vbox.offset_top = 64
	top_vbox.offset_bottom = 190
	top_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_vbox.add_theme_constant_override("separation", 8)
	root.add_child(top_vbox)

	var title := Label.new()
	title.text = "SHADOWS OF SANCTUARY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.99, 0.87, 0.55))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.98))
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 3)
	top_vbox.add_child(_ornament("◆ ───────── ◆", 13, Color(0.85, 0.68, 0.38, 0.95)))
	top_vbox.add_child(title)
	var _sf := _serif_font()
	if _sf:
		title.add_theme_font_override("font", _sf)

	# Subtitle on its own dark strip, clear of the portal arch and torches
	var sub_center := CenterContainer.new()
	top_vbox.add_child(sub_center)
	var sub_strip := PanelContainer.new()
	sub_strip.add_theme_stylebox_override("panel", _make_box(Color(0.01, 0.02, 0.04, 0.55), Color(0.78, 0.62, 0.34, 0.0), 2, 1))
	sub_center.add_child(sub_strip)
	var subtitle := Label.new()
	subtitle.text = "MROCZNE SANKTUARIUM  •  ISOMETRIC ACTION RPG"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.84, 0.96, 0.96))
	sub_strip.add_child(subtitle)
	top_vbox.add_child(_ornament("─ ◆ ─", 12, Color(0.85, 0.68, 0.38, 0.9)))

	# === TOP-LEFT HERO STATUS + CAREER RECORDS ===
	var tl_box := VBoxContainer.new()
	tl_box.position = Vector2(22, 18)
	tl_box.add_theme_constant_override("separation", 6)
	root.add_child(tl_box)

	var hero_panel := PanelContainer.new()
	hero_panel.add_theme_stylebox_override("panel", _make_box(Color(0.02, 0.03, 0.055, 0.72), Color(0.72, 0.57, 0.32, 0.85), 3, 1))
	tl_box.add_child(hero_panel)

	_hero_meta_label = Label.new()
	_hero_meta_label.add_theme_font_size_override("font_size", 14)
	_hero_meta_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	hero_panel.add_child(_hero_meta_label)

	var career_panel := PanelContainer.new()
	career_panel.add_theme_stylebox_override("panel", _make_box(Color(0.015, 0.025, 0.045, 0.5), Color(0.55, 0.48, 0.32, 0.35), 3, 1))
	tl_box.add_child(career_panel)

	_career_label = Label.new()
	_career_label.add_theme_font_size_override("font_size", 10)
	_career_label.add_theme_color_override("font_color", Color(0.72, 0.8, 0.9, 0.92))
	career_panel.add_child(_career_label)

	# === TOP-RIGHT CURRENCIES + SETTINGS GEAR BUTTON ===
	var tr_row := HBoxContainer.new()
	tr_row.anchor_left = 1.0
	tr_row.anchor_right = 1.0
	tr_row.offset_left = -545
	tr_row.offset_right = -18
	tr_row.offset_top = 18
	tr_row.offset_bottom = 64
	tr_row.alignment = BoxContainer.ALIGNMENT_END
	tr_row.add_theme_constant_override("separation", 8)
	root.add_child(tr_row)

	var cur_panel := PanelContainer.new()
	cur_panel.add_theme_stylebox_override("panel", _make_box(Color(0.02, 0.03, 0.055, 0.72), Color(0.72, 0.57, 0.32, 0.85), 3, 1))
	tr_row.add_child(cur_panel)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_currency_label.add_theme_font_size_override("font_size", 13)
	_currency_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	cur_panel.add_child(_currency_label)

	var gear_btn := Button.new()
	gear_btn.text = "⚙"
	gear_btn.tooltip_text = "Ustawienia [O]"
	gear_btn.custom_minimum_size = Vector2(46, 44)
	gear_btn.add_theme_font_size_override("font_size", 20)
	gear_btn.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62))
	gear_btn.add_theme_stylebox_override("normal", _make_box(Color(0.09, 0.11, 0.16, 0.94), Color(0.7, 0.56, 0.32, 0.92), 8, 2))
	gear_btn.add_theme_stylebox_override("hover", _make_box(Color(0.15, 0.18, 0.25, 0.98), Color(0.95, 0.8, 0.44, 1.0), 8, 2))
	gear_btn.pressed.connect(_open_settings)
	_daily_btn = Button.new()
	_daily_btn.text = "◆ NAGRODA"
	_daily_btn.custom_minimum_size = Vector2(128, 44)
	_daily_btn.add_theme_font_size_override("font_size", 14)
	_daily_btn.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_daily_btn.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.2, 0.3, 0.95), Color(0.45, 0.85, 1.0), 8, 2))
	_daily_btn.add_theme_stylebox_override("hover", _make_box(Color(0.14, 0.32, 0.44, 0.98), Color(0.65, 0.92, 1.0), 8, 2))
	_daily_btn.pressed.connect(_open_daily_modal)
	tr_row.add_child(_daily_btn)
	tr_row.add_child(gear_btn)

	# === BOTTOM ACTION BAR ===
	var bottom_bar := PanelContainer.new()
	bottom_bar.anchor_left = 0.06
	bottom_bar.anchor_right = 0.94
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = -122
	bottom_bar.offset_bottom = -20
	bottom_bar.add_theme_stylebox_override("panel", _make_box(Color(0.01, 0.015, 0.03, 0.42), Color(0.78, 0.62, 0.34, 0.55), 3, 1))
	root.add_child(bottom_bar)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	bottom_bar.add_child(btn_row)

	var btn_defs := [
		{"id": "btn_characters", "label": "POSTACIE", "primary": false, "cb": _open_characters_modal},
		{"id": "btn_inventory", "label": "EKWIPUNEK", "primary": false, "cb": _open_inventory},
		{"id": "btn_play", "label": "GRAJ", "primary": true, "cb": _open_portal_modal},
		{"id": "btn_codex", "label": "KODEKS", "primary": false, "cb": _open_codex},
		{"id": "btn_shop", "label": "SKLEP", "primary": false, "cb": _open_shop_modal},
	]

	for bdef in btn_defs:
		var btn := Button.new()
		btn.name = bdef["id"]
		btn.text = bdef["label"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(238, 76) if bdef["primary"] else Vector2(168, 62)
		btn.add_theme_font_size_override("font_size", 30 if bdef["primary"] else 17)
		btn.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
		btn.add_theme_constant_override("outline_size", 4)
		if bdef["primary"]:
			btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88))
			btn.add_theme_stylebox_override("normal", _make_box(Color(0.34, 0.07, 0.06, 0.98), Color(1.0, 0.76, 0.34, 1.0), 3, 3))
			btn.add_theme_stylebox_override("hover", _make_box(Color(0.5, 0.11, 0.08, 1.0), Color(1.0, 0.88, 0.5, 1.0), 3, 3))
			btn.add_theme_stylebox_override("pressed", _make_box(Color(0.24, 0.05, 0.045, 1.0), Color(1.0, 0.7, 0.3, 1.0), 3, 3))
		else:
			btn.add_theme_color_override("font_color", Color(0.88, 0.82, 0.7))
			btn.add_theme_color_override("font_hover_color", Color(0.99, 0.92, 0.76))
			btn.add_theme_stylebox_override("normal", _make_box(Color(0.03, 0.04, 0.07, 0.92), Color(0.66, 0.53, 0.3, 0.9), 3, 1))
			btn.add_theme_stylebox_override("hover", _make_box(Color(0.07, 0.09, 0.15, 0.98), Color(0.98, 0.8, 0.46, 1.0), 3, 2))
			btn.add_theme_stylebox_override("pressed", _make_box(Color(0.02, 0.03, 0.055, 1.0), Color(0.8, 0.64, 0.36, 1.0), 3, 1))
		var _bsf := _serif_font()
		if _bsf:
			btn.add_theme_font_override("font", _bsf)
		if bdef["primary"]:
			btn.text = "◆  " + str(bdef["label"]) + "  ◆"
		btn.mouse_entered.connect(func(): btn.modulate = Color(1.18, 1.14, 1.05))
		btn.mouse_exited.connect(func(): btn.modulate = Color.WHITE)
		btn.pressed.connect(bdef["cb"])
		btn_row.add_child(btn)

	# === GENERIC MODAL (POSTACIE / SKLEP) ===
	_modal_overlay = Control.new()
	_modal_overlay.visible = false
	_modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_modal_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.add_child(dim)

	var modal_frame := PanelContainer.new()
	modal_frame.anchor_left = 0.12
	modal_frame.anchor_right = 0.88
	modal_frame.anchor_top = 0.1
	modal_frame.anchor_bottom = 0.88
	modal_frame.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.09, 0.12, 0.98), Color(0.76, 0.6, 0.32, 0.96), 10, 2))
	_modal_overlay.add_child(modal_frame)

	var m_vbox := VBoxContainer.new()
	m_vbox.add_theme_constant_override("separation", 12)
	modal_frame.add_child(m_vbox)

	var m_header := HBoxContainer.new()
	m_vbox.add_child(m_header)

	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title.add_theme_font_size_override("font_size", 24)
	_modal_title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48))
	m_header.add_child(_modal_title)

	var m_close := Button.new()
	m_close.text = "  X  "
	m_close.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.1, 0.1), Color(0.84, 0.56, 0.32), 6, 1))
	m_close.pressed.connect(func(): _modal_overlay.visible = false)
	m_header.add_child(m_close)

	_modal_content = VBoxContainer.new()
	_modal_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_content.add_theme_constant_override("separation", 12)
	m_vbox.add_child(_modal_content)

	# === FULL INVENTORY, CODEX & SETTINGS OVERLAYS ===
	_inventory_panel = InventoryPanel.new()
	_inventory_panel.visible = false
	root.add_child(_inventory_panel)

	_codex_panel = CodexPanel.new()
	_codex_panel.visible = false
	root.add_child(_codex_panel)

	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	root.add_child(_settings_panel)


func _refresh_header() -> void:
	if _daily_btn:
		_daily_btn.text = "◆ NAGRODA" if bool(GameStateManager.get_daily_reward_state()["claimable"]) else "NAGRODA ✓"
	var save := GameStateManager.get_save_data()
	var stats := GameStateManager.get_stats()
	var career := GameStateManager.get_career_stats()
	if _hero_meta_label:
		_hero_meta_label.text = "%s  •  Wojownik Cienia  •  Poz. %d  |  HP: %d  •  OBR: %d" % [
			str(save.get("playerName", "VALERIAN")),
			int(stats.get("level", 1)),
			int(stats.get("maxHp", 500)),
			int(stats.get("baseDamage", 80)),
		]
	if _career_label:
		_career_label.text = "REKORDY: Świat %d • Fala %d | Zabójstwa: %d | Kryt: %d | %s" % [
			int(career.get("highestWorld", 1)),
			int(career.get("highestWave", 1)),
			int(career.get("totalKills", 0)),
			int(career.get("biggestCrit", 0)),
			GameStateManager.format_play_time(),
		]
	if _currency_label:
		_currency_label.text = "Złoto: %d  |  Rubiny: %d  |  Odłamki: %d" % [
			int(save.get("gold", 0)),
			int(save.get("rubies", 0)),
			int(save.get("shards", 0)),
		]


func _clear_modal_content() -> void:
	if _inventory_panel:
		_inventory_panel.visible = false
	if _codex_panel:
		_codex_panel.visible = false
	if _settings_panel:
		_settings_panel.visible = false
	for child in _modal_content.get_children():
		child.queue_free()


func _open_inventory(initial_tab: String = "equip") -> void:
	_modal_overlay.visible = false
	if _codex_panel:
		_codex_panel.visible = false
	if _settings_panel:
		_settings_panel.visible = false
	_inventory_panel.visible = true
	if _inventory_panel.has_method("open_tab"):
		_inventory_panel.call("open_tab", initial_tab)
	else:
		_inventory_panel.refresh()


func _open_codex() -> void:
	_modal_overlay.visible = false
	if _inventory_panel:
		_inventory_panel.visible = false
	if _settings_panel:
		_settings_panel.visible = false
	if _codex_panel:
		_codex_panel.visible = true
		_codex_panel.refresh()


func _open_settings() -> void:
	_modal_overlay.visible = false
	if _inventory_panel:
		_inventory_panel.visible = false
	if _codex_panel:
		_codex_panel.visible = false
	if _settings_panel:
		_settings_panel.visible = true
		_settings_panel.refresh()


func _start_dungeon() -> void:
	GameStateManager.restore_full_vitals()
	get_tree().change_scene_to_file("res://scenes/dungeon_01.tscn")


func _open_portal_modal() -> void:
	_clear_modal_content()
	_modal_title.text = "PORTAL SANKTUARIUM — WYBÓR STREFY I TRUDNOŚCI"

	# === 1. BIOME SELECTION ===
	var biome_hdr := Label.new()
	biome_hdr.text = "1. WYBIERZ STREFĘ (BIOM):"
	biome_hdr.add_theme_font_size_override("font_size", 14)
	biome_hdr.add_theme_color_override("font_color", Color(0.96, 0.84, 0.5))
	_modal_content.add_child(biome_hdr)

	var biome_row := HBoxContainer.new()
	biome_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	biome_row.add_theme_constant_override("separation", 12)
	_modal_content.add_child(biome_row)

	var biome_order := ["ruined_forest", "blood_cathedral", "abyss_of_ashes"]
	var biome_icons := {
		"ruined_forest": "res://art/icons/rune_frost.png",
		"blood_cathedral": "res://art/icons/rune_vampirism.png",
		"abyss_of_ashes": "res://art/icons/rune_flame.png",
	}
	var biome_subtags := {
		"ruined_forest": "STREFA I  •  BŁĘKITNA MGŁA",
		"blood_cathedral": "STREFA II  •  CZERWONE WITRAŻE",
		"abyss_of_ashes": "STREFA III  •  LAWA I ŻAR",
	}

	for bid_v in biome_order:
		var bid: String = str(bid_v)
		var binfo: Dictionary = GameStateManager.get_biome_info(bid)
		var accent: Color = binfo.get("accent", Color(0.3, 0.78, 1.0))
		var is_sel: bool = (GameStateManager.selected_biome == bid)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg := Color(accent.r * 0.16, accent.g * 0.16, accent.b * 0.16, 0.96) if is_sel else Color(0.055, 0.068, 0.098, 0.96)
		card.add_theme_stylebox_override("panel", _make_box(bg, accent if is_sel else Color(0.36, 0.4, 0.5, 0.82), 8, 3 if is_sel else 1))
		biome_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var top_h := HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 8)
		cv.add_child(top_h)

		var ico := TextureRect.new()
		var tx: Variant = load(str(biome_icons[bid]))
		if tx is Texture2D:
			ico.texture = tx
		ico.custom_minimum_size = Vector2(44, 44)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_h.add_child(ico)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_h.add_child(tv)

		var nm := Label.new()
		nm.text = str(binfo.get("name", bid))
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", accent if is_sel else Color(0.94, 0.92, 0.88))
		tv.add_child(nm)

		var tg := Label.new()
		tg.text = str(biome_subtags[bid])
		tg.add_theme_font_size_override("font_size", 10)
		tg.add_theme_color_override("font_color", Color(0.76, 0.82, 0.9))
		tv.add_child(tg)

		var desc := Label.new()
		desc.text = str(binfo.get("desc", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
		cv.add_child(desc)

		var pick_btn := Button.new()
		pick_btn.text = "✓ WYBRANA STREFA" if is_sel else "WYBIERZ STREFĘ"
		pick_btn.custom_minimum_size = Vector2(0, 34)
		pick_btn.add_theme_font_size_override("font_size", 12)
		pick_btn.add_theme_stylebox_override("normal", _make_box(Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35, 0.95) if is_sel else Color(0.11, 0.13, 0.18), accent if is_sel else Color(0.45, 0.5, 0.6), 6, 1))
		var bid_copy: String = bid
		pick_btn.pressed.connect(func():
			GameStateManager.set_selected_biome(bid_copy)
			_open_portal_modal()
		)
		cv.add_child(pick_btn)

	# === 2. DIFFICULTY SELECTION ===
	var diff_hdr := Label.new()
	diff_hdr.text = "2. WYBIERZ POZIOM TRUDNOŚCI:"
	diff_hdr.add_theme_font_size_override("font_size", 14)
	diff_hdr.add_theme_color_override("font_color", Color(0.96, 0.84, 0.5))
	_modal_content.add_child(diff_hdr)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 12)
	_modal_content.add_child(diff_row)

	var diff_order := ["normal", "nightmare", "hell"]
	for did_v in diff_order:
		var did: String = str(did_v)
		var dinfo: Dictionary = GameStateManager.get_difficulty_info(did)
		var dcol: Color = dinfo.get("color", Color(0.8, 0.86, 0.94))
		var is_sel: bool = (GameStateManager.selected_difficulty == did)

		var dcard := PanelContainer.new()
		dcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dbg := Color(dcol.r * 0.18, dcol.g * 0.16, dcol.b * 0.16, 0.96) if is_sel else Color(0.055, 0.068, 0.098, 0.96)
		dcard.add_theme_stylebox_override("panel", _make_box(dbg, dcol if is_sel else Color(0.36, 0.4, 0.5, 0.82), 8, 3 if is_sel else 1))
		diff_row.add_child(dcard)

		var dv := VBoxContainer.new()
		dv.add_theme_constant_override("separation", 5)
		dcard.add_child(dv)

		var dname := Label.new()
		dname.text = str(dinfo.get("name", did))
		dname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dname.add_theme_font_size_override("font_size", 16)
		dname.add_theme_color_override("font_color", dcol)
		dv.add_child(dname)

		var ddesc := Label.new()
		ddesc.text = str(dinfo.get("desc", ""))
		ddesc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ddesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ddesc.custom_minimum_size = Vector2(0, 44)
		ddesc.add_theme_font_size_override("font_size", 12)
		ddesc.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96))
		dv.add_child(ddesc)

		var dbtn := Button.new()
		dbtn.text = "✓ AKTYWNY POZIOM" if is_sel else "USTAW %s" % str(dinfo.get("name", did))
		dbtn.custom_minimum_size = Vector2(0, 32)
		dbtn.add_theme_font_size_override("font_size", 12)
		dbtn.add_theme_stylebox_override("normal", _make_box(Color(dcol.r * 0.32, dcol.g * 0.25, dcol.b * 0.25) if is_sel else Color(0.11, 0.13, 0.18), dcol if is_sel else Color(0.45, 0.5, 0.6), 6, 1))
		var did_copy: String = did
		dbtn.pressed.connect(func():
			GameStateManager.set_selected_difficulty(did_copy)
			_open_portal_modal()
		)
		dv.add_child(dbtn)

	# === 3. ENTER PORTAL CTA ===
	var cur_b := GameStateManager.get_biome_info()
	var cur_d := GameStateManager.get_difficulty_info()
	var enter_btn := Button.new()
	enter_btn.text = "WEJDŹ PRZEZ PORTAL  —  %s (%s)" % [str(cur_b.get("name", "")).to_upper(), str(cur_d.get("name", ""))]
	enter_btn.custom_minimum_size = Vector2(0, 52)
	enter_btn.add_theme_font_size_override("font_size", 18)
	enter_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	enter_btn.add_theme_stylebox_override("normal", _make_box(Color(0.55, 0.12, 0.1, 0.98), Color(0.98, 0.78, 0.34, 1.0), 8, 3))
	enter_btn.add_theme_stylebox_override("hover", _make_box(Color(0.68, 0.16, 0.12, 1.0), Color(1.0, 0.88, 0.48, 1.0), 8, 3))
	enter_btn.pressed.connect(_start_dungeon)
	_modal_content.add_child(enter_btn)

	_modal_overlay.visible = true


func _open_daily_modal() -> void:
	_clear_modal_content()
	_modal_title.text = "CODZIENNA NAGRODA — SERIA LOGOWAŃ"
	var state := GameStateManager.get_daily_reward_state()
	var info := Label.new()
	info.text = "Seria: %d dzień z rzędu   •   Nagroda dnia %d/7" % [int(state["streak"]), int(state["cycleDay"])]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66))
	_modal_content.add_child(info)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	_modal_content.add_child(row)
	for d in range(1, 8):
		var r := GameStateManager.daily_reward_for_day(d)
		var cell := PanelContainer.new()
		var is_today := d == int(state["cycleDay"])
		cell.add_theme_stylebox_override("panel", _make_box(Color(0.16, 0.22, 0.3, 0.98) if is_today else Color(0.05, 0.07, 0.11, 0.95), Color(0.45, 0.85, 1.0) if is_today else Color(0.5, 0.42, 0.26), 8, 2 if is_today else 1))
		var cl := Label.new()
		cl.text = ("DZIEŃ %d\n+%d złota\n+%d odł.\n+%d rub.") % [d, int(r["gold"]), int(r["shards"]), int(r["rubies"])]
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 15)
		cl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
		cell.add_child(cl)
		row.add_child(cell)
	if bool(state["claimable"]):
		var claim_btn := Button.new()
		claim_btn.text = "ODBIERZ NAGRODĘ"
		claim_btn.custom_minimum_size = Vector2(0, 58)
		claim_btn.add_theme_font_size_override("font_size", 20)
		claim_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
		claim_btn.add_theme_stylebox_override("normal", _make_box(Color(0.1, 0.3, 0.42, 0.98), Color(0.45, 0.85, 1.0), 8, 2))
		claim_btn.add_theme_stylebox_override("hover", _make_box(Color(0.16, 0.42, 0.56, 1.0), Color(0.65, 0.92, 1.0), 8, 2))
		claim_btn.pressed.connect(func() -> void:
			var res := GameStateManager.claim_daily_reward()
			if bool(res.get("claimed", false)):
				_open_daily_modal()
				var got := Label.new()
				got.text = "Otrzymano: +%d złota, +%d odłamków, +%d rubinów%s" % [int(res["gold"]), int(res["shards"]), int(res["rubies"]), ", +1 mikstura zdrowia" if bool(res["potion"]) else ""]
				got.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				got.add_theme_font_size_override("font_size", 18)
				got.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
				_modal_content.add_child(got)
		)
		_modal_content.add_child(claim_btn)
	else:
		var done := Label.new()
		done.text = "Odebrano! Wróć jutro po kolejną nagrodę z serii."
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 17)
		done.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
		_modal_content.add_child(done)
	_modal_overlay.visible = true
	_refresh_header()


func _open_characters_modal() -> void:
	_clear_modal_content()
	_modal_title.text = "WYBÓR POSTACI I TOWARZYSZ — SANKTUARIUM"
	var stats := GameStateManager.get_stats()
	var attrs: Dictionary = stats.get("attributes", {})
	var comp := GameStateManager.get_companion_data()
	var comp_lvl := int(comp.get("level", 1))
	var comp_active := bool(comp.get("active", true))
	var comp_rad := GameStateManager.get_companion_radius()
	var comp_gold_pct := int(round(GameStateManager.get_companion_gold_bonus() * 100.0))
	var comp_cost := GameStateManager.get_companion_upgrade_cost()
	var avail_pts := GameStateManager.get_available_talent_points()

	var layout := HBoxContainer.new()
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 16)
	_modal_content.add_child(layout)

	# Left/Center: Rotatable 3D Hero on Carved Stone Rune Pedestal
	var stage_wrap := VBoxContainer.new()
	stage_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_wrap.size_flags_stretch_ratio = 1.0
	stage_wrap.add_theme_constant_override("separation", 6)
	layout.add_child(stage_wrap)

	var preview := HeroPreviewViewport.new()
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.custom_minimum_size = Vector2(320, 320)
	preview.camera_distance = 4.75
	preview.camera_height = 1.48
	preview.look_target_y = 0.98
	preview.auto_rotate_speed = 0.28
	stage_wrap.add_child(preview)

	# Right: Hero Stats + Companion Pet Slot (Ruby Upgrades) + Talents shortcut
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.15
	right_col.add_theme_constant_override("separation", 10)
	layout.add_child(right_col)

	var info_panel := PanelContainer.new()
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_panel.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.065, 0.095, 0.96), Color(0.62, 0.5, 0.28, 0.88), 8, 1))
	right_col.add_child(info_panel)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info_panel.add_child(iv)

	var cls_title := Label.new()
	cls_title.text = "VALERIAN  •  WOJOWNIK CIENIA (POZ. %d)" % int(stats.get("level", 1))
	cls_title.add_theme_font_size_override("font_size", 17)
	cls_title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48))
	iv.add_child(cls_title)

	var info := Label.new()
	info.text = (
		"HP: %d  |  Mana: %d  |  OBR: %d  |  PANC: %d  |  Kryt: %.1f%%\n" % [
			int(stats.get("maxHp", 500)),
			int(stats.get("maxMana", 100)),
			int(stats.get("baseDamage", 80)),
			int(stats.get("armor", 71)),
			float(stats.get("critChance", 0.06)) * 100.0,
		] +
		"Siła: %d  •  Zręcz.: %d  •  Wit.: %d  •  CDR: -%d%%\n\n" % [
			int(attrs.get("strength", 25)),
			int(attrs.get("dexterity", 14)),
			int(attrs.get("vitality", 20)),
			int(round(float(stats.get("cooldownReduction", 0.0)) * 100.0)),
		] +
		"UMIEJĘTNOŚCI: [1] Wir Ostrzy  •  [2] Zryw Cienia  •  [3] Żelazna Egida  •  [4] Fala Arkany"
	)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
	iv.add_child(info)

	# === COMPANION / AUTO-LOOT PET SLOT ===
	var pet_panel := PanelContainer.new()
	pet_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.08, 0.13, 0.98), Color(0.32, 0.8, 1.0, 0.95), 8, 2))
	right_col.add_child(pet_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pet_panel.add_child(pv)

	var pet_top := HBoxContainer.new()
	pet_top.add_theme_constant_override("separation", 10)
	pv.add_child(pet_top)

	var pet_icon_frame := PanelContainer.new()
	pet_icon_frame.custom_minimum_size = Vector2(64, 64)
	pet_icon_frame.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.05, 0.09), Color(0.35, 0.85, 1.0), 8, 2))
	pet_top.add_child(pet_icon_frame)

	var pet_ico := TextureRect.new()
	var ptx: Variant = load("res://art/icons/acc_amulet.png")
	if ptx is Texture2D:
		pet_ico.texture = ptx
	pet_ico.custom_minimum_size = Vector2(52, 52)
	pet_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pet_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pet_icon_frame.add_child(pet_ico)

	var pet_meta := VBoxContainer.new()
	pet_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_meta.add_theme_constant_override("separation", 2)
	pet_top.add_child(pet_meta)

	var pet_title := Label.new()
	pet_title.text = "TOWARZYSZ: KRUK CIENIA (Poz. %d/%d) — %s" % [
		comp_lvl,
		GameStateManager.MAX_COMPANION_LEVEL,
		"AKTYWNY" if comp_active else "UKRYTY",
	]
	pet_title.add_theme_font_size_override("font_size", 14)
	pet_title.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	pet_meta.add_child(pet_title)

	var pet_stats := Label.new()
	pet_stats.text = (
		"Automatycznie podlatuje po złoto i runy na arenie.\n" +
		"Zasięg zbierania: %.1fm   •   Bonus do złota: +%d%%" % [comp_rad, comp_gold_pct]
	)
	pet_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pet_stats.add_theme_font_size_override("font_size", 12)
	pet_stats.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
	pet_meta.add_child(pet_stats)

	var pet_btns := HBoxContainer.new()
	pet_btns.add_theme_constant_override("separation", 8)
	pv.add_child(pet_btns)

	var upg_pet_btn := Button.new()
	if comp_lvl >= GameStateManager.MAX_COMPANION_LEVEL:
		upg_pet_btn.text = "MAKSYMALNY POZIOM TOWARZYSZA"
		upg_pet_btn.disabled = true
	else:
		upg_pet_btn.text = "ULEPSZ TOWARZYSZA (%d RUBINÓW)" % comp_cost
	upg_pet_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_pet_btn.custom_minimum_size = Vector2(0, 36)
	upg_pet_btn.add_theme_font_size_override("font_size", 12)
	upg_pet_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.96))
	upg_pet_btn.add_theme_stylebox_override("normal", _make_box(Color(0.46, 0.1, 0.24), Color(1.0, 0.42, 0.62), 6, 2))
	upg_pet_btn.add_theme_stylebox_override("hover", _make_box(Color(0.58, 0.14, 0.32), Color(1.0, 0.6, 0.76), 6, 2))
	upg_pet_btn.pressed.connect(func():
		var res := GameStateManager.upgrade_companion()
		if bool(res.get("ok", false)):
			_open_characters_modal()
		else:
			upg_pet_btn.text = str(res.get("msg", "Za mało Rubinów"))
	)
	pet_btns.add_child(upg_pet_btn)

	var tog_pet_btn := Button.new()
	tog_pet_btn.text = "UKRYJ" if comp_active else "AKTYWUJ"
	tog_pet_btn.custom_minimum_size = Vector2(96, 36)
	tog_pet_btn.add_theme_font_size_override("font_size", 12)
	tog_pet_btn.add_theme_stylebox_override("normal", _make_box(Color(0.12, 0.16, 0.24), Color(0.48, 0.62, 0.8), 6, 1))
	tog_pet_btn.pressed.connect(func():
		GameStateManager.toggle_companion_active()
		_open_characters_modal()
	)
	pet_btns.add_child(tog_pet_btn)

	# Bottom Row: Talents Shortcut + Portal Launch
	var bottom_btns := HBoxContainer.new()
	bottom_btns.add_theme_constant_override("separation", 10)
	right_col.add_child(bottom_btns)

	var tal_btn := Button.new()
	tal_btn.text = "TALENTY (%d PKT)" % avail_pts
	tal_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tal_btn.custom_minimum_size = Vector2(0, 44)
	tal_btn.add_theme_font_size_override("font_size", 13)
	tal_btn.add_theme_color_override("font_color", Color(0.95, 0.88, 1.0))
	tal_btn.add_theme_stylebox_override("normal", _make_box(Color(0.24, 0.14, 0.36), Color(0.76, 0.48, 1.0), 8, 2))
	tal_btn.pressed.connect(func(): _open_inventory("talents"))
	bottom_btns.add_child(tal_btn)

	var cod_btn := Button.new()
	cod_btn.text = "KODEKS"
	cod_btn.custom_minimum_size = Vector2(108, 44)
	cod_btn.add_theme_font_size_override("font_size", 13)
	cod_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	cod_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.14, 0.22), Color(0.84, 0.68, 0.34), 8, 2))
	cod_btn.pressed.connect(_open_codex)
	bottom_btns.add_child(cod_btn)

	var play_btn := Button.new()
	play_btn.text = "WYBIERZ STREFĘ I GRAJ"
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.custom_minimum_size = Vector2(0, 44)
	play_btn.add_theme_font_size_override("font_size", 14)
	play_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	play_btn.add_theme_stylebox_override("normal", _make_box(Color(0.55, 0.12, 0.1, 0.98), Color(0.98, 0.78, 0.34, 1.0), 8, 2))
	play_btn.pressed.connect(_open_portal_modal)
	bottom_btns.add_child(play_btn)

	_modal_overlay.visible = true


func _open_shop_modal() -> void:
	_clear_modal_content()
	_modal_title.text = "SANKTUARIUM — SKLEP I KUŹNIA"

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_modal_content.add_child(row)

	var stalls := [
		{
			"name": "KUŹNIA PŁOMIENIA",
			"tag": "LEGENDARNA BROŃ",
			"rarity": "legendary",
			"img": "res://art/icons/weapon_flame_sword.png",
			"item_id": "sword_sanctuary_flame",
			"price": 2400,
			"desc": "Ostrze Wiecznego Płomienia\n+96 OBR • +26 Siła • 3 Gniazda",
		},
		{
			"name": "PŁATNERZ STRAŻY",
			"tag": "ZBROJA I TARCZA",
			"rarity": "rare",
			"img": "res://art/icons/armor_chest.png",
			"item_id": "chest_iron_bastion",
			"price": 1200,
			"desc": "Napierśnik Mrocznego Bastionu\n+195 PANC • +15 Siła • 1 Gniazdo",
		},
		{
			"name": "ALCHEMIK SANKTUARIUM",
			"tag": "MIKSTURA ŻYCIA",
			"rarity": "common",
			"img": "res://art/icons/potion_health.png",
			"item_id": "potion_health_greater",
			"price": 150,
			"desc": "Większa Mikstura Życia\nNatychmiast przywraca +350 HP",
		},
		{
			"name": "MISTRZ RUN",
			"tag": "KAMIEŃ RUNICZNY",
			"rarity": "epic",
			"img": "res://art/icons/rune_flame.png",
			"item_id": "rune_flame_1",
			"price": 450,
			"desc": "Runa Płomieni I\n+24 OBR od ognia • Do osadzenia",
		},
	]

	for st in stalls:
		var rar: String = str(st["rarity"])
		var rcol := InventorySystem.rarity_color(rar)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		card.custom_minimum_size = Vector2(0, 420)
		card.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.098, 0.98), rcol, 8, 2))
		row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		var lbl := Label.new()
		lbl.text = str(st["name"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.5))
		cv.add_child(lbl)

		var tag_lbl := Label.new()
		tag_lbl.text = str(st["tag"])
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.add_theme_font_size_override("font_size", 11)
		tag_lbl.add_theme_color_override("font_color", rcol)
		cv.add_child(tag_lbl)

		# Framed 2D dark-fantasy item icon showcase
		var icon_holder := CenterContainer.new()
		icon_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(icon_holder)

		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(158, 158)
		icon_frame.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.035, 0.05, 0.98), rcol, 10, 2))
		icon_holder.add_child(icon_frame)

		var img_rect := TextureRect.new()
		var tx: Variant = load(str(st["img"]))
		if tx is Texture2D:
			img_rect.texture = tx
		img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img_rect.custom_minimum_size = Vector2(138, 138)
		icon_frame.add_child(img_rect)

		var desc := Label.new()
		desc.text = str(st["desc"])
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color(0.86, 0.9, 0.95))
		cv.add_child(desc)

		var buy_btn := Button.new()
		buy_btn.text = "KUP (%d ZŁOTA)" % int(st["price"])
		buy_btn.custom_minimum_size = Vector2(0, 40)
		buy_btn.add_theme_font_size_override("font_size", 13)
		buy_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
		buy_btn.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.19, 0.07), Color(0.96, 0.74, 0.3), 6, 2))
		buy_btn.add_theme_stylebox_override("hover", _make_box(Color(0.45, 0.26, 0.09), Color(1.0, 0.86, 0.48), 6, 2))
		var item_id: String = str(st["item_id"])
		var price: int = int(st["price"])
		buy_btn.pressed.connect(func():
			var tpl := GameStateManager.get_item_template(item_id)
			if tpl.is_empty():
				return
			if GameStateManager.spend_gold(price):
				var copy := tpl.duplicate(true)
				copy["id"] = "%s_%d" % [item_id, Time.get_ticks_msec()]
				if InventorySystem.add_item_to_backpack(copy):
					buy_btn.text = "KUPIONO! (W PLECAKU)"
				else:
					GameStateManager.add_gold(price)
					buy_btn.text = "PLECAK PEŁNY"
			else:
				buy_btn.text = "ZA MAŁO ZŁOTA"
		)
		cv.add_child(buy_btn)

	_modal_overlay.visible = true
