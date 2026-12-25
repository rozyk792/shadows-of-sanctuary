class_name InventoryPanel
extends Control

signal closed

const SLOT_LABELS := {
	"helmet": "Hełm",
	"chest": "Napierśnik",
	"shoulders": "Naram.",
	"gloves": "Rękawice",
	"boots": "Buty",
	"mainHand": "Broń",
	"offHand": "Tarcza",
	"amulet": "Amulet",
	"ring1": "Pierść. I",
	"ring2": "Pierść. II",
	"rune": "Runa",
	"consumable": "Mikstura",
}

const ARMOR_SLOTS := ["helmet", "chest", "shoulders", "gloves", "boots"]
const GEAR_SLOTS := ["mainHand", "offHand", "amulet", "ring1", "ring2"]

const STAT_LABELS := {
	"strength": "Siła",
	"dexterity": "Zręczność",
	"vitality": "Witalność",
	"damage": "Obrażenia",
	"armor": "Pancerz",
	"critChance": "Szansa na Kryt",
	"maxHp": "Maks. HP",
	"maxMana": "Maks. Mana",
	"attackSpeed": "Szybkość Ataku",
	"lifeSteal": "Kradzież Życia",
	"slowChance": "Szansa Spowolnienia",
}

var _active_tab: String = "equip" # "equip" | "sockets" | "forge" | "talents"
var _selected_is_equipped: bool = false
var _selected_equipped_slot: String = ""
var _selected_backpack_index: int = -1

var _currency_label: Label
var _status_label: Label
var _tab_buttons: Dictionary = {}

# Containers per tab
var _tab_equip_box: Control
var _tab_sockets_box: Control
var _tab_forge_box: Control
var _tab_talents_box: Control

# Talents tab widgets
var _talent_points_label: Label
var _talent_cards: Dictionary = {} # branch -> Dictionary(rank_lbl, pips_lbl, bonus_lbl, btn)

# Equip tab widgets
var _stats_label: Label
var _hero_preview: HeroPreviewViewport
var _backpack_header: Label
var _detail_icon: TextureRect
var _detail_icon_frame: PanelContainer
var _detail_title: Label
var _detail_body: Label
var _equip_tiles: Dictionary = {} # slot_name -> Dictionary(btn, icon, badge, sockets, sublabel)
var _backpack_tiles: Array = [] # Array of Dictionary(btn, icon, badge, sockets)
var _btn_primary_action: Button
var _btn_unequip: Button
var _btn_open_socket: Button
var _btn_open_forge: Button
var _btn_salvage: Button
var _btn_salvage_common: Button
var _salvage_common_armed_msec: int = 0
var _btn_sell: Button

# Sockets & Rune Fusion tab widgets
var _sock_gear_list: VBoxContainer
var _sock_item_icon: TextureRect
var _sock_item_title: Label
var _sock_slots_box: VBoxContainer
var _sock_runes_list: VBoxContainer
var _fuse_list: VBoxContainer

# Blacksmith Forge tab widgets
var _forge_gear_list: VBoxContainer
var _forge_card_panel: PanelContainer
var _forge_item_icon: TextureRect
var _forge_item_title: Label
var _forge_preview_label: Label
var _forge_cost_label: Label
var _forge_upgrade_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	GameStateManager.subscribe_state(refresh)
	refresh()


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(refresh)


func _make_box(bg: Color, border: Color, radius: int = 6, border_w: int = 2, glow: Color = Color(0, 0, 0, 0.58), shadow_sz: int = 6, pad_h: int = 10, pad_v: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_top = border_w + 1
	sb.set_corner_radius_all(radius)
	sb.shadow_color = glow
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _tile_style(item: Dictionary, is_selected: bool, is_empty: bool) -> StyleBoxFlat:
	if is_empty:
		var border_empty := Color(0.95, 0.82, 0.45, 0.9) if is_selected else Color(0.28, 0.32, 0.4, 0.72)
		return _make_box(Color(0.055, 0.068, 0.095, 0.94), border_empty, 6, 2 if is_selected else 1, Color(0, 0, 0, 0.45), 3, 2, 2)

	var rar := str(item.get("rarity", "common"))
	var rcol := InventorySystem.rarity_color(rar)
	var upg := int(item.get("upgradeLevel", 0))

	var bg := Color(0.05, 0.055, 0.08, 0.98)
	if rar == "legendary":
		bg = Color(0.14, 0.095, 0.04, 0.98)
	elif rar == "epic":
		bg = Color(0.11, 0.065, 0.15, 0.98)
	elif rar == "rare":
		bg = Color(0.055, 0.095, 0.16, 0.98)
	if upg >= 7:
		bg = bg.lerp(Color(0.24, 0.14, 0.05, 0.98), 0.35)

	var border := Color(1.0, 0.96, 0.65, 1.0) if is_selected else rcol
	var bw := 3 if (is_selected or rar == "legendary" or upg >= 7) else 2
	var glow := Color(rcol.r, rcol.g, rcol.b, 0.55 if (is_selected or upg >= 4 or rar == "legendary") else 0.25)
	var shadow_sz := 8 if (is_selected or upg >= 6) else (5 if rar != "common" else 2)
	return _make_box(bg, border, 6, bw, glow, shadow_sz, 2, 2)


func _create_icon_tile(min_size: Vector2, show_sublabel: bool = false, sublabel_text: String = "") -> Dictionary:
	var btn := Button.new()
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_contents = true
	btn.text = ""

	var root_box := Control.new()
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(root_box)

	var icon := TextureRect.new()
	icon.anchor_left = 0.0
	icon.anchor_top = 0.0
	icon.anchor_right = 1.0
	icon.anchor_bottom = 1.0
	icon.offset_left = 4
	icon.offset_top = 4
	icon.offset_right = -4
	icon.offset_bottom = -16 if show_sublabel else -4
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(icon)

	var badge := Label.new()
	badge.anchor_left = 0.0
	badge.anchor_right = 1.0
	badge.anchor_top = 0.0
	badge.offset_left = 3
	badge.offset_right = -4
	badge.offset_top = 1
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	badge.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.96))
	badge.add_theme_constant_override("outline_size", 3)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(badge)

	var socks := Label.new()
	socks.anchor_left = 0.0
	socks.anchor_right = 1.0
	socks.anchor_bottom = 1.0
	socks.offset_left = 4
	socks.offset_bottom = -16 if show_sublabel else -2
	socks.offset_top = -30 if show_sublabel else -16
	socks.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	socks.add_theme_font_size_override("font_size", 10)
	socks.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	socks.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.96))
	socks.add_theme_constant_override("outline_size", 3)
	socks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(socks)

	var sub: Label = null
	if show_sublabel:
		sub = Label.new()
		sub.text = sublabel_text
		sub.anchor_left = 0.0
		sub.anchor_right = 1.0
		sub.anchor_top = 1.0
		sub.anchor_bottom = 1.0
		sub.offset_top = -15
		sub.offset_bottom = -1
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 10)
		sub.add_theme_color_override("font_color", Color(0.82, 0.84, 0.9))
		sub.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.95))
		sub.add_theme_constant_override("outline_size", 2)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_box.add_child(sub)

	return {"btn": btn, "icon": icon, "badge": badge, "sockets": socks, "sub": sub}


func _update_tile(tile: Dictionary, item: Dictionary, is_selected: bool, placeholder_slot: String = "") -> void:
	var btn: Button = tile["btn"]
	var icon: TextureRect = tile["icon"]
	var badge: Label = tile["badge"]
	var socks: Label = tile["sockets"]
	var sub: Variant = tile.get("sub", null)

	var is_empty := item.is_empty()
	var sb := _tile_style(item, is_selected, is_empty)
	btn.add_theme_stylebox_override("normal", sb)
	var hover_sb: StyleBoxFlat = sb.duplicate()
	hover_sb.border_color = Color(1.0, 0.94, 0.65, 1.0)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)

	if is_empty:
		if placeholder_slot != "":
			icon.texture = InventorySystem.get_slot_placeholder_icon(placeholder_slot)
			icon.modulate = Color(0.38, 0.42, 0.52, 0.28)
		else:
			icon.texture = null
			icon.modulate = Color.WHITE
		badge.text = ""
		socks.text = ""
		btn.tooltip_text = SLOT_LABELS.get(placeholder_slot, "Puste") if placeholder_slot != "" else "Puste miejsce"
		if sub is Label:
			(sub as Label).add_theme_color_override("font_color", Color(0.55, 0.6, 0.68))
		return

	icon.texture = InventorySystem.get_item_icon_texture(item)
	icon.modulate = Color.WHITE

	var upg := int(item.get("upgradeLevel", 0))
	if str(item.get("slot", "")) == "rune":
		var tier := int(item.get("runeTier", 1))
		var roman: String = InventorySystem.ROMAN_TIERS[mini(maxi(0, tier - 1), InventorySystem.ROMAN_TIERS.size() - 1)]
		badge.text = roman
		badge.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	elif upg > 0:
		badge.text = "+%d" % upg
		badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	else:
		badge.text = ""

	var max_s := int(item.get("maxSockets", 0))
	var filled_s := (item.get("sockets", []) as Array).size()
	if max_s > 0:
		var dots := ""
		for s_i in range(max_s):
			dots += "●" if s_i < filled_s else "○"
		socks.text = dots
	else:
		socks.text = ""

	btn.tooltip_text = InventorySystem.get_display_name(item)
	if sub is Label:
		(sub as Label).add_theme_color_override("font_color", InventorySystem.rarity_color(str(item.get("rarity", "common"))))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.025
	frame.anchor_right = 0.975
	frame.anchor_top = 0.03
	frame.anchor_bottom = 0.97
	frame.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.07, 0.098, 0.985), Color(0.76, 0.6, 0.32, 0.95), 10, 2, Color(0, 0, 0, 0.72), 12, 12, 10))
	add_child(frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	frame.add_child(root_vbox)

	# === HEADER ===
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "EKWIPUNEK & KUŹNIA"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.97, 0.84, 0.5))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	title.add_theme_constant_override("outline_size", 4)
	header.add_child(title)

	_currency_label = Label.new()
	_currency_label.add_theme_font_size_override("font_size", 14)
	_currency_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.54))
	header.add_child(_currency_label)

	var close_btn := Button.new()
	close_btn.text = "  X  "
	close_btn.custom_minimum_size = Vector2(44, 34)
	close_btn.add_theme_font_size_override("font_size", 15)
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.82))
	close_btn.add_theme_stylebox_override("normal", _make_box(Color(0.36, 0.1, 0.1), Color(0.88, 0.56, 0.34), 6, 1))
	close_btn.add_theme_stylebox_override("hover", _make_box(Color(0.48, 0.14, 0.14), Color(1.0, 0.72, 0.44), 6, 1))
	close_btn.pressed.connect(func():
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)

	# === TABS + LIVE FEEDBACK ===
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_vbox.add_child(tab_row)

	var tab_defs := [
		{"id": "equip", "label": "EKWIPUNEK I PLECAK"},
		{"id": "sockets", "label": "OSADŹ RUNĘ / POŁĄCZ"},
		{"id": "forge", "label": "KUŹNIA (+0..+10)"},
		{"id": "talents", "label": "TALENTY"},
	]
	for td in tab_defs:
		var tb := Button.new()
		tb.text = str(td["label"])
		tb.custom_minimum_size = Vector2(150, 34)
		tb.add_theme_font_size_override("font_size", 12)
		var tid: String = str(td["id"])
		tb.pressed.connect(func(): _switch_tab(tid))
		tab_row.add_child(tb)
		_tab_buttons[tid] = tb

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
	tab_row.add_child(_status_label)

	# === TAB BODY STACK ===
	var body_stack := Control.new()
	body_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(body_stack)

	_tab_equip_box = _build_equip_tab()
	_tab_equip_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body_stack.add_child(_tab_equip_box)

	_tab_sockets_box = _build_sockets_tab()
	_tab_sockets_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_sockets_box.visible = false
	body_stack.add_child(_tab_sockets_box)

	_tab_forge_box = _build_forge_tab()
	_tab_forge_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_forge_box.visible = false
	body_stack.add_child(_tab_forge_box)

	_tab_talents_box = _build_talents_tab()
	_tab_talents_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_talents_box.visible = false
	body_stack.add_child(_tab_talents_box)

	_style_tab_buttons()


func open_tab(tab_id: String) -> void:
	_switch_tab(tab_id)


# ============================================================
# TAB 1: 3-COLUMN EQUIPMENT + 3D HERO + 5x4 ICON BACKPACK
# ============================================================
func _build_equip_tab() -> Control:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)

	# ----------------------------------------------------------
	# COLUMN 1 (LEFT): HERO STATS + 5 ARMOR SLOTS WITH ICONS
	# ----------------------------------------------------------
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(248, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.082, 0.96), Color(0.42, 0.36, 0.24, 0.88), 8, 1, Color(0, 0, 0, 0.45), 4, 10, 8))
	cols.add_child(left_panel)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_v)

	var stat_title := Label.new()
	stat_title.text = "STATYSTYKI BOHATERA"
	stat_title.add_theme_font_size_override("font_size", 13)
	stat_title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	left_v.add_child(stat_title)

	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", _make_box(Color(0.035, 0.045, 0.068, 0.96), Color(0.32, 0.38, 0.48, 0.7), 6, 1, Color(0, 0, 0, 0.3), 2, 8, 6))
	left_v.add_child(stats_card)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 12)
	_stats_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
	stats_card.add_child(_stats_label)

	var armor_title := Label.new()
	armor_title.text = "PANCERZ (5 SLOTÓW)"
	armor_title.add_theme_font_size_override("font_size", 12)
	armor_title.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96))
	left_v.add_child(armor_title)

	var armor_list := VBoxContainer.new()
	armor_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	armor_list.add_theme_constant_override("separation", 5)
	left_v.add_child(armor_list)

	for slot_name in ARMOR_SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		armor_list.add_child(row)

		var tile := _create_icon_tile(Vector2(56, 56), false)
		var btn: Button = tile["btn"]
		var sname: String = slot_name
		btn.pressed.connect(func(): _select_equipped(sname))
		row.add_child(btn)

		var info_btn := Button.new()
		info_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_btn.custom_minimum_size = Vector2(0, 56)
		info_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		info_btn.clip_text = true
		info_btn.focus_mode = Control.FOCUS_NONE
		info_btn.add_theme_font_size_override("font_size", 11)
		info_btn.add_theme_stylebox_override("normal", _make_box(Color(0.06, 0.075, 0.105, 0.92), Color(0.28, 0.34, 0.44, 0.72), 6, 1, Color(0, 0, 0, 0.2), 2, 8, 4))
		info_btn.add_theme_stylebox_override("hover", _make_box(Color(0.1, 0.13, 0.18, 0.98), Color(0.84, 0.68, 0.34, 0.95), 6, 1, Color(0, 0, 0, 0.2), 2, 8, 4))
		info_btn.pressed.connect(func(): _select_equipped(sname))
		row.add_child(info_btn)

		tile["info_btn"] = info_btn
		_equip_tiles[slot_name] = tile

	# ----------------------------------------------------------
	# COLUMN 2 (CENTER): 3D HERO VIEWPORT + 5 GEAR SLOTS + ROZŁÓŻ / ULEPSZ
	# ----------------------------------------------------------
	var center_panel := PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_stretch_ratio = 1.15
	center_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.082, 0.96), Color(0.55, 0.44, 0.26, 0.92), 8, 1, Color(0, 0, 0, 0.45), 4, 10, 8))
	cols.add_child(center_panel)

	var center_v := VBoxContainer.new()
	center_v.add_theme_constant_override("separation", 8)
	center_panel.add_child(center_v)

	var hero_header := Label.new()
	hero_header.text = "VALERIAN  •  WOJOWNIK CIENIA  (PODGLĄD 3D)"
	hero_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_header.add_theme_font_size_override("font_size", 13)
	hero_header.add_theme_color_override("font_color", Color(0.96, 0.84, 0.5))
	center_v.add_child(hero_header)

	var stage_row := HBoxContainer.new()
	stage_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_row.add_theme_constant_override("separation", 8)
	center_v.add_child(stage_row)

	# 3D Rotatable Hero SubViewport in the middle
	_hero_preview = HeroPreviewViewport.new()
	_hero_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_preview.custom_minimum_size = Vector2(260, 320)
	_hero_preview.camera_distance = 5.05
	_hero_preview.camera_height = 1.48
	_hero_preview.look_target_y = 0.98
	stage_row.add_child(_hero_preview)

	# 5 Equipment/Accessory Slots flanking right of the 3D Hero (Broń, Tarcza, Amulet, 2x Pierścień)
	var gear_col := VBoxContainer.new()
	gear_col.alignment = BoxContainer.ALIGNMENT_CENTER
	gear_col.add_theme_constant_override("separation", 6)
	stage_row.add_child(gear_col)

	for slot_name in GEAR_SLOTS:
		var lbl_text: String = str(SLOT_LABELS.get(slot_name, slot_name))
		var tile := _create_icon_tile(Vector2(76, 76), true, lbl_text)
		var btn: Button = tile["btn"]
		var sname: String = slot_name
		btn.pressed.connect(func(): _select_equipped(sname))
		gear_col.add_child(btn)
		_equip_tiles[slot_name] = tile

	# Bottom Primary Action Row directly beneath the 3D Hero: ROZŁÓŻ + ULEPSZ + OSADŹ RUNĘ
	var center_actions := HBoxContainer.new()
	center_actions.add_theme_constant_override("separation", 8)
	center_v.add_child(center_actions)

	_btn_salvage = Button.new()
	_btn_salvage.text = "ROZŁÓŻ"
	_btn_salvage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_salvage.custom_minimum_size = Vector2(0, 40)
	_btn_salvage.add_theme_font_size_override("font_size", 14)
	_btn_salvage.add_theme_color_override("font_color", Color(0.95, 0.88, 1.0))
	_btn_salvage.add_theme_stylebox_override("normal", _make_box(Color(0.24, 0.12, 0.34), Color(0.76, 0.44, 0.96), 6, 2))
	_btn_salvage.add_theme_stylebox_override("hover", _make_box(Color(0.34, 0.16, 0.46), Color(0.88, 0.62, 1.0), 6, 2))
	_btn_salvage.pressed.connect(_on_salvage_pressed)
	center_actions.add_child(_btn_salvage)

	_btn_open_forge = Button.new()
	_btn_open_forge.text = "ULEPSZ"
	_btn_open_forge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_open_forge.custom_minimum_size = Vector2(0, 40)
	_btn_open_forge.add_theme_font_size_override("font_size", 14)
	_btn_open_forge.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	_btn_open_forge.add_theme_stylebox_override("normal", _make_box(Color(0.42, 0.22, 0.06), Color(0.98, 0.74, 0.24), 6, 2))
	_btn_open_forge.add_theme_stylebox_override("hover", _make_box(Color(0.56, 0.3, 0.08), Color(1.0, 0.88, 0.45), 6, 2))
	_btn_open_forge.pressed.connect(func(): _switch_tab("forge"))
	center_actions.add_child(_btn_open_forge)

	_btn_open_socket = Button.new()
	_btn_open_socket.text = "OSADŹ RUNĘ"
	_btn_open_socket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_open_socket.custom_minimum_size = Vector2(0, 40)
	_btn_open_socket.add_theme_font_size_override("font_size", 13)
	_btn_open_socket.add_theme_color_override("font_color", Color(0.82, 0.96, 1.0))
	_btn_open_socket.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.22, 0.34), Color(0.32, 0.78, 1.0), 6, 2))
	_btn_open_socket.add_theme_stylebox_override("hover", _make_box(Color(0.12, 0.3, 0.46), Color(0.56, 0.9, 1.0), 6, 2))
	_btn_open_socket.pressed.connect(func(): _switch_tab("sockets"))
	center_actions.add_child(_btn_open_socket)

	# ----------------------------------------------------------
	# COLUMN 3 (RIGHT): 5x4 ICON BACKPACK GRID + SELECTED ITEM DETAILS
	# ----------------------------------------------------------
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.05
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.082, 0.96), Color(0.42, 0.36, 0.24, 0.88), 8, 1, Color(0, 0, 0, 0.45), 4, 10, 8))
	cols.add_child(right_panel)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_v)

	_backpack_header = Label.new()
	_backpack_header.text = "PLECAK (SIATKA 5×8)"
	_backpack_header.add_theme_font_size_override("font_size", 13)
	_backpack_header.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	right_v.add_child(_backpack_header)

	_btn_salvage_common = Button.new()
	_btn_salvage_common.text = "ROZŁÓŻ ZWYKŁE"
	_btn_salvage_common.custom_minimum_size = Vector2(0, 34)
	_btn_salvage_common.add_theme_font_size_override("font_size", 13)
	_btn_salvage_common.add_theme_color_override("font_color", Color(0.95, 0.9, 0.98))
	_btn_salvage_common.add_theme_stylebox_override("normal", _make_box(Color(0.2, 0.11, 0.3), Color(0.7, 0.46, 0.92), 6, 1))
	_btn_salvage_common.add_theme_stylebox_override("hover", _make_box(Color(0.3, 0.16, 0.42), Color(0.86, 0.62, 1.0), 6, 2))
	_btn_salvage_common.pressed.connect(_on_salvage_common_pressed)
	right_v.add_child(_btn_salvage_common)

	var bp_scroll := ScrollContainer.new()
	bp_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bp_scroll.size_flags_stretch_ratio = 1.35
	bp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_v.add_child(bp_scroll)

	var bp_grid := GridContainer.new()
	bp_grid.columns = 5
	bp_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_grid.add_theme_constant_override("h_separation", 6)
	bp_grid.add_theme_constant_override("v_separation", 6)
	bp_scroll.add_child(bp_grid)

	# 5x8 grid (40 slots, scrollable)
	for i in range(InventorySystem.MAX_BACKPACK_SLOTS):
		var tile := _create_icon_tile(Vector2(66, 66), false)
		var btn: Button = tile["btn"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		btn.pressed.connect(func(): _select_backpack(idx))
		bp_grid.add_child(btn)
		_backpack_tiles.append(tile)

	# Bottom Selected Item Inspector Card
	var detail_card := PanelContainer.new()
	detail_card.custom_minimum_size = Vector2(0, 178)
	detail_card.add_theme_stylebox_override("panel", _make_box(Color(0.035, 0.045, 0.068, 0.98), Color(0.52, 0.44, 0.28, 0.86), 8, 1, Color(0, 0, 0, 0.4), 4, 10, 8))
	right_v.add_child(detail_card)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	detail_card.add_child(dv)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 10)
	dv.add_child(d_top)

	_detail_icon_frame = PanelContainer.new()
	_detail_icon_frame.custom_minimum_size = Vector2(58, 58)
	_detail_icon_frame.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.075, 0.11), Color(0.4, 0.44, 0.54), 6, 2, Color(0, 0, 0, 0.4), 3, 2, 2))
	d_top.add_child(_detail_icon_frame)

	_detail_icon = TextureRect.new()
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.custom_minimum_size = Vector2(50, 50)
	_detail_icon_frame.add_child(_detail_icon)

	var d_meta := VBoxContainer.new()
	d_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_meta.add_theme_constant_override("separation", 2)
	d_top.add_child(d_meta)

	_detail_title = Label.new()
	_detail_title.text = "Wybierz przedmiot"
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.add_theme_font_size_override("font_size", 14)
	_detail_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	d_meta.add_child(_detail_title)

	_detail_body = Label.new()
	_detail_body.text = "Kliknij ikonę w plecaku lub na bohaterze, aby zobaczyć statystyki i bonusy."
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_font_size_override("font_size", 11)
	_detail_body.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	d_meta.add_child(_detail_body)

	var d_actions := HBoxContainer.new()
	d_actions.add_theme_constant_override("separation", 6)
	dv.add_child(d_actions)

	_btn_primary_action = Button.new()
	_btn_primary_action.text = "ZAŁÓŻ"
	_btn_primary_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_primary_action.custom_minimum_size = Vector2(0, 32)
	_btn_primary_action.add_theme_font_size_override("font_size", 12)
	_btn_primary_action.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.34, 0.16), Color(0.46, 0.86, 0.42), 6, 1))
	_btn_primary_action.pressed.connect(_on_primary_action_pressed)
	d_actions.add_child(_btn_primary_action)

	_btn_unequip = Button.new()
	_btn_unequip.text = "ZDEJMIJ"
	_btn_unequip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_unequip.custom_minimum_size = Vector2(0, 32)
	_btn_unequip.add_theme_font_size_override("font_size", 12)
	_btn_unequip.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.2, 0.28), Color(0.56, 0.68, 0.84), 6, 1))
	_btn_unequip.pressed.connect(_on_unequip_pressed)
	d_actions.add_child(_btn_unequip)

	_btn_sell = Button.new()
	_btn_sell.text = "SPRZEDAJ"
	_btn_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_sell.custom_minimum_size = Vector2(0, 32)
	_btn_sell.add_theme_font_size_override("font_size", 12)
	_btn_sell.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.22, 0.08), Color(0.88, 0.68, 0.28), 6, 1))
	_btn_sell.pressed.connect(_on_sell_pressed)
	d_actions.add_child(_btn_sell)

	return cols


# ============================================================
# TAB 2: RUNE SOCKETS & RUNE FUSION (WITH 2D ICONS)
# ============================================================
func _build_sockets_tab() -> Control:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)

	# Left: Gear with sockets
	var gear_panel := PanelContainer.new()
	gear_panel.custom_minimum_size = Vector2(310, 0)
	gear_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.082, 0.96), Color(0.38, 0.44, 0.56, 0.85), 8, 1))
	cols.add_child(gear_panel)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 6)
	gear_panel.add_child(gv)

	var glbl := Label.new()
	glbl.text = "1. WYBIERZ BROŃ LUB ZBROJĘ"
	glbl.add_theme_font_size_override("font_size", 13)
	glbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	gv.add_child(glbl)

	var gscroll := ScrollContainer.new()
	gscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gv.add_child(gscroll)

	_sock_gear_list = VBoxContainer.new()
	_sock_gear_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sock_gear_list.add_theme_constant_override("separation", 5)
	gscroll.add_child(_sock_gear_list)

	# Middle: Sockets of selected item + backpack runes to insert
	var mid_panel := PanelContainer.new()
	mid_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.082, 0.96), Color(0.3, 0.68, 0.95, 0.88), 8, 1))
	cols.add_child(mid_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	mid_panel.add_child(mv)

	var m_head := HBoxContainer.new()
	m_head.add_theme_constant_override("separation", 10)
	mv.add_child(m_head)

	_sock_item_icon = TextureRect.new()
	_sock_item_icon.custom_minimum_size = Vector2(46, 46)
	_sock_item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sock_item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_head.add_child(_sock_item_icon)

	_sock_item_title = Label.new()
	_sock_item_title.text = "2. GNIAZDA RUN"
	_sock_item_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sock_item_title.add_theme_font_size_override("font_size", 15)
	_sock_item_title.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
	m_head.add_child(_sock_item_title)

	_sock_slots_box = VBoxContainer.new()
	_sock_slots_box.add_theme_constant_override("separation", 6)
	mv.add_child(_sock_slots_box)

	var rlbl := Label.new()
	rlbl.text = "RUNY W PLECAKU (KLIKNIJ, ABY OSADZIĆ):"
	rlbl.add_theme_font_size_override("font_size", 12)
	rlbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.5))
	mv.add_child(rlbl)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(rscroll)

	_sock_runes_list = VBoxContainer.new()
	_sock_runes_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sock_runes_list.add_theme_constant_override("separation", 5)
	rscroll.add_child(_sock_runes_list)

	# Right: Rune Fusion (3 -> 1 higher tier)
	var fuse_panel := PanelContainer.new()
	fuse_panel.custom_minimum_size = Vector2(310, 0)
	fuse_panel.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.055, 0.088, 0.96), Color(0.76, 0.44, 0.96, 0.88), 8, 1))
	cols.add_child(fuse_panel)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	fuse_panel.add_child(fv)

	var flbl := Label.new()
	flbl.text = "3. POŁĄCZ RUNY (3× -> WYŻSZY KRĄG)"
	flbl.add_theme_font_size_override("font_size", 13)
	flbl.add_theme_color_override("font_color", Color(0.86, 0.62, 1.0))
	fv.add_child(flbl)

	var fhint := Label.new()
	fhint.text = "Połącz 3 identyczne runy tego samego poziomu (np. 3× Runa Płomieni I), aby wykonać potężniejszą runę wyższego kręgu (+65% mocy)."
	fhint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fhint.add_theme_font_size_override("font_size", 11)
	fhint.add_theme_color_override("font_color", Color(0.76, 0.8, 0.88))
	fv.add_child(fhint)

	var fscroll := ScrollContainer.new()
	fscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_child(fscroll)

	_fuse_list = VBoxContainer.new()
	_fuse_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fuse_list.add_theme_constant_override("separation", 6)
	fscroll.add_child(_fuse_list)

	return cols


# ============================================================
# TAB 3: BLACKSMITH FORGE (+0 TO +10 WITH 2D ICONS)
# ============================================================
func _build_forge_tab() -> Control:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)

	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(360, 0)
	list_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.082, 0.96), Color(0.42, 0.36, 0.26, 0.88), 8, 1))
	cols.add_child(list_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	list_panel.add_child(lv)

	var llbl := Label.new()
	llbl.text = "WYBIERZ PRZEDMIOT DO ULEPSZENIA (+0 → +10)"
	llbl.add_theme_font_size_override("font_size", 13)
	llbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.36))
	lv.add_child(llbl)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(lscroll)

	_forge_gear_list = VBoxContainer.new()
	_forge_gear_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forge_gear_list.add_theme_constant_override("separation", 5)
	lscroll.add_child(_forge_gear_list)

	# Right: Forge Anvil Card
	_forge_card_panel = PanelContainer.new()
	_forge_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forge_card_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.065, 0.09, 0.98), Color(0.95, 0.68, 0.24, 0.94), 10, 2, Color(0.95, 0.55, 0.14, 0.35), 10, 16, 14))
	cols.add_child(_forge_card_panel)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 12)
	_forge_card_panel.add_child(fv)

	var forge_top := HBoxContainer.new()
	forge_top.add_theme_constant_override("separation", 14)
	fv.add_child(forge_top)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(92, 92)
	icon_box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.05, 0.075), Color(0.92, 0.68, 0.26), 8, 2, Color(0.95, 0.55, 0.14, 0.4), 8, 4, 4))
	forge_top.add_child(icon_box)

	_forge_item_icon = TextureRect.new()
	_forge_item_icon.custom_minimum_size = Vector2(82, 82)
	_forge_item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_forge_item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.add_child(_forge_item_icon)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	forge_top.add_child(title_box)

	_forge_item_title = Label.new()
	_forge_item_title.text = "KOWADŁO KOWALA SANKTUARIUM"
	_forge_item_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_forge_item_title.add_theme_font_size_override("font_size", 20)
	_forge_item_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48))
	title_box.add_child(_forge_item_title)

	_forge_preview_label = Label.new()
	_forge_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_forge_preview_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_forge_preview_label.add_theme_font_size_override("font_size", 14)
	_forge_preview_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
	fv.add_child(_forge_preview_label)

	_forge_cost_label = Label.new()
	_forge_cost_label.add_theme_font_size_override("font_size", 15)
	_forge_cost_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.45))
	fv.add_child(_forge_cost_label)

	_forge_upgrade_btn = Button.new()
	_forge_upgrade_btn.text = "WYKUJ ULEPSZENIE (+12% OBR / PANC)"
	_forge_upgrade_btn.custom_minimum_size = Vector2(0, 50)
	_forge_upgrade_btn.add_theme_font_size_override("font_size", 16)
	_forge_upgrade_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	_forge_upgrade_btn.add_theme_stylebox_override("normal", _make_box(Color(0.54, 0.24, 0.06), Color(1.0, 0.78, 0.28), 8, 2, Color(1.0, 0.58, 0.14, 0.45), 8))
	_forge_upgrade_btn.add_theme_stylebox_override("hover", _make_box(Color(0.68, 0.32, 0.08), Color(1.0, 0.9, 0.48), 8, 2, Color(1.0, 0.7, 0.22, 0.55), 10))
	_forge_upgrade_btn.pressed.connect(_on_forge_upgrade_pressed)
	fv.add_child(_forge_upgrade_btn)

	return cols


# ============================================================
# TAB 4: PASSIVE TALENT TREE (FURIA / BASTION / ARKANA)
# ============================================================
func _build_talents_tab() -> Control:
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)

	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.1, 0.96), Color(0.76, 0.56, 0.28, 0.9), 8, 1))
	root_v.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_h)

	_talent_points_label = Label.new()
	_talent_points_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_points_label.add_theme_font_size_override("font_size", 16)
	_talent_points_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	top_h.add_child(_talent_points_label)

	var reset_btn := Button.new()
	reset_btn.text = "RESETUJ TALENTY (DARMOWY)"
	reset_btn.custom_minimum_size = Vector2(210, 34)
	reset_btn.add_theme_font_size_override("font_size", 12)
	reset_btn.add_theme_stylebox_override("normal", _make_box(Color(0.24, 0.12, 0.14), Color(0.84, 0.44, 0.44), 6, 1))
	reset_btn.pressed.connect(func():
		GameStateManager.reset_talents()
		_set_status("Zresetowano punkty talentów!", Color(0.85, 0.92, 1.0))
		refresh()
	)
	top_h.add_child(reset_btn)

	var branch_row := HBoxContainer.new()
	branch_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	branch_row.add_theme_constant_override("separation", 14)
	root_v.add_child(branch_row)

	var branches := [
		{
			"id": "fury",
			"title": "FURIA",
			"subtitle": "GAŁĄŹ ATAKU I KRYTYKÓW",
			"icon": "res://art/icons/weapon_flame_sword.png",
			"color": Color(1.0, 0.42, 0.22),
			"per_rank": "Na rangę:\n  • +5% obrażeń bazowych\n  • +2% szansy na trafienie krytyczne",
			"btn": "ROZWIŃ FURIĘ (+1)",
		},
		{
			"id": "bastion",
			"title": "BASTION",
			"subtitle": "GAŁĄŹ WYTRZYMAŁOŚCI I PANCERZA",
			"icon": "res://art/icons/armor_shield_epic.png",
			"color": Color(0.95, 0.76, 0.3),
			"per_rank": "Na rangę:\n  • +8% maksymalnego HP\n  • +6% pancerza",
			"btn": "ROZWIŃ BASTION (+1)",
		},
		{
			"id": "arcane",
			"title": "ARKANA",
			"subtitle": "GAŁĄŹ MANY I CZASU ODNOWIENIA",
			"icon": "res://art/icons/rune_lightning.png",
			"color": Color(0.32, 0.82, 1.0),
			"per_rank": "Na rangę:\n  • +10% regeneracji many\n  • -4% czasu odnowienia umiejętności",
			"btn": "ROZWIŃ ARKANĘ (+1)",
		},
	]

	for br in branches:
		var bid: String = str(br["id"])
		var bcol: Color = br["color"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.062, 0.092, 0.98), bcol, 10, 2, Color(bcol.r, bcol.g, bcol.b, 0.25), 8, 14, 14))
		branch_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)

		var head_c := CenterContainer.new()
		cv.add_child(head_c)

		var ico_frame := PanelContainer.new()
		ico_frame.custom_minimum_size = Vector2(96, 96)
		ico_frame.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.04, 0.06), bcol, 10, 2, Color(bcol.r, bcol.g, bcol.b, 0.4), 6, 4, 4))
		head_c.add_child(ico_frame)

		var ico := TextureRect.new()
		ico.texture = InventorySystem.load_icon_texture(str(br["icon"]))
		ico.custom_minimum_size = Vector2(84, 84)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico_frame.add_child(ico)

		var title_l := Label.new()
		title_l.text = str(br["title"])
		title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_l.add_theme_font_size_override("font_size", 22)
		title_l.add_theme_color_override("font_color", bcol)
		cv.add_child(title_l)

		var sub_l := Label.new()
		sub_l.text = str(br["subtitle"])
		sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_l.add_theme_font_size_override("font_size", 11)
		sub_l.add_theme_color_override("font_color", Color(0.75, 0.8, 0.88))
		cv.add_child(sub_l)

		var rank_l := Label.new()
		rank_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank_l.add_theme_font_size_override("font_size", 16)
		rank_l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
		cv.add_child(rank_l)

		var pips_l := Label.new()
		pips_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pips_l.add_theme_font_size_override("font_size", 16)
		pips_l.add_theme_color_override("font_color", bcol)
		cv.add_child(pips_l)

		var per_l := Label.new()
		per_l.text = str(br["per_rank"])
		per_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		per_l.add_theme_font_size_override("font_size", 13)
		per_l.add_theme_color_override("font_color", Color(0.86, 0.9, 0.95))
		cv.add_child(per_l)

		var bonus_l := Label.new()
		bonus_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bonus_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bonus_l.add_theme_font_size_override("font_size", 13)
		bonus_l.add_theme_color_override("font_color", Color(0.65, 0.96, 0.7))
		cv.add_child(bonus_l)

		var spend_btn := Button.new()
		spend_btn.text = str(br["btn"])
		spend_btn.custom_minimum_size = Vector2(0, 44)
		spend_btn.add_theme_font_size_override("font_size", 14)
		spend_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
		spend_btn.add_theme_stylebox_override("normal", _make_box(Color(bcol.r * 0.35, bcol.g * 0.25, bcol.b * 0.25, 0.96), bcol, 8, 2))
		spend_btn.add_theme_stylebox_override("hover", _make_box(Color(bcol.r * 0.48, bcol.g * 0.35, bcol.b * 0.35, 1.0), Color(1.0, 0.95, 0.75), 8, 2))
		spend_btn.pressed.connect(func():
			var res := GameStateManager.spend_talent_point(bid)
			if res == "OK":
				_set_status("Rozwinięto talent: %s!" % str(br["title"]), bcol)
			else:
				_set_status(res, Color(1.0, 0.45, 0.42))
			refresh()
		)
		cv.add_child(spend_btn)

		_talent_cards[bid] = {
			"rank": rank_l,
			"pips": pips_l,
			"bonus": bonus_l,
			"btn": spend_btn,
		}

	return root_v


# ============================================================
# HELPERS & TAB SWITCHING
# ============================================================
func _make_icon_row_button(item: Dictionary, label_text: String, is_selected: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 44)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = ""
	var sb := _tile_style(item, is_selected, false)
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", sb)
	var hsb: StyleBoxFlat = sb.duplicate()
	hsb.border_color = Color(1.0, 0.94, 0.62)
	btn.add_theme_stylebox_override("hover", hsb)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 6
	hbox.offset_right = -6
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hbox)

	var tr := TextureRect.new()
	tr.texture = InventorySystem.get_item_icon_texture(item)
	tr.custom_minimum_size = Vector2(34, 34)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(tr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", InventorySystem.rarity_color(str(item.get("rarity", "common"))))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)

	return btn


func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_tab_equip_box.visible = (tab_id == "equip")
	_tab_sockets_box.visible = (tab_id == "sockets")
	_tab_forge_box.visible = (tab_id == "forge")
	if _tab_talents_box:
		_tab_talents_box.visible = (tab_id == "talents")
	_style_tab_buttons()
	refresh()


func _style_tab_buttons() -> void:
	for tid in _tab_buttons.keys():
		var tb: Button = _tab_buttons[tid]
		var active := (str(tid) == _active_tab)
		if active:
			tb.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.18, 0.08), Color(0.98, 0.78, 0.34), 6, 2))
			tb.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
		else:
			tb.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.1, 0.14), Color(0.38, 0.42, 0.52), 6, 1))
			tb.add_theme_color_override("font_color", Color(0.76, 0.8, 0.88))


func _set_status(msg: String, col: Color = Color(0.62, 0.92, 1.0)) -> void:
	if _status_label:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)


func _select_equipped(slot_name: String) -> void:
	_selected_is_equipped = true
	_selected_equipped_slot = slot_name
	_selected_backpack_index = -1
	refresh()


func _select_backpack(idx: int) -> void:
	_selected_is_equipped = false
	_selected_equipped_slot = ""
	_selected_backpack_index = idx
	refresh()


func _get_selected_target_key() -> Variant:
	if _selected_is_equipped:
		return _selected_equipped_slot
	return _selected_backpack_index


func _get_selected_item() -> Dictionary:
	var save := GameStateManager.get_save_data()
	if _selected_is_equipped and _selected_equipped_slot != "":
		var eq: Dictionary = save.get("equipped", {})
		var it = eq.get(_selected_equipped_slot, null)
		return it if it is Dictionary else {}
	if _selected_backpack_index >= 0:
		var bp: Array = save.get("backpack", [])
		if _selected_backpack_index < bp.size() and bp[_selected_backpack_index] is Dictionary:
			return bp[_selected_backpack_index]
	return {}


func _format_modifier(stat: String, val: float) -> String:
	var label := str(STAT_LABELS.get(stat, stat))
	if stat == "critChance" or stat == "attackSpeed" or stat == "lifeSteal" or stat == "slowChance":
		return "+%d%% %s" % [int(round(val * 100.0)), label]
	return "+%d %s" % [int(round(val)), label]


func _collect_gear_entries() -> Array:
	var save := GameStateManager.get_save_data()
	var eq: Dictionary = save.get("equipped", {})
	var bp: Array = save.get("backpack", [])
	var out: Array = []

	for s in GameStateManager.EQUIPMENT_SLOTS:
		var it = eq.get(s, null)
		if it is Dictionary and not (it as Dictionary).is_empty():
			out.append({"is_equipped": true, "key": s, "item": it, "prefix": "[ZAŁOŻ.]"})

	for i in range(bp.size()):
		var it = bp[i]
		if it is Dictionary and GameStateManager.is_equipment_slot(str((it as Dictionary).get("slot", ""))):
			out.append({"is_equipped": false, "key": i, "item": it, "prefix": "[PLECAK]"})
	return out


func _ensure_gear_selection() -> void:
	var sel := _get_selected_item()
	if not sel.is_empty() and GameStateManager.is_equipment_slot(str(sel.get("slot", ""))):
		return
	var entries := _collect_gear_entries()
	if not entries.is_empty():
		var first: Dictionary = entries[0]
		_selected_is_equipped = bool(first["is_equipped"])
		if _selected_is_equipped:
			_selected_equipped_slot = str(first["key"])
			_selected_backpack_index = -1
		else:
			_selected_equipped_slot = ""
			_selected_backpack_index = int(first["key"])


# ============================================================
# MAIN REFRESH
# ============================================================
func refresh() -> void:
	if not is_inside_tree():
		return
	var save := GameStateManager.get_save_data()
	var stats := GameStateManager.get_stats()

	if _get_selected_item().is_empty():
		var bp: Array = save.get("backpack", [])
		if bp.size() > 0:
			_selected_is_equipped = false
			_selected_equipped_slot = ""
			_selected_backpack_index = 0
		else:
			_ensure_gear_selection()

	_currency_label.text = "Złoto: %d   |   Odłamki: %d   |   Rubiny: %d" % [
		int(save.get("gold", 0)),
		int(save.get("shards", 0)),
		int(save.get("rubies", 0)),
	]

	_refresh_equip_tab(save, stats)
	var avail_pts := GameStateManager.get_available_talent_points()
	if _tab_buttons.has("talents"):
		var tbtn: Button = _tab_buttons["talents"]
		tbtn.text = ("TALENTY (%d PKT)" % avail_pts) if avail_pts > 0 else "TALENTY"

	if _active_tab == "sockets":
		_refresh_sockets_tab(save)
	elif _active_tab == "forge":
		_refresh_forge_tab(save)
	elif _active_tab == "talents":
		_refresh_talents_tab()


func _refresh_talents_tab() -> void:
	var talents := GameStateManager.get_talents()
	var total_pts := GameStateManager.get_total_talent_points()
	var spent_pts := GameStateManager.get_spent_talent_points()
	var avail_pts := GameStateManager.get_available_talent_points()
	var max_r := GameStateManager.MAX_TALENT_RANK

	if _talent_points_label:
		_talent_points_label.text = "DOSTĘPNE PUNKTY TALENTU: %d   (Wydane: %d / %d  •  1 pkt za każdy poziom bohatera)" % [avail_pts, spent_pts, total_pts]

	for bid in ["fury", "bastion", "arcane"]:
		if not _talent_cards.has(bid):
			continue
		var card: Dictionary = _talent_cards[bid]
		var r := clampi(int(talents.get(bid, 0)), 0, max_r)
		(card["rank"] as Label).text = "Ranga: %d / %d" % [r, max_r]
		var pips := ""
		for pi in range(max_r):
			pips += "■ " if pi < r else "□ "
		(card["pips"] as Label).text = pips.strip_edges()

		var b_lbl: Label = card["bonus"]
		if bid == "fury":
			b_lbl.text = "Aktywny bonus:\n  +%d%% Obrażeń  •  +%d%% Szansy na Kryt" % [r * 5, r * 2]
		elif bid == "bastion":
			b_lbl.text = "Aktywny bonus:\n  +%d%% Maks. HP  •  +%d%% Pancerza" % [r * 8, r * 6]
		else:
			b_lbl.text = "Aktywny bonus:\n  +%d%% Regen Many  •  -%d%% Czasu Odnowienia" % [r * 10, r * 4]

		var btn: Button = card["btn"]
		btn.disabled = (avail_pts <= 0 or r >= max_r)


func _refresh_equip_tab(save: Dictionary, stats: Dictionary) -> void:
	var attrs: Dictionary = stats.get("attributes", {})
	var eq: Dictionary = save.get("equipped", {})
	var bp: Array = save.get("backpack", [])

	_stats_label.text = (
		"Poz. %d  |  HP: %d/%d  |  Mana: %d\n" % [
			int(stats.get("level", 1)),
			int(stats.get("currentHp", 500)),
			int(stats.get("maxHp", 500)),
			int(stats.get("maxMana", 100)),
		] +
		"OBR: %d   |   PANC: %d   |   Kryt: %.1f%%\n" % [
			int(stats.get("baseDamage", 80)),
			int(stats.get("armor", 70)),
			float(stats.get("critChance", 0.05)) * 100.0,
		] +
		"Szybk.Ataku: +%d%%  |  Kradzież Życia: %d%%\n" % [
			int(round(float(stats.get("attackSpeed", 0.0)) * 100.0)),
			int(round(float(stats.get("lifeSteal", 0.0)) * 100.0)),
		] +
		"Siła: %d   •   Zręcz.: %d   •   Wit.: %d" % [
			int(attrs.get("strength", 25)),
			int(attrs.get("dexterity", 14)),
			int(attrs.get("vitality", 20)),
		]
	)

	# Update 10 equipment icon tiles (5 armor left + 5 gear right)
	for slot_name in _equip_tiles.keys():
		var tile: Dictionary = _equip_tiles[slot_name]
		var it = eq.get(slot_name, null)
		var item_dict: Dictionary = it if (it is Dictionary) else {}
		var is_sel := _selected_is_equipped and _selected_equipped_slot == str(slot_name)
		_update_tile(tile, item_dict, is_sel, str(slot_name))

		if tile.has("info_btn"):
			var ib: Button = tile["info_btn"]
			var slot_lbl: String = str(SLOT_LABELS.get(slot_name, slot_name))
			if item_dict.is_empty():
				ib.text = "%s\n(Pusty slot)" % slot_lbl
				ib.add_theme_color_override("font_color", Color(0.56, 0.62, 0.7))
			else:
				var dname := InventorySystem.get_display_name(item_dict)
				var rar := str(item_dict.get("rarity", "common"))
				var max_s := int(item_dict.get("maxSockets", 0))
				var sock_txt := "  [%d/%d run]" % [(item_dict.get("sockets", []) as Array).size(), max_s] if max_s > 0 else ""
				ib.text = "%s%s\n%s" % [slot_lbl, sock_txt, dname]
				ib.add_theme_color_override("font_color", InventorySystem.rarity_color(rar))

	# Update 5x4 (up to 25) Backpack Icon Grid
	var visible_cap := maxi(20, bp.size())
	_backpack_header.text = "PLECAK (SIATKA 5×8  •  %d/%d)" % [bp.size(), InventorySystem.MAX_BACKPACK_SLOTS]
	for i in range(_backpack_tiles.size()):
		var tile: Dictionary = _backpack_tiles[i]
		var btn: Button = tile["btn"]
		btn.visible = (i < visible_cap)
		var is_sel := (not _selected_is_equipped) and _selected_backpack_index == i
		if i < bp.size() and bp[i] is Dictionary:
			_update_tile(tile, bp[i], is_sel, "")
		else:
			_update_tile(tile, {}, is_sel, "")

	_refresh_selected_detail()


func _refresh_selected_detail() -> void:
	var item := _get_selected_item()
	if item.is_empty():
		_detail_icon.texture = null
		_detail_icon_frame.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.09), Color(0.32, 0.36, 0.46), 6, 1, Color(0, 0, 0, 0.3), 2, 2, 2))
		_detail_title.text = "Wybierz przedmiot"
		_detail_title.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92))
		_detail_body.text = "Kliknij dowolną ikonę w plecaku (5×8) lub na bohaterze, aby zobaczyć statystyki, gniazda run i opcje kowala."
		_btn_primary_action.disabled = true
		_btn_unequip.disabled = true
		_btn_open_socket.disabled = true
		_btn_open_forge.disabled = true
		_btn_salvage.disabled = true
		_btn_sell.disabled = true
		return

	var rar := str(item.get("rarity", "common"))
	var rcol := InventorySystem.rarity_color(rar)
	var slot := str(item.get("slot", ""))
	var upg := int(item.get("upgradeLevel", 0))
	var mult := 1.0 + 0.12 * float(upg)

	_detail_icon.texture = InventorySystem.get_item_icon_texture(item)
	_detail_icon_frame.add_theme_stylebox_override("panel", _tile_style(item, false, false))
	_detail_title.text = "%s  [%s]" % [InventorySystem.get_display_name(item), InventorySystem.rarity_label_pl(rar)]
	_detail_title.add_theme_color_override("font_color", rcol)

	var lines: Array[String] = []
	var slot_txt := str(SLOT_LABELS.get(slot, slot))
	if upg > 0:
		slot_txt += "  •  Kuźnia +%d (+%d%%)" % [upg, upg * 12]
	lines.append(slot_txt)

	var mod_parts: Array[String] = []
	for mod in item.get("modifiers", []):
		if mod is Dictionary:
			var st := str((mod as Dictionary).get("stat", ""))
			var v := float((mod as Dictionary).get("value", 0.0))
			if st == "damage" or st == "armor":
				v = round(v * mult)
			mod_parts.append(_format_modifier(st, v))
	if not mod_parts.is_empty():
		lines.append(" • ".join(mod_parts))
	if item.has("healAmount"):
		lines.append("Leczenie: +%d HP" % int(item["healAmount"]))

	var max_s := int(item.get("maxSockets", 0))
	if max_s > 0:
		var socks: Array = item.get("sockets", [])
		var s_names: Array[String] = []
		for r in socks:
			if r is Dictionary:
				s_names.append(str((r as Dictionary).get("name", "Runa")))
		var r_str := ", ".join(s_names) if not s_names.is_empty() else "puste"
		lines.append("Gniazda run (%d/%d): %s" % [socks.size(), max_s, r_str])
	elif slot == "rune":
		lines.append("Przejdź do 'OSADŹ RUNĘ', aby włożyć w broń/zbroję lub połączyć 3×.")

	_detail_body.text = "\n".join(lines)

	var is_gear := GameStateManager.is_equipment_slot(slot)
	_btn_unequip.disabled = not _selected_is_equipped
	_btn_salvage.disabled = _selected_is_equipped or (slot == "consumable")
	_btn_sell.disabled = _selected_is_equipped
	_btn_open_socket.disabled = not (is_gear or slot == "rune")
	_btn_open_forge.disabled = not is_gear

	if _selected_is_equipped:
		_btn_primary_action.text = "ZAŁOŻONO"
		_btn_primary_action.disabled = true
	elif slot == "consumable":
		_btn_primary_action.text = "UŻYJ"
		_btn_primary_action.disabled = false
	elif slot == "rune":
		_btn_primary_action.text = "OSADŹ"
		_btn_primary_action.disabled = false
	else:
		_btn_primary_action.text = "ZAŁÓŻ"
		_btn_primary_action.disabled = false


# ============================================================
# TAB 2 REFRESH: SOCKETS & FUSION
# ============================================================
func _clear_container(box: Node) -> void:
	for ch in box.get_children():
		ch.queue_free()


func _refresh_sockets_tab(save: Dictionary) -> void:
	_ensure_gear_selection()
	_clear_container(_sock_gear_list)
	_clear_container(_sock_slots_box)
	_clear_container(_sock_runes_list)
	_clear_container(_fuse_list)

	var entries := _collect_gear_entries()
	for entry in entries:
		var it: Dictionary = entry["item"]
		var is_eq: bool = bool(entry["is_equipped"])
		var key: Variant = entry["key"]
		var is_sel := (_selected_is_equipped == is_eq) and ((is_eq and _selected_equipped_slot == str(key)) or (not is_eq and _selected_backpack_index == int(key)))
		var max_s := int(it.get("maxSockets", 0))
		var cur_s := (it.get("sockets", []) as Array).size()
		var txt := "%s %s  [%d/%d]" % [str(entry["prefix"]), InventorySystem.get_display_name(it), cur_s, max_s]
		var btn := _make_icon_row_button(it, txt, is_sel)
		btn.pressed.connect(func():
			if is_eq:
				_select_equipped(str(key))
			else:
				_select_backpack(int(key))
		)
		_sock_gear_list.add_child(btn)

	var sel := _get_selected_item()
	if sel.is_empty() or not GameStateManager.is_equipment_slot(str(sel.get("slot", ""))):
		_sock_item_icon.texture = null
		_sock_item_title.text = "Wybierz broń lub zbroję z listy po lewej"
	else:
		var max_s := int(sel.get("maxSockets", 0))
		var socks: Array = sel.get("sockets", [])
		_sock_item_icon.texture = InventorySystem.get_item_icon_texture(sel)
		_sock_item_title.text = "%s  —  Gniazda: %d / %d" % [InventorySystem.get_display_name(sel), socks.size(), max_s]
		_sock_item_title.add_theme_color_override("font_color", InventorySystem.rarity_color(str(sel.get("rarity", "common"))))
		if max_s == 0:
			var no_s := Label.new()
			no_s.text = "Zwykłe przedmioty nie mają gniazd (Rzadki=1, Epicki=2, Legendarny=3)."
			no_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			no_s.add_theme_font_size_override("font_size", 12)
			no_s.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
			_sock_slots_box.add_child(no_s)
		else:
			for s_idx in range(max_s):
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				_sock_slots_box.add_child(row)

				if s_idx < socks.size() and socks[s_idx] is Dictionary:
					var rune: Dictionary = socks[s_idx]
					var r_ico := TextureRect.new()
					r_ico.texture = InventorySystem.get_item_icon_texture(rune)
					r_ico.custom_minimum_size = Vector2(36, 36)
					r_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					r_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					row.add_child(r_ico)

					var r_lbl := Label.new()
					var bonus_txt := ""
					for m in rune.get("modifiers", []):
						if m is Dictionary:
							bonus_txt += " " + _format_modifier(str((m as Dictionary).get("stat", "")), float((m as Dictionary).get("value", 0.0)))
					r_lbl.text = "%s (%s)" % [str(rune.get("name", "Runa")), bonus_txt.strip_edges()]
					r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					r_lbl.add_theme_font_size_override("font_size", 12)
					r_lbl.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
					row.add_child(r_lbl)

					var rem_btn := Button.new()
					var cost := InventorySystem.get_unsocket_cost(rune)
					rem_btn.text = "WYJMIJ (%d ZŁ)" % cost
					rem_btn.add_theme_font_size_override("font_size", 11)
					rem_btn.add_theme_stylebox_override("normal", _make_box(Color(0.28, 0.16, 0.1), Color(0.86, 0.54, 0.3), 5, 1))
					var idx_copy: int = s_idx
					rem_btn.pressed.connect(func():
						var tgt_key: Variant = _get_selected_target_key()
						var res := InventorySystem.unsocket_rune(_selected_is_equipped, tgt_key, idx_copy)
						_set_status("Wyjęto runę do plecaka." if res == "OK" else res, Color(0.7, 0.95, 0.65) if res == "OK" else Color(1.0, 0.45, 0.42))
						refresh()
					)
					row.add_child(rem_btn)
				else:
					var empty_lbl := Label.new()
					empty_lbl.text = "◯ Gniazdo #%d — Puste (kliknij runę poniżej, aby osadzić)" % (s_idx + 1)
					empty_lbl.add_theme_font_size_override("font_size", 12)
					empty_lbl.add_theme_color_override("font_color", Color(0.58, 0.66, 0.76))
					row.add_child(empty_lbl)

	# Backpack runes
	var bp: Array = save.get("backpack", [])
	var found_runes := 0
	for i in range(bp.size()):
		var it = bp[i]
		if not (it is Dictionary) or str((it as Dictionary).get("slot", "")) != "rune":
			continue
		found_runes += 1
		var rdict: Dictionary = it
		var mod_str := ""
		for m in rdict.get("modifiers", []):
			if m is Dictionary:
				mod_str += " " + _format_modifier(str((m as Dictionary).get("stat", "")), float((m as Dictionary).get("value", 0.0)))
		var rbtn := _make_icon_row_button(rdict, "OSADŹ: %s  (%s)" % [str(rdict.get("name", "Runa")), mod_str.strip_edges()], false)
		var r_idx: int = i
		rbtn.pressed.connect(func():
			var tgt_key: Variant = _get_selected_target_key()
			var res := InventorySystem.socket_rune(_selected_is_equipped, tgt_key, r_idx)
			_set_status("Osadzono runę!" if res == "OK" else res, Color(0.55, 0.96, 0.65) if res == "OK" else Color(1.0, 0.45, 0.42))
			refresh()
		)
		_sock_runes_list.add_child(rbtn)

	if found_runes == 0:
		var none_lbl := Label.new()
		none_lbl.text = "Brak luźnych run w plecaku. Pokonuj przeciwników, aby zdobyć kamienie runiczne!"
		none_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_lbl.add_theme_font_size_override("font_size", 12)
		none_lbl.add_theme_color_override("font_color", Color(0.66, 0.7, 0.78))
		_sock_runes_list.add_child(none_lbl)

	# Rune Fusion section (with icons!)
	var groups := InventorySystem.get_fusable_rune_groups()
	if groups.is_empty():
		var no_f := Label.new()
		no_f.text = "Brak run do połączenia."
		no_f.add_theme_font_size_override("font_size", 12)
		no_f.add_theme_color_override("font_color", Color(0.66, 0.7, 0.78))
		_fuse_list.add_child(no_f)
	else:
		for g in groups:
			var sample: Dictionary = g["sample"]
			var cnt: int = (g["indices"] as Array).size()
			var rtype: String = str(g["runeType"])
			var rtier: int = int(g["runeTier"])
			var next_roman: String = InventorySystem.ROMAN_TIERS[mini(rtier, InventorySystem.ROMAN_TIERS.size() - 1)]

			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _make_box(Color(0.065, 0.075, 0.11), Color(0.76, 0.44, 0.96) if cnt >= 3 else Color(0.32, 0.36, 0.44), 6, 1, Color(0, 0, 0, 0.3), 2, 8, 6))
			_fuse_list.add_child(card)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 5)
			card.add_child(cv)

			var top_r := HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 8)
			cv.add_child(top_r)

			var rico := TextureRect.new()
			rico.texture = InventorySystem.get_item_icon_texture(sample)
			rico.custom_minimum_size = Vector2(36, 36)
			rico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			top_r.add_child(rico)

			var fl := Label.new()
			fl.text = "%s  (%d / 3)" % [str(sample.get("name", "Runa")), cnt]
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			fl.add_theme_font_size_override("font_size", 13)
			fl.add_theme_color_override("font_color", Color(0.95, 0.85, 1.0) if cnt >= 3 else Color(0.74, 0.78, 0.86))
			top_r.add_child(fl)

			var fbtn := Button.new()
			fbtn.text = "POŁĄCZ W %s %s" % [str(sample.get("runeBaseName", "Runa")), next_roman]
			fbtn.disabled = cnt < 3
			fbtn.add_theme_font_size_override("font_size", 12)
			fbtn.add_theme_stylebox_override("normal", _make_box(Color(0.32, 0.14, 0.46), Color(0.84, 0.5, 1.0), 5, 1))
			fbtn.pressed.connect(func():
				var res := InventorySystem.fuse_runes(rtype, rtier)
				_set_status(str(res.get("msg", "")), Color(0.92, 0.68, 1.0) if bool(res.get("ok", false)) else Color(1.0, 0.45, 0.42))
				refresh()
			)
			cv.add_child(fbtn)


# ============================================================
# TAB 3 REFRESH: BLACKSMITH FORGE (+0 TO +10)
# ============================================================
func _refresh_forge_tab(save: Dictionary) -> void:
	_ensure_gear_selection()
	_clear_container(_forge_gear_list)

	var entries := _collect_gear_entries()
	for entry in entries:
		var it: Dictionary = entry["item"]
		var is_eq: bool = bool(entry["is_equipped"])
		var key: Variant = entry["key"]
		var is_sel := (_selected_is_equipped == is_eq) and ((is_eq and _selected_equipped_slot == str(key)) or (not is_eq and _selected_backpack_index == int(key)))
		var btn := _make_icon_row_button(it, "%s %s" % [str(entry["prefix"]), InventorySystem.get_display_name(it)], is_sel)
		btn.pressed.connect(func():
			if is_eq:
				_select_equipped(str(key))
			else:
				_select_backpack(int(key))
		)
		_forge_gear_list.add_child(btn)

	var sel := _get_selected_item()
	if sel.is_empty() or not GameStateManager.is_equipment_slot(str(sel.get("slot", ""))):
		_forge_item_icon.texture = null
		_forge_item_title.text = "Wybierz broń lub zbroję do ulepszenia"
		_forge_preview_label.text = ""
		_forge_cost_label.text = ""
		_forge_upgrade_btn.disabled = true
		return

	var lvl := int(sel.get("upgradeLevel", 0))
	var rar := str(sel.get("rarity", "common"))
	var rcol := InventorySystem.rarity_color(rar)
	_forge_item_icon.texture = InventorySystem.get_item_icon_texture(sel)
	_forge_item_title.text = "%s  [%s]" % [InventorySystem.get_display_name(sel), InventorySystem.rarity_label_pl(rar)]
	_forge_item_title.add_theme_color_override("font_color", rcol)

	var glow_col := Color(rcol.r, rcol.g, rcol.b, 0.25 + float(lvl) * 0.055)
	_forge_card_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.065, 0.095, 0.98), rcol, 10, 2 + (1 if lvl >= 5 else 0), glow_col, 8 + lvl, 16, 14))

	var cur_mult := 1.0 + 0.12 * float(lvl)
	var next_mult := 1.0 + 0.12 * float(mini(lvl + 1, InventorySystem.MAX_UPGRADE_LEVEL))

	var preview_lines: Array[String] = [
		"Aktualny poziom ulepszenia: +%d / +%d" % [lvl, InventorySystem.MAX_UPGRADE_LEVEL],
		"Każdy poziom zwiększa bazowe obrażenia broni lub pancerz zbroi o +12%.",
		"",
	]
	for mod in sel.get("modifiers", []):
		if mod is Dictionary:
			var st := str((mod as Dictionary).get("stat", ""))
			var base_v := float((mod as Dictionary).get("value", 0.0))
			if st == "damage" or st == "armor":
				var cur_v := int(round(base_v * cur_mult))
				if lvl < InventorySystem.MAX_UPGRADE_LEVEL:
					var nxt_v := int(round(base_v * next_mult))
					preview_lines.append("• %s:  %d  →  %d  (+%d)" % [str(STAT_LABELS.get(st, st)), cur_v, nxt_v, nxt_v - cur_v])
				else:
					preview_lines.append("• %s:  %d  (MAKSIMUM)" % [str(STAT_LABELS.get(st, st)), cur_v])
			else:
				preview_lines.append("• " + _format_modifier(st, base_v))

	_forge_preview_label.text = "\n".join(preview_lines)

	if lvl >= InventorySystem.MAX_UPGRADE_LEVEL:
		_forge_cost_label.text = "PRZEDMIOT OSIĄGNĄŁ MAKSYMALNY POZIOM (+10)!"
		_forge_upgrade_btn.text = "MAKSYMALNY POZIOM (+10)"
		_forge_upgrade_btn.disabled = true
	else:
		var cost := InventorySystem.get_upgrade_cost(sel)
		var g_need := int(cost["gold"])
		var s_need := int(cost["shards"])
		var has_g := int(save.get("gold", 0))
		var has_s := int(save.get("shards", 0))
		var enough := has_g >= g_need and has_s >= s_need
		_forge_cost_label.text = "Koszt wykucia +%d:   %d Złota (masz %d)   •   %d Odłamków (masz %d)" % [lvl + 1, g_need, has_g, s_need, has_s]
		_forge_cost_label.add_theme_color_override("font_color", Color(0.65, 0.96, 0.65) if enough else Color(1.0, 0.54, 0.46))
		_forge_upgrade_btn.text = "ULEPSZ DO +%d  (%d ZŁ • %d ODŁ.)" % [lvl + 1, g_need, s_need]
		_forge_upgrade_btn.disabled = not enough


# ============================================================
# BUTTON HANDLERS
# ============================================================
func _on_primary_action_pressed() -> void:
	if _selected_is_equipped or _selected_backpack_index < 0:
		return
	var item := _get_selected_item()
	if item.is_empty():
		return
	var slot := str(item.get("slot", ""))
	if slot == "consumable":
		if InventorySystem.use_consumable(_selected_backpack_index):
			_selected_backpack_index = -1
			_set_status("Użyto mikstury!", Color(0.55, 0.96, 0.65))
	elif slot == "rune":
		_switch_tab("sockets")
		return
	else:
		if InventorySystem.equip_item(_selected_backpack_index):
			_selected_is_equipped = true
			_selected_equipped_slot = slot
			_selected_backpack_index = -1
			_set_status("Założono: %s" % InventorySystem.get_display_name(item), Color(0.98, 0.86, 0.45))
	refresh()


func _on_unequip_pressed() -> void:
	if _selected_is_equipped and _selected_equipped_slot != "":
		if InventorySystem.unequip_slot(_selected_equipped_slot):
			_selected_is_equipped = false
			_selected_equipped_slot = ""
			_set_status("Zdjęto przedmiot do plecaka.", Color(0.74, 0.86, 0.98))
		else:
			_set_status("Plecak jest pełny!", Color(1.0, 0.45, 0.42))
	refresh()


func _on_salvage_pressed() -> void:
	if not _selected_is_equipped and _selected_backpack_index >= 0:
		var gained := InventorySystem.salvage_item(_selected_backpack_index)
		_selected_backpack_index = -1
		if gained > 0:
			_set_status("Rozłożono przedmiot: +%d Odłamków (osadzone runy odzyskane)." % gained, Color(0.84, 0.62, 1.0))
	refresh()


func _on_salvage_common_pressed() -> void:
	var n := InventorySystem.count_common_items()
	if n == 0:
		_set_status("Brak zwykłych przedmiotów w plecaku.", Color(0.86, 0.9, 0.96))
		_salvage_common_armed_msec = 0
		_btn_salvage_common.text = "ROZŁÓŻ ZWYKŁE"
		return
	var now := Time.get_ticks_msec()
	if _salvage_common_armed_msec == 0 or now - _salvage_common_armed_msec > 4000:
		_salvage_common_armed_msec = now
		_btn_salvage_common.text = "NA PEWNO? ROZŁÓŻ %d ZWYKŁYCH" % n
		_set_status("Kliknij ponownie, aby rozłożyć %d zwykłych przedmiotów na Odłamki (mikstury zostają)." % n, Color(0.95, 0.85, 0.55))
		return
	_salvage_common_armed_msec = 0
	_btn_salvage_common.text = "ROZŁÓŻ ZWYKŁE"
	var res := InventorySystem.salvage_all_common()
	_selected_backpack_index = -1
	_set_status("Rozłożono %d zwykłych przedmiotów: +%d Odłamków." % [int(res.get("count", 0)), int(res.get("shards", 0))], Color(0.84, 0.62, 1.0))
	refresh()


func _on_sell_pressed() -> void:
	if not _selected_is_equipped and _selected_backpack_index >= 0:
		var gold := InventorySystem.sell_item(_selected_backpack_index)
		_selected_backpack_index = -1
		if gold > 0:
			_set_status("Sprzedano za +%d Złota." % gold, Color(0.98, 0.86, 0.42))
	refresh()


func _on_forge_upgrade_pressed() -> void:
	var tgt_key: Variant = _get_selected_target_key()
	var res := InventorySystem.upgrade_item(_selected_is_equipped, tgt_key)
	if res == "OK":
		var sel := _get_selected_item()
		_set_status("KUŹNIA: Wykuto %s!" % InventorySystem.get_display_name(sel), Color(1.0, 0.85, 0.34))
	else:
		_set_status(res, Color(1.0, 0.45, 0.42))
	refresh()
