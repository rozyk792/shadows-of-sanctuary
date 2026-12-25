class_name HUDController
extends CanvasLayer

@export var player_path: NodePath = NodePath("../Player_Warrior")

var player: PlayerController
var dungeon: DungeonController

var _hp_orb: ResourceOrb
var _mana_orb: ResourceOrb
var _joystick: SanctuaryJoystick
var _minimap: MinimapWidget
var _inventory_panel: InventoryPanel
var _settings_panel: SettingsPanel

var _hero_label: Label
var _zone_label: Label
var _buff_label: Label
var _quest_title_label: Label
var _quest_obj_label: Label
var _keystone_header: Label
var _keystone_badges: Dictionary = {} # kid -> Dictionary(panel, icon, lbl)
var _bounties_box: VBoxContainer
var _currency_label: Label
var _inv_btn: Button
var _xp_bar_fill: ColorRect
var _potion_btn: Button

var _portal_toast: PanelContainer
var _portal_toast_label: Label
var _loot_banner: PanelContainer
var _loot_banner_title: Label
var _loot_banner_sub: Label
var _loot_banner_tween: Tween
var _portal_summary_panel: PanelContainer
var _portal_summary_title: Label
var _portal_summary_body: Label
var _next_wave_btn: Button

var _defeat_panel: PanelContainer

var _attack_btn: SkillButton
var _skill_buttons: Dictionary = {} # slot -> SkillButton

var _floating_layer: Control
var _floating_entries: Array = []
var _floating_label_pool: Array[Label] = []
var _objective_arrow: Label
var _lowhp_vignette: ColorRect
var _lowhp_label: Label
var _combo_label: Label
var _help_label: Label
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _last_quest_kills: int = 0
var _help_timer: float = 9.0
var _pulse_t: float = 0.0


func _ready() -> void:
	layer = 10
	player = get_node_or_null(player_path)
	var parent_node := get_parent()
	if parent_node is DungeonController:
		dungeon = parent_node
	_build_hud()
	_connect_signals()
	_refresh_state()
	_refresh_quest(GameStateManager.quest_kills, GameStateManager.quest_target_kills)


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(_refresh_state)
	GameStateManager.unsubscribe_quest(_refresh_quest)
	CombatSystem.off_floating_damage(_on_floating_damage)
	CombatSystem.off_floating_notice(_on_floating_notice)
	CombatSystem.off_loot_collected(_on_loot_collected_banner)


func _connect_signals() -> void:
	GameStateManager.subscribe_state(_refresh_state)
	GameStateManager.subscribe_quest(_refresh_quest)
	CombatSystem.on_floating_damage(_on_floating_damage)
	CombatSystem.on_floating_notice(_on_floating_notice)
	CombatSystem.on_loot_collected(_on_loot_collected_banner)
	if player and not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)
	if dungeon:
		if not dungeon.portal_activated.is_connected(_on_portal_activated):
			dungeon.portal_activated.connect(_on_portal_activated)
		if not dungeon.portal_entered.is_connected(_on_portal_entered):
			dungeon.portal_entered.connect(_on_portal_entered)
		if not dungeon.wave_started.is_connected(_on_wave_started):
			dungeon.wave_started.connect(_on_wave_started)
		if not dungeon.rift_missing_keystones.is_connected(_on_rift_missing_keystones):
			dungeon.rift_missing_keystones.connect(_on_rift_missing_keystones)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		toggle_inventory()
	elif event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_H and _help_label:
			_help_timer = 9.0 if not _help_label.visible else 0.0
			_help_label.visible = _help_timer > 0.0
		if kev.keycode == KEY_O and _settings_panel:
			_settings_panel.visible = not _settings_panel.visible
			if _settings_panel.visible:
				_settings_panel.refresh()


func toggle_inventory() -> bool:
	if _inventory_panel == null:
		return false
	_inventory_panel.visible = not _inventory_panel.visible
	if _inventory_panel.visible:
		_inventory_panel.refresh()
	return _inventory_panel.visible


func _make_panel_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.border_width_top = 3
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_hud() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Floating combat text layer
	_floating_layer = Control.new()
	_floating_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_floating_layer)

	# === TOP-LEFT: Hero Portrait Plate & Quest Tracker ===
	var tl_vbox := VBoxContainer.new()
	tl_vbox.position = Vector2(18, 16)
	tl_vbox.add_theme_constant_override("separation", 8)
	root.add_child(tl_vbox)

	var hero_plate := PanelContainer.new()
	hero_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.11, 0.88), Color(0.78, 0.62, 0.34, 0.95), 8))
	tl_vbox.add_child(hero_plate)

	_hero_label = Label.new()
	_hero_label.add_theme_font_size_override("font_size", 15)
	_hero_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	hero_plate.add_child(_hero_label)

	var zone_plate := PanelContainer.new()
	zone_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.1, 0.84), Color(0.55, 0.46, 0.28, 0.88), 6))
	tl_vbox.add_child(zone_plate)

	var z_row := HBoxContainer.new()
	z_row.add_theme_constant_override("separation", 8)
	zone_plate.add_child(z_row)

	_zone_label = Label.new()
	_zone_label.text = "Strefa A: Zrujnowany Dziedziniec"
	_zone_label.add_theme_font_size_override("font_size", 12)
	_zone_label.add_theme_color_override("font_color", Color(0.76, 0.9, 1.0))
	z_row.add_child(_zone_label)

	_buff_label = Label.new()
	_buff_label.visible = false
	_buff_label.add_theme_font_size_override("font_size", 12)
	_buff_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.18))
	z_row.add_child(_buff_label)

	var quest_plate := PanelContainer.new()
	quest_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.1, 0.82), Color(0.32, 0.52, 0.72, 0.9), 6))
	tl_vbox.add_child(quest_plate)

	var q_vbox := VBoxContainer.new()
	q_vbox.add_theme_constant_override("separation", 2)
	quest_plate.add_child(q_vbox)

	_quest_title_label = Label.new()
	_quest_title_label.add_theme_font_size_override("font_size", 13)
	_quest_title_label.add_theme_color_override("font_color", Color(0.98, 0.8, 0.38))
	q_vbox.add_child(_quest_title_label)

	_quest_obj_label = Label.new()
	_quest_obj_label.add_theme_font_size_override("font_size", 12)
	_quest_obj_label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
	q_vbox.add_child(_quest_obj_label)

	# === PORTAL KEYSTONES PROGRESS BAR (0/3 with 3 Stone Icons) ===
	var ks_plate := PanelContainer.new()
	ks_plate.custom_minimum_size = Vector2(288, 0)
	ks_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.068, 0.11, 0.9), Color(0.35, 0.72, 0.96, 0.92), 6))
	tl_vbox.add_child(ks_plate)

	var ks_v := VBoxContainer.new()
	ks_v.add_theme_constant_override("separation", 5)
	ks_plate.add_child(ks_v)

	_keystone_header = Label.new()
	_keystone_header.text = "KAMIENIE PORTALU: 0/3"
	_keystone_header.add_theme_font_size_override("font_size", 12)
	_keystone_header.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	ks_v.add_child(_keystone_header)

	var ks_row := HBoxContainer.new()
	ks_row.add_theme_constant_override("separation", 6)
	ks_v.add_child(ks_row)

	for kid in GameStateManager.KEYSTONE_ORDER:
		var kinfo := GameStateManager.get_keystone_info(kid)
		var kpanel := PanelContainer.new()
		kpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kpanel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.05, 0.08, 0.92), Color(0.26, 0.3, 0.38, 0.8), 5))
		ks_row.add_child(kpanel)

		var kh := HBoxContainer.new()
		kh.alignment = BoxContainer.ALIGNMENT_CENTER
		kh.add_theme_constant_override("separation", 4)
		kpanel.add_child(kh)

		var kico := TextureRect.new()
		kico.texture = InventorySystem.load_icon_texture(str(kinfo.get("icon", "")))
		kico.custom_minimum_size = Vector2(22, 22)
		kico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		kh.add_child(kico)

		var klbl := Label.new()
		klbl.text = str(kinfo.get("short", kid))
		klbl.add_theme_font_size_override("font_size", 11)
		klbl.add_theme_color_override("font_color", Color(0.55, 0.6, 0.68))
		kh.add_child(klbl)

		_keystone_badges[kid] = {"panel": kpanel, "icon": kico, "lbl": klbl, "color": kinfo.get("color", Color.WHITE)}

	# === DAILY BOUNTIES PANEL (under Quests in top-left) ===
	var bounty_plate := PanelContainer.new()
	bounty_plate.custom_minimum_size = Vector2(288, 0)
	bounty_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.065, 0.095, 0.86), Color(0.72, 0.56, 0.28, 0.9), 6))
	tl_vbox.add_child(bounty_plate)

	var b_root := VBoxContainer.new()
	b_root.add_theme_constant_override("separation", 4)
	bounty_plate.add_child(b_root)

	var b_hdr := Label.new()
	b_hdr.text = "CODZIENNE ZLECENIA"
	b_hdr.add_theme_font_size_override("font_size", 12)
	b_hdr.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
	b_root.add_child(b_hdr)

	_bounties_box = VBoxContainer.new()
	_bounties_box.add_theme_constant_override("separation", 4)
	b_root.add_child(_bounties_box)

	# === TOP-CENTER TOAST (Portal Active / Missing Keystones Notification) ===
	_portal_toast = PanelContainer.new()
	_portal_toast.visible = false
	_portal_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portal_toast.anchor_left = 0.34
	_portal_toast.anchor_right = 0.8
	_portal_toast.offset_top = 92
	_portal_toast.offset_bottom = 140
	_portal_toast.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.11, 0.2, 0.92), Color(0.35, 0.86, 1.0, 0.98), 8))
	root.add_child(_portal_toast)

	_portal_toast_label = Label.new()
	_portal_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portal_toast_label.add_theme_font_size_override("font_size", 15)
	_portal_toast_label.add_theme_color_override("font_color", Color(0.75, 0.96, 1.0))
	_portal_toast.add_child(_portal_toast_label)

	# === TOP-CENTER LOOT PICKUP BANNER ===
	_loot_banner = PanelContainer.new()
	_loot_banner.visible = false
	_loot_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loot_banner.anchor_left = 0.33
	_loot_banner.anchor_right = 0.67
	_loot_banner.offset_top = 18
	_loot_banner.offset_bottom = 78
	_loot_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.11, 0.94), Color(0.95, 0.72, 0.25, 0.98), 8))
	root.add_child(_loot_banner)

	var lb_vbox := VBoxContainer.new()
	lb_vbox.add_theme_constant_override("separation", 2)
	_loot_banner.add_child(lb_vbox)

	_loot_banner_title = Label.new()
	_loot_banner_title.add_theme_font_size_override("font_size", 14)
	lb_vbox.add_child(_loot_banner_title)

	_loot_banner_sub = Label.new()
	_loot_banner_sub.add_theme_font_size_override("font_size", 11)
	_loot_banner_sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	lb_vbox.add_child(_loot_banner_sub)

	# === TOP-RIGHT: Minimap + Currencies + Prominent EKWIPUNEK & MENU Buttons ===
	var tr_hbox := HBoxContainer.new()
	tr_hbox.anchor_left = 1.0
	tr_hbox.anchor_right = 1.0
	tr_hbox.offset_left = -475
	tr_hbox.offset_right = -18
	tr_hbox.offset_top = 14
	tr_hbox.offset_bottom = 166
	tr_hbox.alignment = BoxContainer.ALIGNMENT_END
	tr_hbox.add_theme_constant_override("separation", 10)
	tr_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr_hbox)

	var tr_left := VBoxContainer.new()
	tr_left.add_theme_constant_override("separation", 6)
	tr_hbox.add_child(tr_left)

	var cur_plate := PanelContainer.new()
	cur_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.1, 0.88), Color(0.74, 0.58, 0.32, 0.92), 6))
	tr_left.add_child(cur_plate)

	_currency_label = Label.new()
	_currency_label.add_theme_font_size_override("font_size", 12)
	_currency_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	cur_plate.add_child(_currency_label)

	var quick_btns := HBoxContainer.new()
	quick_btns.add_theme_constant_override("separation", 6)
	quick_btns.alignment = BoxContainer.ALIGNMENT_END
	tr_left.add_child(quick_btns)

	_inv_btn = Button.new()
	_inv_btn.name = "btn_inventory_hud"
	_inv_btn.text = "EKWIPUNEK [I]"
	_inv_btn.custom_minimum_size = Vector2(142, 36)
	_inv_btn.add_theme_font_size_override("font_size", 13)
	_inv_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	_inv_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.18, 0.13, 0.22, 0.95), Color(0.88, 0.7, 0.36, 0.98), 6))
	_inv_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.28, 0.2, 0.32, 0.98), Color(1.0, 0.84, 0.45, 1.0), 6))
	_inv_btn.pressed.connect(toggle_inventory)
	quick_btns.add_child(_inv_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(64, 36)
	menu_btn.add_theme_font_size_override("font_size", 12)
	menu_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.14, 0.18, 0.92), Color(0.55, 0.58, 0.65), 6))
	menu_btn.pressed.connect(func():
		GameStateManager.save_to_storage()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	quick_btns.add_child(menu_btn)

	var gear_btn := Button.new()
	gear_btn.text = "⚙"
	gear_btn.tooltip_text = "Ustawienia"
	gear_btn.custom_minimum_size = Vector2(38, 36)
	gear_btn.add_theme_font_size_override("font_size", 18)
	gear_btn.add_theme_color_override("font_color", Color(0.96, 0.86, 0.58))
	gear_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.1, 0.12, 0.18, 0.94), Color(0.76, 0.62, 0.34, 0.95), 6))
	gear_btn.pressed.connect(func():
		if _settings_panel:
			_settings_panel.visible = not _settings_panel.visible
			if _settings_panel.visible:
				_settings_panel.refresh()
	)
	quick_btns.add_child(gear_btn)

	_minimap = MinimapWidget.new()
	_minimap.custom_minimum_size = Vector2(156, 156)
	_minimap.player_node = player
	if dungeon and dungeon.arena_portal:
		_minimap.portal_node = dungeon.arena_portal
	tr_hbox.add_child(_minimap)

	# === BOTTOM-LEFT: Virtual Joystick + Red HP Orb + Potion ===
	_joystick = SanctuaryJoystick.new()
	_joystick.anchor_left = 0.0
	_joystick.anchor_top = 1.0
	_joystick.anchor_bottom = 1.0
	_joystick.offset_left = 20
	_joystick.offset_top = -176
	_joystick.offset_right = 168
	_joystick.offset_bottom = -28
	_joystick.input_changed.connect(func(dir: Vector2):
		if player:
			player.set_move_input(dir.x, dir.y)
	)
	root.add_child(_joystick)

	_hp_orb = ResourceOrb.new()
	_hp_orb.title_text = "HP"
	_hp_orb.configure_palette(Color(0.42, 0.02, 0.04, 1.0), Color(0.92, 0.13, 0.12, 1.0), Color(1.0, 0.62, 0.48, 1.0), 0.0)
	_hp_orb.anchor_left = 0.0
	_hp_orb.anchor_top = 1.0
	_hp_orb.anchor_bottom = 1.0
	_hp_orb.offset_left = 178
	_hp_orb.offset_top = -132
	_hp_orb.offset_right = 282
	_hp_orb.offset_bottom = -28
	root.add_child(_hp_orb)

	_potion_btn = Button.new()
	_potion_btn.anchor_left = 0.0
	_potion_btn.anchor_top = 1.0
	_potion_btn.anchor_bottom = 1.0
	_potion_btn.offset_left = 290
	_potion_btn.offset_top = -84
	_potion_btn.offset_right = 398
	_potion_btn.offset_bottom = -38
	_potion_btn.add_theme_font_size_override("font_size", 11)
	_potion_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.32, 0.08, 0.1, 0.94), Color(0.92, 0.42, 0.32), 8))
	_potion_btn.pressed.connect(func():
		if InventorySystem.use_first_health_potion() and player:
			CombatSystem.emit_floating_notice(player.global_position + Vector3(0, 2.2, 0), "+350 HP", Color(0.28, 0.95, 0.48))
	)
	root.add_child(_potion_btn)

	# === BOTTOM-RIGHT: Blue Mana Orb + Primary Attack + 4 Radial Skill Buttons ===
	_mana_orb = ResourceOrb.new()
	_mana_orb.title_text = "MANA"
	_mana_orb.configure_palette(Color(0.03, 0.14, 0.46, 1.0), Color(0.14, 0.52, 0.98, 1.0), Color(0.62, 0.92, 1.0, 1.0), 1.8)
	_mana_orb.anchor_left = 1.0
	_mana_orb.anchor_right = 1.0
	_mana_orb.anchor_top = 1.0
	_mana_orb.anchor_bottom = 1.0
	_mana_orb.offset_left = -362
	_mana_orb.offset_right = -258
	_mana_orb.offset_top = -132
	_mana_orb.offset_bottom = -28
	root.add_child(_mana_orb)

	_attack_btn = SkillButton.new()
	_attack_btn.label_text = "ATAK"
	_attack_btn.hotkey_text = "SPC"
	_attack_btn.icon_kind = "attack"
	_attack_btn.accent_color = Color(0.95, 0.35, 0.18)
	_attack_btn.is_primary = true
	_attack_btn.anchor_left = 1.0
	_attack_btn.anchor_right = 1.0
	_attack_btn.anchor_top = 1.0
	_attack_btn.anchor_bottom = 1.0
	_attack_btn.offset_left = -134
	_attack_btn.offset_right = -24
	_attack_btn.offset_top = -138
	_attack_btn.offset_bottom = -28
	_attack_btn.activated.connect(func():
		if player:
			player.trigger_primary_attack()
	)
	root.add_child(_attack_btn)

	var skill_configs := [
		{"slot": 1, "short": "WIR", "icon": "whirlwind", "color": Color(0.28, 0.78, 1.0), "pos": Vector2(-236, -92)},
		{"slot": 2, "short": "ZRYW", "icon": "dash", "color": Color(0.7, 0.4, 1.0), "pos": Vector2(-220, -166)},
		{"slot": 3, "short": "EGIDA", "icon": "shield", "color": Color(0.94, 0.76, 0.28), "pos": Vector2(-166, -220)},
		{"slot": 4, "short": "FALA", "icon": "wave", "color": Color(0.2, 0.9, 0.98), "pos": Vector2(-94, -234)},
	]

	for cfg in skill_configs:
		var slot: int = cfg["slot"]
		var sbtn := SkillButton.new()
		sbtn.label_text = cfg["short"]
		sbtn.hotkey_text = str(slot)
		sbtn.icon_kind = cfg["icon"]
		sbtn.accent_color = cfg["color"]
		var def := player.get_skill_definition(slot) if player else {}
		sbtn.mana_cost = int(def.get("manaCost", 15))
		sbtn.anchor_left = 1.0
		sbtn.anchor_right = 1.0
		sbtn.anchor_top = 1.0
		sbtn.anchor_bottom = 1.0
		var p: Vector2 = cfg["pos"]
		sbtn.offset_left = p.x
		sbtn.offset_right = p.x + 70
		sbtn.offset_top = p.y
		sbtn.offset_bottom = p.y + 70
		sbtn.activated.connect(func():
			if player:
				player.use_skill(slot)
		)
		root.add_child(sbtn)
		_skill_buttons[slot] = sbtn

	# === BOTTOM EDGE: Golden XP Bar ===
	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0.05, 0.05, 0.08, 0.9)
	xp_bg.anchor_left = 0.0
	xp_bg.anchor_right = 1.0
	xp_bg.anchor_top = 1.0
	xp_bg.anchor_bottom = 1.0
	xp_bg.offset_top = -12
	xp_bg.offset_bottom = -4
	root.add_child(xp_bg)

	_xp_bar_fill = ColorRect.new()
	_xp_bar_fill.color = Color(0.88, 0.68, 0.24, 0.95)
	_xp_bar_fill.anchor_left = 0.0
	_xp_bar_fill.anchor_top = 0.0
	_xp_bar_fill.anchor_bottom = 1.0
	_xp_bar_fill.anchor_right = 0.0
	xp_bg.add_child(_xp_bar_fill)

	# === INTERDIMENSIONAL WORLD RIFT TRAVEL MODAL ===
	_portal_summary_panel = PanelContainer.new()
	_portal_summary_panel.visible = false
	_portal_summary_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.055, 0.072, 0.115, 0.97), Color(0.45, 0.86, 1.0, 0.98), 12))
	_portal_summary_panel.anchor_left = 0.14
	_portal_summary_panel.anchor_right = 0.86
	_portal_summary_panel.anchor_top = 0.14
	_portal_summary_panel.anchor_bottom = 0.84
	root.add_child(_portal_summary_panel)

	var ps_vbox := VBoxContainer.new()
	ps_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	ps_vbox.add_theme_constant_override("separation", 12)
	_portal_summary_panel.add_child(ps_vbox)

	_portal_summary_title = Label.new()
	_portal_summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_summary_title.add_theme_font_size_override("font_size", 22)
	_portal_summary_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	ps_vbox.add_child(_portal_summary_title)

	_portal_summary_body = Label.new()
	_portal_summary_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_summary_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portal_summary_body.add_theme_font_size_override("font_size", 13)
	_portal_summary_body.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	ps_vbox.add_child(_portal_summary_body)

	# 3 Interdimensional World Cards inside Portal Modal
	var world_row := HBoxContainer.new()
	world_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	world_row.add_theme_constant_override("separation", 10)
	ps_vbox.add_child(world_row)

	for bid_v in ["ruined_forest", "blood_cathedral", "abyss_of_ashes"]:
		var bid: String = str(bid_v)
		var binfo := GameStateManager.get_biome_info(bid)
		var pcol: Color = binfo.get("portalColor", Color(0.28, 0.78, 1.0))

		var wcard := PanelContainer.new()
		wcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wcard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.06, 0.095, 0.96), pcol, 8))
		world_row.add_child(wcard)

		var wv := VBoxContainer.new()
		wv.add_theme_constant_override("separation", 6)
		wcard.add_child(wv)

		var wtitle := Label.new()
		wtitle.text = "ŚWIAT %d: %s" % [int(binfo.get("worldIndex", 1)), str(binfo.get("name", bid)).to_upper()]
		wtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wtitle.add_theme_font_size_override("font_size", 13)
		wtitle.add_theme_color_override("font_color", pcol)
		wv.add_child(wtitle)

		var wport := Label.new()
		wport.text = str(binfo.get("portalName", "Portal"))
		wport.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wport.add_theme_font_size_override("font_size", 11)
		wport.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
		wv.add_child(wport)

		var wdesc := Label.new()
		wdesc.text = str(binfo.get("desc", ""))
		wdesc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wdesc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		wdesc.add_theme_font_size_override("font_size", 11)
		wdesc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
		wv.add_child(wdesc)

		var go_btn := Button.new()
		go_btn.text = "PRZEJDŹ DO ŚWIATA %d" % int(binfo.get("worldIndex", 1))
		go_btn.custom_minimum_size = Vector2(0, 36)
		go_btn.add_theme_font_size_override("font_size", 12)
		go_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(pcol.r * 0.32, pcol.g * 0.25, pcol.b * 0.25, 0.96), pcol, 6))
		var bid_copy: String = bid
		go_btn.pressed.connect(func():
			_portal_summary_panel.visible = false
			if dungeon:
				dungeon.travel_to_world(bid_copy)
		)
		wv.add_child(go_btn)

	var ps_btns := HBoxContainer.new()
	ps_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	ps_btns.add_theme_constant_override("separation", 10)
	ps_vbox.add_child(ps_btns)

	_next_wave_btn = Button.new()
	_next_wave_btn.text = "NASTĘPNY ŚWIAT"
	_next_wave_btn.custom_minimum_size = Vector2(215, 44)
	_next_wave_btn.add_theme_font_size_override("font_size", 14)
	_next_wave_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.5, 0.14, 0.1), Color(0.98, 0.78, 0.34), 8))
	_next_wave_btn.pressed.connect(func():
		_portal_summary_panel.visible = false
		if dungeon:
			var nxt := str(GameStateManager.get_biome_info().get("nextBiome", "blood_cathedral"))
			dungeon.travel_to_world(nxt)
	)
	ps_btns.add_child(_next_wave_btn)

	var ps_inv_btn := Button.new()
	ps_inv_btn.text = "EKWIPUNEK"
	ps_inv_btn.custom_minimum_size = Vector2(130, 44)
	ps_inv_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.24, 0.16, 0.3), Color(0.88, 0.72, 0.38), 8))
	ps_inv_btn.pressed.connect(func():
		_portal_summary_panel.visible = false
		if dungeon:
			dungeon.dismiss_portal_modal()
		toggle_inventory()
	)
	ps_btns.add_child(ps_inv_btn)

	var ps_menu_btn := Button.new()
	ps_menu_btn.text = "SANKTUARIUM (KUŹNIA/SKLEP)"
	ps_menu_btn.custom_minimum_size = Vector2(210, 44)
	ps_menu_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.16, 0.22), Color(0.68, 0.72, 0.82), 8))
	ps_menu_btn.pressed.connect(func():
		GameStateManager.save_to_storage()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	ps_btns.add_child(ps_menu_btn)

	# === DEFEAT MODAL ===
	_defeat_panel = PanelContainer.new()
	_defeat_panel.visible = false
	_defeat_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.06, 0.08, 0.96), Color(0.9, 0.28, 0.22, 0.98), 10))
	_defeat_panel.anchor_left = 0.28
	_defeat_panel.anchor_right = 0.72
	_defeat_panel.anchor_top = 0.24
	_defeat_panel.anchor_bottom = 0.5
	root.add_child(_defeat_panel)

	var d_vbox := VBoxContainer.new()
	d_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	d_vbox.add_theme_constant_override("separation", 12)
	_defeat_panel.add_child(d_vbox)

	var d_lbl := Label.new()
	d_lbl.text = "POLEGŁEŚ W CIENIU\nSpróbuj ponownie lub ulepsz ekwipunek"
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.add_theme_font_size_override("font_size", 22)
	d_lbl.add_theme_color_override("font_color", Color(1.0, 0.5, 0.42))
	d_vbox.add_child(d_lbl)

	var d_btns := HBoxContainer.new()
	d_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	d_btns.add_theme_constant_override("separation", 12)
	d_vbox.add_child(d_btns)

	var retry_btn := Button.new()
	retry_btn.text = "ZAGRAJ PONOWNIE"
	retry_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.36, 0.12, 0.1), Color(0.94, 0.72, 0.34), 6))
	retry_btn.pressed.connect(func():
		GameStateManager.restore_full_vitals()
		get_tree().reload_current_scene()
	)
	d_btns.add_child(retry_btn)

	var d_menu_btn := Button.new()
	d_menu_btn.text = "MENU GŁÓWNE"
	d_menu_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.14, 0.2), Color(0.62, 0.66, 0.75), 6))
	d_menu_btn.pressed.connect(func():
		GameStateManager.restore_full_vitals()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	d_btns.add_child(d_menu_btn)

	# === FULL INVENTORY & SETTINGS OVERLAYS ===
	_inventory_panel = InventoryPanel.new()
	_inventory_panel.visible = false
	root.add_child(_inventory_panel)

	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	root.add_child(_settings_panel)


	# === ULEPSZENIA: wskaznik celu, niskie HP, combo, pomoc ===
	_lowhp_vignette = ColorRect.new()
	_lowhp_vignette.color = Color(0.55, 0.02, 0.02, 0.0)
	_lowhp_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lowhp_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_lowhp_vignette)
	_objective_arrow = Label.new()
	_objective_arrow.text = "➤ PORTAL"
	_objective_arrow.add_theme_font_size_override("font_size", 20)
	_objective_arrow.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	_objective_arrow.add_theme_color_override("font_shadow_color", Color(0,0,0,0.9))
	_objective_arrow.add_theme_constant_override("shadow_offset_x", 2)
	_objective_arrow.add_theme_constant_override("shadow_offset_y", 2)
	_objective_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_arrow.visible = false
	root.add_child(_objective_arrow)
	_lowhp_label = Label.new()
	_lowhp_label.text = "⚠ NISKIE HP — mikstura [Q] lub przycisk MIKSTURA"
	_lowhp_label.add_theme_font_size_override("font_size", 18)
	_lowhp_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_lowhp_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lowhp_label.position = Vector2(-190, 64)
	_lowhp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lowhp_label.visible = false
	root.add_child(_lowhp_label)
	_combo_label = Label.new()
	_combo_label.add_theme_font_size_override("font_size", 30)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	_combo_label.add_theme_color_override("font_shadow_color", Color(0,0,0,0.9))
	_combo_label.add_theme_constant_override("shadow_offset_x", 2)
	_combo_label.add_theme_constant_override("shadow_offset_y", 2)
	_combo_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_combo_label.position = Vector2(-230, -90)
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_label.visible = false
	root.add_child(_combo_label)
	_help_label = Label.new()
	_help_label.text = "Sterowanie: WASD / joystick — ruch • Mysz / przyciski — atak i umiejętności • Q — mikstura • I — ekwipunek • H — pomoc"
	_help_label.add_theme_font_size_override("font_size", 14)
	_help_label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	_help_label.add_theme_color_override("font_shadow_color", Color(0,0,0,0.95))
	_help_label.add_theme_constant_override("shadow_offset_x", 1)
	_help_label.add_theme_constant_override("shadow_offset_y", 1)
	_help_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_help_label.position = Vector2(-430, -34)
	_help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_help_label)

	# Pre-warm Object Pool for FloatingDamageText labels (zero per-hit GC allocation!)
	for _pi in range(16):
		var pooled_lbl := Label.new()
		pooled_lbl.visible = false
		pooled_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pooled_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_floating_layer.add_child(pooled_lbl)
		_floating_label_pool.append(pooled_lbl)


func _refresh_state() -> void:
	var save := GameStateManager.get_save_data()
	var stats := GameStateManager.get_stats()

	var cur_hp := int(stats.get("currentHp", 1))
	var max_hp := maxi(1, int(stats.get("maxHp", 1)))
	var cur_mana := float(stats.get("currentMana", 0.0))
	var max_mana := maxf(1.0, float(stats.get("maxMana", 1.0)))
	var xp_ratio := clampf(float(stats.get("xp", 0)) / maxf(1.0, float(stats.get("xpToNextLevel", 250))), 0.0, 1.0)
	var bp_count := (save.get("backpack", []) as Array).size()

	if _hero_label:
		_hero_label.text = "%s  •  Poz. %d  •  OBR %d  •  PANC %d" % [
			str(save.get("playerName", "VALERIAN")),
			int(stats.get("level", 1)),
			int(stats.get("baseDamage", 0)),
			int(stats.get("armor", 0)),
		]
	if _currency_label:
		_currency_label.text = "Złoto: %d  |  Rubiny: %d  |  Odłamki: %d" % [
			int(save.get("gold", 0)),
			int(save.get("rubies", 0)),
			int(save.get("shards", 0)),
		]
	if _inv_btn:
		_inv_btn.text = "EKWIPUNEK (%d) [I]" % bp_count
	if _hp_orb:
		_hp_orb.set_values(float(cur_hp) / float(max_hp), "%d / %d" % [cur_hp, max_hp])
	if _mana_orb:
		_mana_orb.set_values(cur_mana / max_mana, "%d / %d" % [int(round(cur_mana)), int(round(max_mana))])
	if _xp_bar_fill:
		_xp_bar_fill.anchor_right = xp_ratio
	if _potion_btn:
		_potion_btn.text = "MIKSTURA [Q] (%d)" % InventorySystem.count_health_potions()
	_refresh_keystones_ui()
	_refresh_bounties_ui()


func _refresh_keystones_ui() -> void:
	var count := GameStateManager.get_collected_keystone_count()
	if _keystone_header:
		if count >= 3:
			_keystone_header.text = "KAMIENIE PORTALU: 3/3 — OTWARCIE W KOMNACIE OŁTARZA!"
			_keystone_header.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
		else:
			_keystone_header.text = "KAMIENIE PORTALU: %d/3" % count
			_keystone_header.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))

	for kid in _keystone_badges.keys():
		var b: Dictionary = _keystone_badges[kid]
		var got := GameStateManager.has_keystone(str(kid))
		var col: Color = b["color"]
		var kpanel: PanelContainer = b["panel"]
		var kico: TextureRect = b["icon"]
		var klbl: Label = b["lbl"]
		if got:
			kpanel.add_theme_stylebox_override("panel", _make_panel_style(Color(col.r * 0.25, col.g * 0.22, col.b * 0.28, 0.96), Color(1.0, 0.86, 0.36, 1.0), 5))
			kico.modulate = Color.WHITE
			klbl.add_theme_color_override("font_color", col)
		else:
			kpanel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.05, 0.08, 0.9), Color(0.24, 0.28, 0.36, 0.75), 5))
			kico.modulate = Color(0.35, 0.38, 0.45, 0.5)
			klbl.add_theme_color_override("font_color", Color(0.5, 0.54, 0.62))


func _refresh_bounties_ui() -> void:
	if _bounties_box == null:
		return
	for ch in _bounties_box.get_children():
		ch.queue_free()

	var list := GameStateManager.get_bounties()
	var all_claimed := true
	for b in list:
		if not (b is Dictionary):
			continue
		var bid := str(b.get("id", ""))
		var title := str(b.get("title", "Zlecenie"))
		var prog := int(b.get("progress", 0))
		var tgt := maxi(1, int(b.get("target", 1)))
		var rub := int(b.get("rubies", 100))
		var sha := int(b.get("shards", 15))
		var claimed := bool(b.get("claimed", false))
		if not claimed:
			all_claimed = false

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		_bounties_box.add_child(row)

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 11)
		if claimed:
			lbl.text = "✓ %s (ODEBRANO)" % title
			lbl.add_theme_color_override("font_color", Color(0.55, 0.72, 0.62))
		elif prog >= tgt:
			lbl.text = "★ %s (%d/%d) — GOTOWE!" % [title, prog, tgt]
			lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
		else:
			lbl.text = "• %s (%d/%d)" % [title, prog, tgt]
			lbl.add_theme_color_override("font_color", Color(0.84, 0.89, 0.95))
		row.add_child(lbl)

		if (not claimed) and prog >= tgt:
			var claim_btn := Button.new()
			claim_btn.text = "ODBIERZ NAGRODĘ (+%d RUB • +%d ODŁ)" % [rub, sha]
			claim_btn.custom_minimum_size = Vector2(0, 26)
			claim_btn.add_theme_font_size_override("font_size", 11)
			claim_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
			claim_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.42, 0.24, 0.06, 0.96), Color(1.0, 0.82, 0.3), 5))
			claim_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.56, 0.32, 0.08, 1.0), Color(1.0, 0.92, 0.5), 5))
			var bid_copy: String = bid
			claim_btn.pressed.connect(func():
				var res := GameStateManager.claim_bounty(bid_copy)
				if bool(res.get("ok", false)) and player:
					CombatSystem.emit_floating_notice(
						player.global_position + Vector3(0, 2.6, 0),
						"+%d Rubinów  +%d Odłamków!" % [int(res["rubies"]), int(res["shards"])],
						Color(1.0, 0.84, 0.32)
					)
			)
			row.add_child(claim_btn)

	if all_claimed:
		var refresh_btn := Button.new()
		refresh_btn.text = "ODŚWIEŻ ZLECENIA"
		refresh_btn.custom_minimum_size = Vector2(0, 26)
		refresh_btn.add_theme_font_size_override("font_size", 11)
		refresh_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.24, 0.36, 0.95), Color(0.45, 0.84, 1.0), 5))
		refresh_btn.pressed.connect(func(): GameStateManager.reset_daily_bounties())
		_bounties_box.add_child(refresh_btn)


func _refresh_quest(kills: int, target: int) -> void:
	if kills > _last_quest_kills and _combo_label:
		_combo_count = _combo_count + (kills - _last_quest_kills) if _combo_timer > 0.0 else (kills - _last_quest_kills)
		_combo_timer = 4.0
		if _combo_count >= 2:
			_combo_label.text = "COMBO x%d" % _combo_count
			_combo_label.visible = true
	_last_quest_kills = kills
	if _quest_title_label:
		_quest_title_label.text = GameStateManager.quest_title
	if _quest_obj_label:
		if kills >= target and target > 0:
			_quest_obj_label.text = "%s (%d/%d) — WEJDŹ W PORTAL!" % [GameStateManager.quest_objective, kills, target]
			_quest_obj_label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
		else:
			_quest_obj_label.text = "%s (%d/%d)" % [GameStateManager.quest_objective, kills, target]
			_quest_obj_label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))


func _on_rift_missing_keystones(missing: int) -> void:
	if _portal_toast:
		_portal_toast_label.text = "Wymagane 3 Kamienie Portalu (brakuje %d)!" % missing
		_portal_toast.visible = true
		var tw := create_tween()
		tw.tween_interval(3.0)
		tw.tween_callback(func():
			if _portal_toast and (dungeon == null or not dungeon.portal_active):
				_portal_toast.visible = false
		)


func _on_portal_activated(_wave_num: int) -> void:
	if _minimap:
		_minimap.portal_active = true
	if _portal_toast:
		var pname := str(GameStateManager.get_biome_info().get("portalName", "Portal"))
		_portal_toast_label.text = "%s AKTYWOWANY (3/3 KAMIENI)! Wejdź w szczelinę w Komnacie Ołtarza!" % pname.to_upper()
		_portal_toast.visible = true


func _on_portal_entered(summary: Dictionary) -> void:
	if _portal_toast:
		_portal_toast.visible = false
	if _portal_summary_panel == null:
		return
	var cur_b := GameStateManager.get_biome_info()
	var nxt_id := str(cur_b.get("nextBiome", "blood_cathedral"))
	var nxt_b := GameStateManager.get_biome_info(nxt_id)
	var kills := int(summary.get("kills", 0))
	var gold := int(summary.get("gold", 0))
	var items: Array = summary.get("items", [])

	var career := GameStateManager.get_career_stats()
	_portal_summary_title.text = "PODSUMOWANIE WYPRAWY — PORTAL MIĘDZYŚWIATOWY"
	_portal_summary_body.text = (
		"Ukończono: %s  |  Pokonani wrogowie: %d  |  Złoto: +%d  |  Łupy: %d\n" % [
			str(cur_b.get("title", "ŚWIAT")),
			kills,
			gold,
			items.size(),
		] +
		"REKORDY KARIERY: Najwyższy Świat %d (Fala %d)  •  Maks. Kryt: %d  •  Łącznie zabitych: %d  •  Czas gry: %s" % [
			int(career.get("highestWorld", 1)),
			int(career.get("highestWave", 1)),
			int(career.get("biggestCrit", 0)),
			int(career.get("totalKills", 0)),
			GameStateManager.format_play_time(),
		]
	)
	_next_wave_btn.text = "DALEJ: ŚWIAT %d (%s)" % [int(nxt_b.get("worldIndex", 2)), str(nxt_b.get("name", "")).to_upper()]
	_portal_summary_panel.visible = true
	AdsManager.maybe_show_interstitial("mission_end")


func _on_wave_started(wave_num: int) -> void:
	if _minimap:
		_minimap.portal_active = false
	if _portal_toast:
		var bname := str(GameStateManager.get_biome_info().get("name", "Zrujnowany Las"))
		_portal_toast_label.text = "ROZPOCZĘTO FALĘ %d — %s!" % [wave_num, bname]
		_portal_toast.visible = true
		var tw := create_tween()
		tw.tween_interval(2.6)
		tw.tween_callback(func():
			if _portal_toast and (dungeon == null or not dungeon.portal_active):
				_portal_toast.visible = false
		)


func _on_player_died() -> void:
	if _defeat_panel:
		_defeat_panel.visible = true
	AdsManager.maybe_show_interstitial("death")


func _on_loot_collected_banner(_gold: int, item: Dictionary) -> void:
	if item.is_empty() or _loot_banner == null:
		return
	var slot := str(item.get("slot", ""))
	var rar := str(item.get("rarity", "common"))
	var col := InventorySystem.rarity_color(rar)
	var cat := "NOWA ZBROJA"
	if slot == "mainHand":
		cat = "NOWA BROŃ"
	elif slot == "rune":
		cat = "NOWA RUNA"
	elif slot == "consumable":
		cat = "MIKSTURA"

	_loot_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.11, 0.94), col, 8))
	_loot_banner_title.text = "%s: %s" % [cat, InventorySystem.get_display_name(item)]
	_loot_banner_title.add_theme_color_override("font_color", col)
	var max_s := int(item.get("maxSockets", 0))
	var sock_txt := ("  •  Gniazda: %d" % max_s) if max_s > 0 else ""
	_loot_banner_sub.text = "%s%s  (Otwórz EKWIPUNEK [I])" % [InventorySystem.rarity_label_pl(rar), sock_txt]

	_loot_banner.visible = true
	_loot_banner.modulate.a = 1.0
	if _loot_banner_tween and _loot_banner_tween.is_valid():
		_loot_banner_tween.kill()
	_loot_banner_tween = create_tween()
	_loot_banner_tween.tween_interval(3.0)
	_loot_banner_tween.tween_property(_loot_banner, "modulate:a", 0.0, 0.5)
	_loot_banner_tween.tween_callback(func(): _loot_banner.visible = false)


func _on_floating_damage(world_pos: Vector3, amount: int, is_crit: bool, element: String) -> void:
	var col := Color(1.0, 1.0, 1.0) # Crisp pure white for standard hits
	var font_sz := 30
	var text := str(amount)

	if is_crit:
		col = Color(1.0, 0.85, 0.14) # Large radiant gold with exclamation mark
		font_sz = 44
		text = "%d!" % amount
	elif element == "lightning":
		col = Color(0.45, 0.9, 1.0)
		font_sz = 33
	elif element == "cold":
		col = Color(0.32, 0.96, 1.0)
		font_sz = 33
	elif element == "fire":
		col = Color(1.0, 0.5, 0.18)
		font_sz = 33

	_spawn_floating_label(world_pos + Vector3(0.0, 0.35, 0.0), text, col, font_sz, is_crit)


func _on_floating_notice(world_pos: Vector3, text: String, col: Color) -> void:
	_spawn_floating_label(world_pos, text, col, 20, false)


func _acquire_floating_label() -> Label:
	while not _floating_label_pool.is_empty():
		var cand: Label = _floating_label_pool.pop_back()
		if is_instance_valid(cand):
			cand.visible = true
			cand.modulate = Color.WHITE
			return cand
	var fresh := Label.new()
	fresh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_layer.add_child(fresh)
	return fresh


func _recycle_floating_label(lbl: Label) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.visible = false
	if _floating_label_pool.size() < 32:
		_floating_label_pool.append(lbl)
	else:
		lbl.queue_free()


func _spawn_floating_label(world_pos: Vector3, text: String, col: Color, font_size: int, is_crit: bool = false) -> void:
	var lbl := _acquire_floating_label()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 1.0))
	lbl.add_theme_constant_override("outline_size", 9 if is_crit else 7)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.scale = Vector2(1.75, 1.75) if is_crit else Vector2(1.3, 1.3)

	var tw := lbl.create_tween()
	tw.tween_property(lbl, "scale", Vector2(1.08, 1.08) if is_crit else Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	var life := 1.25 if is_crit else 0.95
	_floating_entries.append({
		"label": lbl,
		"pos": world_pos + Vector3(randf_range(-0.55, 0.55), 0.0, randf_range(-0.55, 0.55)),
		"rise": 1.65 if is_crit else 1.5,
		"ttl": life,
		"max_ttl": life,
	})


func _process(dt: float) -> void:

	_pulse_t += dt
	if _help_label and _help_timer > 0.0:
		_help_timer -= dt
		_help_label.visible = _help_timer > 0.0
	if _combo_timer > 0.0:
		_combo_timer -= dt
		if _combo_timer <= 0.0:
			_combo_count = 0
			if _combo_label: _combo_label.visible = false
	var _stats := GameStateManager.get_stats()
	var _hp_ratio := float(_stats.get("currentHp", 1)) / maxf(1.0, float(_stats.get("maxHp", 1)))
	var _low := _hp_ratio <= 0.3 and _hp_ratio > 0.0
	if _lowhp_vignette:
		_lowhp_vignette.color.a = (0.16 + 0.10 * sin(_pulse_t * 5.0)) if _low else 0.0
	if _lowhp_label:
		_lowhp_label.visible = _low and InventorySystem.count_health_potions() > 0
	if _objective_arrow and player and dungeon and dungeon.arena_portal:
		var _cam2 := get_viewport().get_camera_3d()
		var _target_pos: Vector3 = dungeon.arena_portal.global_position + Vector3(0, 2.0, 0)
		var _dist := player.global_position.distance_to(dungeon.arena_portal.global_position)
		if _cam2 and _dist > 14.0:
			var _sp := _cam2.unproject_position(_target_pos)
			var _vp := get_viewport().get_visible_rect().size
			if _cam2.is_position_behind(_target_pos):
				_sp = Vector2(_vp.x - _sp.x, _vp.y)
			var _clamped := Vector2(clampf(_sp.x, 70.0, _vp.x - 170.0), clampf(_sp.y, 200.0, _vp.y - 90.0))
			_objective_arrow.position = _clamped
			_objective_arrow.text = "➤ PORTAL %dm" % int(_dist)
			_objective_arrow.visible = true
		else:
			_objective_arrow.visible = false
	if player:
		for slot in _skill_buttons.keys():
			var btn: SkillButton = _skill_buttons[slot]
			btn.set_cooldown(player.get_skill_cooldown_ratio(slot), player.get_skill_cooldown_remaining(slot))
		if _zone_label:
			_zone_label.text = DungeonController.get_zone_label_for_z(player.global_position.z)
		if _buff_label:
			if player.fury_buff_timer > 0.0:
				_buff_label.visible = true
				_buff_label.text = "• FURIA +50%% (%.0fs)" % ceilf(player.fury_buff_timer)
			else:
				_buff_label.visible = false

	var cam := get_viewport().get_camera_3d()
	for i in range(_floating_entries.size() - 1, -1, -1):
		var entry: Dictionary = _floating_entries[i]
		entry["ttl"] = float(entry["ttl"]) - dt
		entry["pos"] = entry["pos"] + Vector3(0.0, float(entry["rise"]) * dt, 0.0)
		var lbl: Label = entry["label"]
		if float(entry["ttl"]) <= 0.0:
			_recycle_floating_label(lbl)
			_floating_entries.remove_at(i)
		elif cam:
			if cam.is_position_behind(entry["pos"]):
				lbl.visible = false
			else:
				lbl.visible = true
				var screen_pos := cam.unproject_position(entry["pos"])
				var half_w := maxf(24.0, lbl.size.x * 0.5)
				lbl.pivot_offset = Vector2(half_w, lbl.size.y * 0.5)
				lbl.position = screen_pos - Vector2(half_w, lbl.size.y * 0.5)
				var frac := float(entry["ttl"]) / float(entry["max_ttl"])
				lbl.modulate.a = clampf(frac * 1.4, 0.0, 1.0)
