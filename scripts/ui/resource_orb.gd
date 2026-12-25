class_name ResourceOrb
extends Control

const ORB_SHADER := preload("res://shaders/resource_orb.gdshader")

@export var deep_color: Color = Color(0.45, 0.03, 0.05, 1.0)
@export var fill_color: Color = Color(0.92, 0.14, 0.14, 1.0)
@export var highlight_color: Color = Color(1.0, 0.56, 0.42, 1.0)
@export var bezel_color: Color = Color(0.84, 0.66, 0.34, 1.0)
@export var title_text: String = "HP"
@export var time_offset: float = 0.0

var ratio: float = 1.0
var value_text: String = "100 / 100"

var _glass_rect: ColorRect
var _shader_mat: ShaderMaterial
var _bezel_overlay: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass_rect = ColorRect.new()
	_glass_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glass_rect.offset_left = 7
	_glass_rect.offset_top = 7
	_glass_rect.offset_right = -7
	_glass_rect.offset_bottom = -7

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = ORB_SHADER
	_shader_mat.set_shader_parameter("fill_ratio", ratio)
	_shader_mat.set_shader_parameter("deep_color", deep_color)
	_shader_mat.set_shader_parameter("bright_color", fill_color)
	_shader_mat.set_shader_parameter("foam_color", highlight_color)
	_shader_mat.set_shader_parameter("time_offset", time_offset)
	_glass_rect.material = _shader_mat
	add_child(_glass_rect)

	# Foreground overlay drawn ON TOP of the glass shader for ornate iron/gold rim & crisp labels
	_bezel_overlay = Control.new()
	_bezel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bezel_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bezel_overlay.draw.connect(_draw_bezel)
	add_child(_bezel_overlay)


func configure_palette(deep: Color, bright: Color, foam: Color, offset_sec: float = 0.0) -> void:
	deep_color = deep
	fill_color = bright
	highlight_color = foam
	time_offset = offset_sec
	if _shader_mat:
		_shader_mat.set_shader_parameter("deep_color", deep_color)
		_shader_mat.set_shader_parameter("bright_color", fill_color)
		_shader_mat.set_shader_parameter("foam_color", highlight_color)
		_shader_mat.set_shader_parameter("time_offset", time_offset)


func set_values(new_ratio: float, new_text: String) -> void:
	ratio = clampf(new_ratio, 0.0, 1.0)
	value_text = new_text
	if _shader_mat:
		_shader_mat.set_shader_parameter("fill_ratio", ratio)
	if _bezel_overlay:
		_bezel_overlay.queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.45
	# Deep wrought-iron backing shadow plate
	draw_circle(center + Vector2(0.0, 3.5), r + 6.5, Color(0.01, 0.015, 0.02, 0.82))
	draw_circle(center, r + 5.0, Color(0.11, 0.12, 0.15, 0.98))


func _draw_bezel() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.45

	# Inner dark-iron lip + outer burnished-gold bevel ring
	_bezel_overlay.draw_arc(center, r - 1.5, 0.0, TAU, 64, Color(0.08, 0.09, 0.12, 0.96), 4.2, true)
	_bezel_overlay.draw_arc(center, r + 2.0, 0.0, TAU, 64, Color(0.24, 0.22, 0.2, 0.95), 4.5, true)
	_bezel_overlay.draw_arc(center, r + 3.2, 0.0, TAU, 64, bezel_color, 2.4, true)
	_bezel_overlay.draw_arc(center, r - 3.2, 0.0, TAU, 64, Color(0.95, 0.82, 0.5, 0.5), 1.2, true)

	# 4 Gothic cardinal diamond finials (N/S/E/W)
	for i in range(4):
		var ang := i * PI * 0.5
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var base_p := center + dir * (r + 1.5)
		var diamond := PackedVector2Array([
			base_p + dir * 7.5,
			base_p + perp * 4.5,
			base_p - dir * 3.5,
			base_p - perp * 4.5,
		])
		_bezel_overlay.draw_colored_polygon(diamond, Color(0.14, 0.15, 0.19, 0.98))
		_bezel_overlay.draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), bezel_color, 1.5, true)

	# 4 Diagonal forged-gold rivets
	for j in range(4):
		var a := PI * 0.25 + j * PI * 0.5
		var rivet := center + Vector2(cos(a), sin(a)) * (r + 2.6)
		_bezel_overlay.draw_circle(rivet, 3.0, Color(0.18, 0.15, 0.12, 1.0))
		_bezel_overlay.draw_circle(rivet, 2.0, Color(0.96, 0.82, 0.48, 1.0))

	# Shadowed crisp gothic label
	var font := ThemeDB.fallback_font
	if font:
		_bezel_overlay.draw_string(font, Vector2(1.0, center.y - 3.0), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(0.02, 0.02, 0.03, 0.9))
		_bezel_overlay.draw_string(font, Vector2(0.0, center.y - 4.0), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(0.96, 0.86, 0.62, 0.95))
		_bezel_overlay.draw_string(font, Vector2(1.0, center.y + 15.0), value_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.02, 0.02, 0.03, 0.95))
		_bezel_overlay.draw_string(font, Vector2(0.0, center.y + 14.0), value_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(1.0, 0.98, 0.94, 1.0))
