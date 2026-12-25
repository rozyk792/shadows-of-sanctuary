class_name MinimapWidget
extends Control

@export var world_radius: float = 34.0

var player_node: Node3D
var portal_node: Node3D
var portal_active: bool = false
var _pulse_time: float = 0.0


func _process(dt: float) -> void:
	_pulse_time += dt
	queue_redraw()


func _world_to_map(world_xz: Vector2, origin_xz: Vector2, center: Vector2, scale_f: float) -> Vector2:
	var rel := world_xz - origin_xz
	return center + Vector2(-rel.x, -rel.y) * scale_f


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.46

	# Dark atmospheric stone radar backing
	draw_circle(center + Vector2(0, 2), r + 4.0, Color(0.02, 0.03, 0.04, 0.82))
	draw_circle(center, r, Color(0.04, 0.06, 0.095, 0.94))

	var origin_xz := Vector2.ZERO
	if is_instance_valid(player_node):
		origin_xz = Vector2(player_node.global_position.x, player_node.global_position.z)

	var scale_f := (r - 8.0) / maxf(1.0, world_radius)

	# 1. Draw the 4-zone Dungeon Corridor & Room Floorplan clipped inside radar radius
	var floor_fill := Color(0.16, 0.22, 0.31, 0.82)
	var wall_stroke := Color(0.45, 0.56, 0.7, 0.72)
	for rect_v in DungeonZoneProps.ZONE_RECTS:
		var rect: Rect2 = rect_v
		var p_tl := _world_to_map(Vector2(rect.position.x + rect.size.x, rect.position.y + rect.size.y), origin_xz, center, scale_f)
		var p_br := _world_to_map(Vector2(rect.position.x, rect.position.y), origin_xz, center, scale_f)
		var draw_r := Rect2(p_tl, p_br - p_tl).abs()
		var clip_box := Rect2(center - Vector2(r - 5.0, r - 5.0), Vector2((r - 5.0) * 2.0, (r - 5.0) * 2.0))
		if not draw_r.intersects(clip_box):
			continue
		var clipped := draw_r.intersection(clip_box)
		if clipped.size.x > 1.0 and clipped.size.y > 1.0:
			draw_rect(clipped, floor_fill, true)
			draw_rect(clipped, wall_stroke, false, 1.2)

	draw_arc(center, r * 0.5, 0.0, TAU, 36, Color(0.32, 0.44, 0.58, 0.22), 1.0, true)

	# 2. World Rift Portal marker in Zone D (always visible on rim once 3/3 keystones collected!)
	var portal_xz := Vector2(0.0, 89.5)
	if is_instance_valid(portal_node):
		portal_xz = Vector2(portal_node.global_position.x, portal_node.global_position.z)
	var pp := _world_to_map(portal_xz, origin_xz, center, scale_f)
	var show_portal_beacon := portal_active or (GameStateManager.get_collected_keystone_count() >= 3)
	if show_portal_beacon or (pp - center).length() <= r - 7.0:
		var p_clamped := pp
		if (pp - center).length() > r - 7.0:
			p_clamped = center + (pp - center).normalized() * (r - 7.0)
		var b_col: Color = GameStateManager.get_biome_info().get("portalColor", Color(0.2, 0.85, 1.0))
		var pulse := 1.0 + sin(_pulse_time * 5.0) * 0.22
		draw_circle(p_clamped, 5.8 * pulse, Color(b_col.r, b_col.g, b_col.b, 0.42 if show_portal_beacon else 0.18))
		draw_arc(p_clamped, 6.2, 0.0, TAU, 20, b_col if show_portal_beacon else Color(0.5, 0.58, 0.68, 0.7), 2.2, true)

	# 3. Magic Shrines (emerald / fiery-gold diamonds)
	for sh in get_tree().get_nodes_in_group("shrines"):
		if not is_instance_valid(sh) or sh.get("is_used"):
			continue
		var mp := _world_to_map(Vector2(sh.global_position.x, sh.global_position.z), origin_xz, center, scale_f)
		if (mp - center).length() <= r - 6.0:
			var is_heal: bool = (str(sh.get("shrine_kind")) == "healing")
			var scol := Color(0.3, 0.98, 0.58, 1.0) if is_heal else Color(1.0, 0.54, 0.16, 1.0)
			var pts := PackedVector2Array([
				mp + Vector2(0, -5.0),
				mp + Vector2(4.2, 0),
				mp + Vector2(0, 5.0),
				mp + Vector2(-4.2, 0),
			])
			draw_colored_polygon(pts, scol)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1.0, 0.96, 0.72, 0.95), 1.1, true)

	# 4. Treasure Chests (gold square icons)
	for ch in get_tree().get_nodes_in_group("chests"):
		if not is_instance_valid(ch) or ch.get("is_opened"):
			continue
		var mp := _world_to_map(Vector2(ch.global_position.x, ch.global_position.z), origin_xz, center, scale_f)
		if (mp - center).length() <= r - 6.0:
			var crect := Rect2(mp - Vector2(4.0, 3.4), Vector2(8.0, 6.8))
			draw_rect(crect, Color(1.0, 0.82, 0.18, 1.0), true)
			draw_rect(crect, Color(0.25, 0.14, 0.04, 1.0), false, 1.3)

	# 5. Loot blips
	for loot in get_tree().get_nodes_in_group("loot"):
		if not is_instance_valid(loot):
			continue
		var mp := _world_to_map(Vector2(loot.global_position.x, loot.global_position.z), origin_xz, center, scale_f)
		if (mp - center).length() <= r - 5.0:
			var is_item: bool = (str(loot.get("drop_kind")) != "gold")
			draw_circle(mp, 3.2 if is_item else 2.4, Color(0.4, 0.86, 1.0, 0.98) if is_item else Color(1.0, 0.84, 0.22, 0.95))

	# 6. Enemy blips (crimson; larger gold-rimmed dot for Bosses)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.get("is_dead"):
			continue
		var mp := _world_to_map(Vector2(enemy.global_position.x, enemy.global_position.z), origin_xz, center, scale_f)
		if (mp - center).length() <= r - 5.0:
			if bool(enemy.get("is_boss")):
				draw_circle(mp, 5.2, Color(1.0, 0.2, 0.16, 1.0))
				draw_arc(mp, 6.0, 0.0, TAU, 16, Color(1.0, 0.86, 0.24, 1.0), 1.8, true)
			else:
				draw_circle(mp, 3.5, Color(0.95, 0.22, 0.2, 0.98))

	# 7. PULSING PORTAL KEYSTONE DIRECTIONAL BEACONS (for all undiscovered Keystones!)
	var pulse_scale := 0.85 + 0.35 * (sin(_pulse_time * 6.0) * 0.5 + 0.5)
	var keystone_targets: Array = []
	for ks in get_tree().get_nodes_in_group("keystones"):
		if is_instance_valid(ks) and not bool(ks.get("is_collected")):
			keystone_targets.append({"node": ks, "kid": str(ks.get("keystone_id"))})
	for src in get_tree().get_nodes_in_group("keystone_sources"):
		if not is_instance_valid(src):
			continue
		var kid := ""
		if src.get("contains_keystone_id") != null and str(src.get("contains_keystone_id")) != "":
			if not bool(src.get("is_opened")):
				kid = str(src.get("contains_keystone_id"))
		elif src.get("drop_keystone_id") != null and str(src.get("drop_keystone_id")) != "":
			if not bool(src.get("is_dead")):
				kid = str(src.get("drop_keystone_id"))
		if kid != "" and not GameStateManager.has_keystone(kid):
			keystone_targets.append({"node": src, "kid": kid})

	for kt in keystone_targets:
		var knode: Node3D = kt["node"]
		var kinfo := GameStateManager.get_keystone_info(str(kt["kid"]))
		var kcol: Color = kinfo.get("color", Color(1.0, 0.85, 0.3))
		var mp := _world_to_map(Vector2(knode.global_position.x, knode.global_position.z), origin_xz, center, scale_f)
		var off := mp - center
		var dist_px := off.length()
		var clamped := dist_px > (r - 6.0)
		var draw_pos := center + off.normalized() * (r - 6.0) if clamped else mp

		# Pulsing outer halo
		draw_arc(draw_pos, 7.2 * pulse_scale, 0.0, TAU, 18, Color(kcol.r, kcol.g, kcol.b, 0.78), 1.8, true)
		if clamped:
			# Directional arrow pointing straight along the radar rim toward the undiscovered keystone!
			var dir := off.normalized()
			var perp := Vector2(-dir.y, dir.x)
			var arrow := PackedVector2Array([
				draw_pos + dir * 5.8,
				draw_pos - dir * 3.8 + perp * 4.4,
				draw_pos - dir * 3.8 - perp * 4.4,
			])
			draw_colored_polygon(arrow, kcol)
			draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), Color(1.0, 0.96, 0.75, 1.0), 1.2, true)
		else:
			# Bright 4-point star directly on the keystone location
			var star := PackedVector2Array([
				draw_pos + Vector2(0, -6.0),
				draw_pos + Vector2(2.2, -2.2),
				draw_pos + Vector2(6.0, 0),
				draw_pos + Vector2(2.2, 2.2),
				draw_pos + Vector2(0, 6.0),
				draw_pos + Vector2(-2.2, 2.2),
				draw_pos + Vector2(-6.0, 0),
				draw_pos + Vector2(-2.2, -2.2),
			])
			draw_colored_polygon(star, kcol)

	# 8. Player marker in center
	draw_circle(center, 4.4, Color(0.98, 0.9, 0.64, 1.0))
	draw_arc(center, 6.0, 0.0, TAU, 16, Color(0.32, 0.78, 1.0, 0.92), 1.5, true)

	# Gothic metallic radar bezel
	draw_arc(center, r, 0.0, TAU, 48, Color(0.78, 0.64, 0.34, 0.96), 3.0, true)
	draw_arc(center, r - 3.0, 0.0, TAU, 48, Color(0.16, 0.2, 0.26, 0.9), 1.5, true)

	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(center.x - 6.0, center.y - r + 13.0), "N", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 11, Color(0.96, 0.84, 0.54, 0.95))
