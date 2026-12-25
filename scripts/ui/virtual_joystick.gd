class_name SanctuaryJoystick
extends Control

signal input_changed(direction: Vector2)

@export var max_radius: float = 58.0

var sensitivity: float = 1.0
var floating_mode: bool = false

var _is_dragging: bool = false
var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _current_input: Vector2 = Vector2.ZERO
var _home_position: Vector2 = Vector2.ZERO
var _has_home: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameStateManager.subscribe_state(_sync_settings)
	_sync_settings()


func _exit_tree() -> void:
	GameStateManager.unsubscribe_state(_sync_settings)


func _sync_settings() -> void:
	var st := GameStateManager.get_settings()
	sensitivity = clampf(float(st.get("joystickSensitivity", 1.0)), 0.5, 2.0)
	floating_mode = bool(st.get("floatingJoystick", false))
	if not floating_mode and _has_home and not _is_dragging:
		position = _home_position
	modulate.a = 0.55 if (floating_mode and not _is_dragging) else 1.0


func _input(event: InputEvent) -> void:
	if not floating_mode or not is_visible_in_tree():
		return
	var vp_size := get_viewport_rect().size
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index == -1 and st.position.x < vp_size.x * 0.48 and st.position.y > vp_size.y * 0.25:
			if not _has_home:
				_home_position = position
				_has_home = true
			position = st.position - size * 0.5
			_touch_index = st.index
			_is_dragging = true
			modulate.a = 1.0
			_update_knob(size * 0.5)
		elif not st.pressed and st.index == _touch_index:
			_reset_knob()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _touch_index:
		var sd := event as InputEventScreenDrag
		_update_knob(sd.position - position)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_is_dragging = true
			modulate.a = 1.0
			_update_knob(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_reset_knob()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_knob(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_is_dragging = true
			modulate.a = 1.0
			_update_knob(event.position)
			accept_event()
		else:
			_reset_knob()
			accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		_update_knob(event.position)
		accept_event()


func _update_knob(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	if delta.length() > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	var scaled := (delta / maxf(1.0, max_radius)) * sensitivity
	if scaled.length() > 1.0:
		scaled = scaled.normalized()
	_current_input = scaled
	input_changed.emit(_current_input)
	queue_redraw()


func _reset_knob() -> void:
	_is_dragging = false
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	_current_input = Vector2.ZERO
	if floating_mode:
		modulate.a = 0.55
		if _has_home:
			position = _home_position
	input_changed.emit(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var outer_r := minf(size.x, size.y) * 0.46
	var knob_r := outer_r * 0.42

	draw_circle(center, outer_r, Color(0.06, 0.08, 0.11, 0.52))
	draw_arc(center, outer_r, 0.0, TAU, 48, Color(0.55, 0.45, 0.28, 0.72), 2.5, true)
	draw_arc(center, outer_r - 6.0, 0.0, TAU, 48, Color(0.28, 0.34, 0.42, 0.5), 1.5, true)

	for i in range(4):
		var ang := i * PI * 0.5
		var p1 := center + Vector2(cos(ang), sin(ang)) * (outer_r - 12.0)
		var p2 := center + Vector2(cos(ang), sin(ang)) * (outer_r - 3.0)
		draw_line(p1, p2, Color(0.76, 0.62, 0.36, 0.65), 2.0, true)

	var knob_pos := center + _knob_offset
	draw_circle(knob_pos, knob_r + 3.0, Color(0.03, 0.04, 0.06, 0.6))
	draw_circle(knob_pos, knob_r, Color(0.22, 0.26, 0.32, 0.9) if not _is_dragging else Color(0.32, 0.38, 0.46, 0.95))
	draw_arc(knob_pos, knob_r, 0.0, TAU, 36, Color(0.84, 0.68, 0.38, 0.92), 2.5, true)
	draw_circle(knob_pos, knob_r * 0.35, Color(0.88, 0.72, 0.4, 0.55))
