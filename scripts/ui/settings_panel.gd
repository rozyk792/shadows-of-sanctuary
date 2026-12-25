class_name SettingsPanel
extends Control

signal closed

var _quality_btns: Dictionary = {}
var _music_slider: HSlider
var _music_val_lbl: Label
var _sfx_slider: HSlider
var _sfx_val_lbl: Label
var _haptics_check: CheckButton
var _sens_slider: HSlider
var _sens_val_lbl: Label
var _floating_check: CheckButton
var _save_code_box: TextEdit
var _status_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	refresh()


func _make_box(bg: Color, border: Color, radius: int = 8, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.border_width_top = bw + 1
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.12
	frame.anchor_right = 0.88
	frame.anchor_top = 0.12
	frame.anchor_bottom = 0.80
	frame.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.098, 0.985), Color(0.78, 0.62, 0.34, 0.96), 10, 2))
	add_child(frame)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)

	# Header
	var header := HBoxContainer.new()
	v.add_child(header)

	var title := Label.new()
	title.text = "USTAWIENIA MOBILNE — GRAFIKA, DŹWIĘK I STEROWANIE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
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

	# === 1. GRAPHICS QUALITY ===
	var g_panel := PanelContainer.new()
	g_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.42, 0.38, 0.28, 0.85), 8, 1))
	v.add_child(g_panel)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 8)
	g_panel.add_child(gv)

	var gh := Label.new()
	gh.text = "1. JAKOŚĆ GRAFIKI (DYNAMICZNE SKALOWANIE VIEWPORTU, CIENIE, MGŁA I VFX)"
	gh.add_theme_font_size_override("font_size", 13)
	gh.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	gv.add_child(gh)

	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 10)
	gv.add_child(q_row)

	var q_defs := [
		{"id": "low", "label": "NISKA\n(Oszczędzanie Baterii • 72%)"},
		{"id": "medium", "label": "ŚREDNIA\n(Zbalansowana • 88%)"},
		{"id": "high", "label": "WYSOKA\n(Pełne Cienie i Mgła • 100%)"},
	]
	for qd in q_defs:
		var qid: String = str(qd["id"])
		var qbtn := Button.new()
		qbtn.text = str(qd["label"])
		qbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qbtn.custom_minimum_size = Vector2(0, 52)
		qbtn.add_theme_font_size_override("font_size", 12)
		qbtn.pressed.connect(func():
			GameStateManager.update_setting("quality", qid, get_tree())
			_status_label.text = "Zastosowano jakość grafiki: %s" % qid.to_upper()
			refresh()
		)
		q_row.add_child(qbtn)
		_quality_btns[qid] = qbtn

	# === 2. AUDIO & HAPTICS ===
	var a_panel := PanelContainer.new()
	a_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.36, 0.48, 0.62, 0.85), 8, 1))
	v.add_child(a_panel)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	a_panel.add_child(av)

	var ah := Label.new()
	ah.text = "2. DŹWIĘK I WIBRACJE (HAPTYKA MOBILNA)"
	ah.add_theme_font_size_override("font_size", 13)
	ah.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
	av.add_child(ah)

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 10)
	av.add_child(m_row)
	var ml := Label.new()
	ml.text = "Głośność Muzyki:"
	ml.custom_minimum_size = Vector2(180, 0)
	m_row.add_child(ml)
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_slider.value_changed.connect(func(val: float):
		GameStateManager.update_setting("musicVolume", val, get_tree())
		_music_val_lbl.text = "%d%%" % int(round(val * 100.0))
	)
	m_row.add_child(_music_slider)
	_music_val_lbl = Label.new()
	_music_val_lbl.custom_minimum_size = Vector2(46, 0)
	m_row.add_child(_music_val_lbl)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 10)
	av.add_child(s_row)
	var sl := Label.new()
	sl.text = "Efekty Dźwiękowe (SFX):"
	sl.custom_minimum_size = Vector2(180, 0)
	s_row.add_child(sl)
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_slider.value_changed.connect(func(val: float):
		GameStateManager.update_setting("sfxVolume", val, get_tree())
		_sfx_val_lbl.text = "%d%%" % int(round(val * 100.0))
	)
	s_row.add_child(_sfx_slider)
	_sfx_val_lbl = Label.new()
	_sfx_val_lbl.custom_minimum_size = Vector2(46, 0)
	s_row.add_child(_sfx_val_lbl)

	_haptics_check = CheckButton.new()
	_haptics_check.text = "Wibracje przy trafieniach krytycznych (Android / iOS)"
	_haptics_check.toggled.connect(func(on: bool):
		GameStateManager.update_setting("haptics", on, get_tree())
		if on:
			Input.vibrate_handheld(35)
	)
	av.add_child(_haptics_check)

	# === 3. CONTROLS ===
	var c_panel := PanelContainer.new()
	c_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.45, 0.56, 0.42, 0.85), 8, 1))
	v.add_child(c_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	c_panel.add_child(cv)

	var ch := Label.new()
	ch.text = "3. STEROWANIE DOTYKOWE (WIRTUALNY JOYSTICK)"
	ch.add_theme_font_size_override("font_size", 13)
	ch.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68))
	cv.add_child(ch)

	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 10)
	cv.add_child(sens_row)
	var sens_l := Label.new()
	sens_l.text = "Czułość Joysticka:"
	sens_l.custom_minimum_size = Vector2(180, 0)
	sens_row.add_child(sens_l)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.5
	_sens_slider.max_value = 2.0
	_sens_slider.step = 0.1
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sens_slider.value_changed.connect(func(val: float):
		GameStateManager.update_setting("joystickSensitivity", val, get_tree())
		_sens_val_lbl.text = "%.1f×" % val
	)
	sens_row.add_child(_sens_slider)
	_sens_val_lbl = Label.new()
	_sens_val_lbl.custom_minimum_size = Vector2(46, 0)
	sens_row.add_child(_sens_val_lbl)

	_floating_check = CheckButton.new()
	_floating_check.text = "Pływający joystick (pojawia się w miejscu dotknięcia lewej połowy ekranu)"
	_floating_check.toggled.connect(func(on: bool):
		GameStateManager.update_setting("floatingJoystick", on, get_tree())
		_status_label.text = "Tryb joysticka: %s" % ("PŁYWAJĄCY" if on else "STAŁY")
	)
	cv.add_child(_floating_check)

	# === 4. SAVE EXPORT / IMPORT CODE ===
	var sv_panel := PanelContainer.new()
	sv_panel.add_theme_stylebox_override("panel", _make_box(Color(0.045, 0.058, 0.085, 0.96), Color(0.68, 0.44, 0.88, 0.88), 8, 1))
	v.add_child(sv_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	sv_panel.add_child(sv)

	var svh := Label.new()
	svh.text = "4. EKSPORT / IMPORT ZAPISU GRY (AUTO-SAVE AKTYWNY)"
	svh.add_theme_font_size_override("font_size", 13)
	svh.add_theme_color_override("font_color", Color(0.86, 0.68, 1.0))
	sv.add_child(svh)

	_save_code_box = TextEdit.new()
	_save_code_box.custom_minimum_size = Vector2(0, 62)
	_save_code_box.placeholder_text = "Kliknij EKSPORTUJ KOD, aby wygenerować kod zapisu, lub wklej kod z innego urządzenia i kliknij IMPORTUJ..."
	_save_code_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	sv.add_child(_save_code_box)

	var sv_btns := HBoxContainer.new()
	sv_btns.add_theme_constant_override("separation", 10)
	sv.add_child(sv_btns)

	var exp_btn := Button.new()
	exp_btn.text = "EKSPORTUJ ZAPIS (KOD)"
	exp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_btn.custom_minimum_size = Vector2(0, 38)
	exp_btn.add_theme_stylebox_override("normal", _make_box(Color(0.24, 0.14, 0.36), Color(0.76, 0.48, 1.0), 6, 1))
	exp_btn.pressed.connect(func():
		var code := GameStateManager.export_save_code()
		_save_code_box.text = code
		DisplayServer.clipboard_set(code)
		_status_label.text = "Wygenerowano i skopiowano kod zapisu (%d znaków)!" % code.length()
	)
	sv_btns.add_child(exp_btn)

	var imp_btn := Button.new()
	imp_btn.text = "IMPORTUJ ZAPIS (Z KODU)"
	imp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_btn.custom_minimum_size = Vector2(0, 38)
	imp_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.3, 0.18), Color(0.45, 0.88, 0.52), 6, 1))
	imp_btn.pressed.connect(func():
		var res := GameStateManager.import_save_code(_save_code_box.text)
		_status_label.text = str(res.get("msg", ""))
		refresh()
	)
	sv_btns.add_child(imp_btn)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.65, 0.94, 1.0))
	v.add_child(_status_label)


func refresh() -> void:
	if not is_inside_tree():
		return
	var st := GameStateManager.get_settings()
	var qual := str(st.get("quality", "high"))
	for qid in _quality_btns.keys():
		var qbtn: Button = _quality_btns[qid]
		var act := (str(qid) == qual)
		qbtn.add_theme_stylebox_override("normal", _make_box(Color(0.36, 0.2, 0.06) if act else Color(0.08, 0.1, 0.14), Color(1.0, 0.82, 0.34) if act else Color(0.36, 0.4, 0.5), 6, 2 if act else 1))
		qbtn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8) if act else Color(0.78, 0.82, 0.9))

	var mvol := float(st.get("musicVolume", 0.75))
	var svol := float(st.get("sfxVolume", 0.85))
	var sens := float(st.get("joystickSensitivity", 1.0))
	_music_slider.set_value_no_signal(mvol)
	_music_val_lbl.text = "%d%%" % int(round(mvol * 100.0))
	_sfx_slider.set_value_no_signal(svol)
	_sfx_val_lbl.text = "%d%%" % int(round(svol * 100.0))
	_haptics_check.set_pressed_no_signal(bool(st.get("haptics", true)))
	_sens_slider.set_value_no_signal(sens)
	_sens_val_lbl.text = "%.1f×" % sens
	_floating_check.set_pressed_no_signal(bool(st.get("floatingJoystick", false)))
