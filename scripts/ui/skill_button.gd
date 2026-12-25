class_name SkillButton
extends Control

signal activated

@export var label_text: String = "ATAK"
@export var hotkey_text: String = ""
@export var icon_kind: String = "attack" # attack | whirlwind | dash | shield | wave
@export var accent_color: Color = Color(0.88, 0.3, 0.18, 1.0)
@export var mana_cost: int = 0
@export var is_primary: bool = false

var cooldown_ratio: float = 0.0
var cooldown_seconds: float = 0.0
var _pressed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_cooldown(ratio: float, remaining_sec: float) -> void:
	cooldown_ratio = clampf(ratio, 0.0, 1.0)
	cooldown_seconds = maxf(0.0, remaining_sec)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			activated.emit()
			queue_redraw()
			accept_event()
		else:
			_pressed = false
			queue_redraw()
			accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_pressed = true
			activated.emit()
			queue_redraw()
			accept_event()
		else:
			_pressed = false
			queue_redraw()
			accept_event()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.44
	var scale_r := r * (0.93 if _pressed else 1.0)

	# Forged dark-iron drop shadow & outer steel collar
	draw_circle(center + Vector2(0.0, 3.0), scale_r + 5.0, Color(0.01, 0.015, 0.025, 0.82))
	draw_circle(center, scale_r + 3.5, Color(0.11, 0.12, 0.15, 0.98))

	# Inner medallion surface
	var bg_col := Color(0.1, 0.11, 0.14, 0.96) if not is_primary else Color(0.24, 0.08, 0.07, 0.98)
	draw_circle(center, scale_r, bg_col)
	draw_circle(center, scale_r * 0.82, Color(accent_color.r, accent_color.g, accent_color.b, 0.28 if not _pressed else 0.56))
	draw_circle(center + Vector2(-scale_r * 0.2, -scale_r * 0.25), scale_r * 0.42, Color(1.0, 0.96, 0.9, 0.09))

	# Custom gothic vector emblem behind label
	_draw_emblem(center + Vector2(0.0, -5.0), scale_r * 0.44)

	# Radial cooldown pie sweep
	if cooldown_ratio > 0.005:
		var segs := 32
		var max_ang := cooldown_ratio * TAU
		var pts := PackedVector2Array([center])
		for i in range(segs + 1):
			var a := -PI * 0.5 + (float(i) / float(segs)) * max_ang
			pts.append(center + Vector2(cos(a), sin(a)) * scale_r)
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(0.02, 0.03, 0.06, 0.82))

	# Wrought-iron + burnished gold double bezel
	var gold_col := Color(0.92, 0.74, 0.36, 0.98) if is_primary else Color(0.76, 0.62, 0.34, 0.94)
	if cooldown_ratio > 0.005:
		gold_col = Color(0.36, 0.4, 0.46, 0.88)
	draw_arc(center, scale_r + 1.5, 0.0, TAU, 48, Color(0.18, 0.17, 0.18, 0.95), 4.0, true)
	draw_arc(center, scale_r + 2.4, 0.0, TAU, 48, gold_col, 2.4 if is_primary else 2.0, true)
	draw_arc(center, scale_r - 3.5, 0.0, TAU, 48, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), 1.3, true)

	# 4 tiny cardinal gold studs
	for k in range(4):
		var a := k * PI * 0.5
		var stud := center + Vector2(cos(a), sin(a)) * (scale_r + 2.2)
		draw_circle(stud, 2.3 if is_primary else 1.8, gold_col)

	var font := ThemeDB.fallback_font
	if font:
		if cooldown_seconds > 0.05:
			var cd_str := "%.1f" % cooldown_seconds
			draw_string(font, Vector2(1.0, center.y + 7.0), cd_str, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, Color(0.02, 0.02, 0.03, 0.95))
			draw_string(font, Vector2(0.0, center.y + 6.0), cd_str, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, Color(0.98, 0.92, 0.78, 1.0))
		else:
			var font_size := 13 if is_primary else 10
			var y_off := center.y + (scale_r * 0.42)
			draw_string(font, Vector2(1.0, y_off + 1.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0.02, 0.02, 0.03, 0.95))
			draw_string(font, Vector2(0.0, y_off), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0.98, 0.93, 0.82, 1.0))

		if mana_cost > 0:
			var badge_pos := Vector2(center.x, center.y + scale_r - 2.0)
			draw_circle(badge_pos, 10.5, Color(0.05, 0.14, 0.32, 0.98))
			draw_arc(badge_pos, 10.5, 0.0, TAU, 20, Color(0.42, 0.78, 1.0, 0.95), 1.6, true)
			draw_string(font, Vector2(badge_pos.x - 12.0, badge_pos.y + 4.0), str(mana_cost), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 10, Color(0.88, 0.96, 1.0, 1.0))

		if hotkey_text != "":
			var hk_pos := Vector2(center.x - scale_r * 0.68, center.y - scale_r * 0.68)
			draw_circle(hk_pos, 9.8, Color(0.08, 0.09, 0.12, 0.96))
			draw_arc(hk_pos, 9.8, 0.0, TAU, 18, Color(0.84, 0.68, 0.38, 0.95), 1.5, true)
			draw_string(font, Vector2(hk_pos.x - 10.0, hk_pos.y + 4.0), hotkey_text, HORIZONTAL_ALIGNMENT_CENTER, 20.0, 10, Color(0.96, 0.9, 0.74, 1.0))


func _draw_emblem(c: Vector2, s: float) -> void:
	var col := Color(accent_color.r * 0.6 + 0.4, accent_color.g * 0.6 + 0.4, accent_color.b * 0.6 + 0.4, 0.92)
	match icon_kind:
		"attack":
			# Crossed greatsword blade + gold crossguard
			draw_line(c + Vector2(-s * 0.75, s * 0.75), c + Vector2(s * 0.85, -s * 0.85), Color(0.96, 0.94, 0.88, 0.95), 3.4, true)
			draw_line(c + Vector2(-s * 0.55, s * 0.18), c + Vector2(-s * 0.12, s * 0.62), Color(0.92, 0.74, 0.34, 0.98), 3.2, true)
		"whirlwind":
			# Double spinning cyclone arcs
			draw_arc(c, s * 0.82, 0.2, PI * 1.15, 20, col, 2.8, true)
			draw_arc(c, s * 0.5, PI + 0.2, TAU + 0.2, 20, Color(0.82, 0.96, 1.0, 0.95), 2.4, true)
		"dash":
			# Twin speed chevrons
			for dx in [-s * 0.28, s * 0.22]:
				var pts := PackedVector2Array([
					c + Vector2(dx - s * 0.3, -s * 0.55),
					c + Vector2(dx + s * 0.3, 0.0),
					c + Vector2(dx - s * 0.3, s * 0.55),
				])
				draw_polyline(pts, col, 2.8, true)
		"shield":
			# Gothic heater shield
			var sh := PackedVector2Array([
				c + Vector2(-s * 0.6, -s * 0.65),
				c + Vector2(s * 0.6, -s * 0.65),
				c + Vector2(s * 0.55, s * 0.15),
				c + Vector2(0.0, s * 0.75),
				c + Vector2(-s * 0.55, s * 0.15),
				c + Vector2(-s * 0.6, -s * 0.65),
			])
			draw_colored_polygon(sh, Color(col.r, col.g, col.b, 0.35))
			draw_polyline(sh, col, 2.4, true)
		"wave":
			# Arcane crescent wave
			draw_arc(c + Vector2(-s * 0.2, 0.0), s * 0.72, -PI * 0.42, PI * 0.42, 20, Color(0.75, 0.98, 1.0, 0.96), 3.2, true)
			draw_arc(c + Vector2(-s * 0.45, 0.0), s * 0.48, -PI * 0.36, PI * 0.36, 16, col, 2.2, true)
