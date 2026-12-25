@tool
class_name DungeonZoneProps
extends Node3D

const ZONE_RECTS := [
	# Rect2(x_min, z_min, width, depth) — shared exact floorplan for collisions & Minimap!
	Rect2(-14.0, -12.0, 28.0, 26.0), # Zone A: Zrujnowany Dziedziniec
	Rect2(-5.5, 14.0, 11.0, 26.0),   # Zone B: Kamienny Most i Korytarz Ruin
	Rect2(-15.0, 23.5, 9.5, 7.0),    # Zone B West Alcove (Treasure Chest #1)
	Rect2(-20.0, 40.0, 40.0, 28.0),  # Zone C: Przeklęty Cmentarz
	Rect2(19.5, 52.5, 6.0, 7.0),     # Zone C East Crypt Alcove (Treasure Chest #2)
	Rect2(-6.0, 68.0, 12.0, 6.0),    # Colonnade Transition
	Rect2(-16.0, 74.0, 32.0, 22.0),  # Zone D: Komnata Ołtarza
	Rect2(-16.0, 96.0, 32.0, 30.0),  # Zone E (1.0.4): Krypta Mroznego Serca
]

var _stone_mat: StandardMaterial3D
var _dark_stone_mat: StandardMaterial3D
var _iron_mat: StandardMaterial3D
var _bridge_mat: StandardMaterial3D


func _ready() -> void:
	_build_all()


func _build_all() -> void:
	for ch in get_children():
		if ch.name == "GeneratedZones":
			ch.queue_free()

	var root := Node3D.new()
	root.name = "GeneratedZones"
	add_child(root)

	_init_materials()
	_build_zone_floors_and_steps(root)
	_build_perimeter_walls(root)
	_build_bridge_parapets_and_gargoyles(root)
	_build_cemetery_gate_tombs_and_graves(root)
	_build_altar_dais(root)


func _init_materials() -> void:
	var cobble_tex: Variant = load("res://art/textures/floor_cobble/img-a559dc12-b1e4-4fea-a63d-9d420fca8422-1789128506823-0_1789128506823_3nclicha.png")
	_stone_mat = StandardMaterial3D.new()
	_stone_mat.albedo_color = Color(0.32, 0.36, 0.44, 1.0)
	_stone_mat.roughness = 0.82
	_stone_mat.metallic = 0.14
	if cobble_tex is Texture2D:
		_stone_mat.albedo_texture = cobble_tex
		_stone_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)

	_dark_stone_mat = StandardMaterial3D.new()
	_dark_stone_mat.albedo_color = Color(0.2, 0.23, 0.29, 1.0)
	_dark_stone_mat.roughness = 0.76
	_dark_stone_mat.metallic = 0.22

	_bridge_mat = StandardMaterial3D.new()
	_bridge_mat.albedo_color = Color(0.58, 0.64, 0.74, 1.0)
	_bridge_mat.roughness = 0.64
	_bridge_mat.metallic = 0.15
	if cobble_tex is Texture2D:
		_bridge_mat.albedo_texture = cobble_tex
		_bridge_mat.uv1_scale = Vector3(3.0, 7.0, 1.0)

	_iron_mat = StandardMaterial3D.new()
	_iron_mat.albedo_color = Color(0.14, 0.16, 0.2, 1.0)
	_iron_mat.metallic = 0.88
	_iron_mat.roughness = 0.32


func _add_solid_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, with_collision: bool = true) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)

	if with_collision:
		var col := CollisionShape3D.new()
		var shp := BoxShape3D.new()
		shp.size = sz
		col.shape = shp
		body.add_child(col)


func _build_zone_floors_and_steps(root: Node3D) -> void:
	# Zone A -> Zone B wide stone threshold stairs
	for si in range(3):
		var step_m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(10.4, 0.08, 1.1)
		step_m.mesh = bm
		step_m.position = Vector3(0.0, 0.03 + float(si) * 0.02, 11.4 + float(si) * 1.1)
		step_m.material_override = _dark_stone_mat
		root.add_child(step_m)

	# Zone B raised stone bridge deck + western alcove slab
	var bridge_deck := MeshInstance3D.new()
	var bdm := BoxMesh.new()
	bdm.size = Vector3(11.2, 0.12, 26.2)
	bridge_deck.mesh = bdm
	bridge_deck.position = Vector3(0.0, 0.02, 27.0)
	bridge_deck.material_override = _bridge_mat
	root.add_child(bridge_deck)

	var west_alcove := MeshInstance3D.new()
	var wam := BoxMesh.new()
	wam.size = Vector3(10.0, 0.12, 7.2)
	west_alcove.mesh = wam
	west_alcove.position = Vector3(-10.2, 0.02, 27.0)
	west_alcove.material_override = _bridge_mat
	root.add_child(west_alcove)

	# Zone C cemetery central flagged walkway + eastern crypt alcove
	var cem_path := MeshInstance3D.new()
	var cpm := BoxMesh.new()
	cpm.size = Vector3(7.4, 0.08, 34.0)
	cem_path.mesh = cpm
	cem_path.position = Vector3(0.0, 0.02, 57.0)
	cem_path.material_override = _bridge_mat
	root.add_child(cem_path)

	var east_alcove := MeshInstance3D.new()
	var eam := BoxMesh.new()
	eam.size = Vector3(7.0, 0.12, 7.2)
	east_alcove.mesh = eam
	east_alcove.position = Vector3(22.2, 0.02, 56.0)
	east_alcove.material_override = _bridge_mat
	root.add_child(east_alcove)

	# Zone E (1.0.4): frozen crypt floor, central path, ice crystals, frozen heart
	var ice_mat := StandardMaterial3D.new()
	ice_mat.albedo_color = Color(0.55, 0.72, 0.88)
	ice_mat.roughness = 0.28
	ice_mat.metallic = 0.18
	var crypt_floor := MeshInstance3D.new()
	var cfm := BoxMesh.new()
	cfm.size = Vector3(32.4, 0.12, 30.4)
	crypt_floor.mesh = cfm
	crypt_floor.position = Vector3(0.0, 0.02, 111.0)
	crypt_floor.material_override = ice_mat
	root.add_child(crypt_floor)
	var crypt_path := MeshInstance3D.new()
	var cpm2 := BoxMesh.new()
	cpm2.size = Vector3(7.4, 0.16, 30.4)
	crypt_path.mesh = cpm2
	crypt_path.position = Vector3(0.0, 0.04, 111.0)
	crypt_path.material_override = _dark_stone_mat
	root.add_child(crypt_path)
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.45, 0.85, 1.0)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.3, 0.75, 1.0)
	crystal_mat.emission_energy_multiplier = 2.6
	crystal_mat.roughness = 0.15
	for cp in [Vector3(-12.0, 0.0, 101.0), Vector3(12.0, 0.0, 101.0), Vector3(-13.5, 0.0, 110.0), Vector3(13.5, 0.0, 110.0), Vector3(-11.0, 0.0, 119.0), Vector3(11.0, 0.0, 119.0)]:
		for ci in range(3):
			var cry := MeshInstance3D.new()
			var prm := PrismMesh.new()
			prm.size = Vector3(0.9 - float(ci) * 0.18, 3.4 - float(ci) * 0.7, 0.9 - float(ci) * 0.18)
			cry.mesh = prm
			cry.position = cp + Vector3(float(ci - 1) * 0.85, prm.size.y * 0.5, float(ci % 2) * 0.7 - 0.35)
			cry.rotation_degrees = Vector3(float(ci - 1) * 9.0, float(ci) * 40.0, float(ci - 1) * -11.0)
			cry.material_override = crystal_mat
			root.add_child(cry)
	# The Frozen Heart itself, behind the boss arena
	var heart := MeshInstance3D.new()
	var hsm := SphereMesh.new()
	hsm.radius = 1.9
	hsm.height = 4.6
	heart.mesh = hsm
	heart.position = Vector3(0.0, 2.9, 123.5)
	heart.scale = Vector3(1.0, 1.0, 0.82)
	heart.material_override = crystal_mat
	root.add_child(heart)
	var heart_pedestal := MeshInstance3D.new()
	var hpm := CylinderMesh.new()
	hpm.top_radius = 2.6
	hpm.bottom_radius = 3.4
	hpm.height = 0.9
	heart_pedestal.mesh = hpm
	heart_pedestal.position = Vector3(0.0, 0.45, 123.5)
	heart_pedestal.material_override = _dark_stone_mat
	root.add_child(heart_pedestal)
	for lp in [Vector3(-8.0, 3.2, 103.0), Vector3(8.0, 3.2, 103.0), Vector3(-8.0, 3.2, 115.0), Vector3(8.0, 3.2, 115.0), Vector3(0.0, 4.2, 122.0)]:
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.light_color = Color(0.45, 0.8, 1.0)
		ol.light_energy = 3.4
		ol.omni_range = 14.0
		root.add_child(ol)
	# Gate arch pillars flanking the Zone D -> E passage
	for gx in [-3.9, 3.9]:
		_add_solid_box(root, Vector3(gx, 2.6, 96.6), Vector3(1.3, 5.2, 1.5), _dark_stone_mat, true)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(9.2, 1.1, 1.5)
	lintel.mesh = lm
	lintel.position = Vector3(0.0, 5.6, 96.6)
	lintel.material_override = _dark_stone_mat
	root.add_child(lintel)


func _build_perimeter_walls(root: Node3D) -> void:
	# Clean stone perimeter & corridor walls with full CollisionShape3D matching all 4 zones!
	var wall_defs := [
		# Zone A: Courtyard (-14..14, -12..14)
		{"p": Vector3(0.0, 1.5, -12.6), "s": Vector3(29.2, 3.0, 1.2)},
		{"p": Vector3(-14.6, 1.5, 1.0), "s": Vector3(1.2, 3.0, 27.2)},
		{"p": Vector3(14.6, 1.5, 1.0), "s": Vector3(1.2, 3.0, 27.2)},
		{"p": Vector3(-9.75, 1.5, 14.0), "s": Vector3(9.5, 3.0, 1.2)},
		{"p": Vector3(9.75, 1.5, 14.0), "s": Vector3(9.5, 3.0, 1.2)},

		# Zone B: Bridge East wall + West wall split around Treasure Alcove (z=23.5..30.5)
		{"p": Vector3(5.9, 1.0, 27.0), "s": Vector3(0.9, 2.0, 26.2)},
		{"p": Vector3(-5.9, 1.0, 18.75), "s": Vector3(0.9, 2.0, 9.7)},
		{"p": Vector3(-5.9, 1.0, 35.25), "s": Vector3(0.9, 2.0, 9.7)},
		# Zone B West Treasure Alcove (-15..-5.5, 23.5..30.5)
		{"p": Vector3(-15.5, 1.4, 27.0), "s": Vector3(1.0, 2.8, 8.0)},
		{"p": Vector3(-10.5, 1.4, 23.1), "s": Vector3(10.0, 2.8, 1.0)},
		{"p": Vector3(-10.5, 1.4, 30.9), "s": Vector3(10.0, 2.8, 1.0)},

		# Zone C: Cursed Cemetery (-20..20, 40..68) + East Crypt Alcove (19.5..25.5, 52.5..59.5)
		{"p": Vector3(-12.75, 1.5, 40.0), "s": Vector3(14.8, 3.0, 1.1)},
		{"p": Vector3(12.75, 1.5, 40.0), "s": Vector3(14.8, 3.0, 1.1)},
		{"p": Vector3(-20.6, 1.5, 54.0), "s": Vector3(1.2, 3.0, 29.2)},
		{"p": Vector3(20.4, 1.5, 46.25), "s": Vector3(1.2, 3.0, 12.8)},
		{"p": Vector3(20.4, 1.5, 63.75), "s": Vector3(1.2, 3.0, 8.8)},
		# East Crypt Alcove walls
		{"p": Vector3(25.9, 1.5, 56.0), "s": Vector3(1.0, 3.0, 8.2)},
		{"p": Vector3(23.0, 1.5, 52.0), "s": Vector3(6.2, 3.0, 1.0)},
		{"p": Vector3(23.0, 1.5, 60.0), "s": Vector3(6.2, 3.0, 1.0)},
		# Zone C North wall flanking Colonnade (-6..+6)
		{"p": Vector3(-13.0, 1.5, 68.0), "s": Vector3(14.4, 3.0, 1.2)},
		{"p": Vector3(13.0, 1.5, 68.0), "s": Vector3(14.4, 3.0, 1.2)},

		# Colonnade sides (-6..+6, 68..74)
		{"p": Vector3(-6.4, 1.5, 71.0), "s": Vector3(1.0, 3.0, 6.2)},
		{"p": Vector3(6.4, 1.5, 71.0), "s": Vector3(1.0, 3.0, 6.2)},

		# Zone D: Altar Chamber (-16..16, 74..96)
		{"p": Vector3(-11.0, 1.6, 74.0), "s": Vector3(10.6, 3.2, 1.2)},
		{"p": Vector3(11.0, 1.6, 74.0), "s": Vector3(10.6, 3.2, 1.2)},
		{"p": Vector3(-16.6, 1.6, 85.0), "s": Vector3(1.2, 3.2, 23.2)},
		{"p": Vector3(16.6, 1.6, 85.0), "s": Vector3(1.2, 3.2, 23.2)},
		{"p": Vector3(-10.2, 1.8, 96.6), "s": Vector3(14.0, 3.6, 1.2)},
		{"p": Vector3(10.2, 1.8, 96.6), "s": Vector3(14.0, 3.6, 1.2)},
		# Zone E: Krypta Mroznego Serca (-16..16, 96..126), gate gap x -3.2..3.2 above
		{"p": Vector3(-16.6, 1.8, 111.0), "s": Vector3(1.2, 3.6, 31.2)},
		{"p": Vector3(16.6, 1.8, 111.0), "s": Vector3(1.2, 3.6, 31.2)},
		{"p": Vector3(0.0, 1.8, 126.6), "s": Vector3(34.4, 3.6, 1.2)},
	]

	for wd in wall_defs:
		_add_solid_box(root, wd["p"], wd["s"], _stone_mat, true)


func _build_bridge_parapets_and_gargoyles(root: Node3D) -> void:
	# 4 sculpted Gothic Gargoyle statues perched on stone pedestals along Zone B bridge!
	var garg_positions := [
		{"pos": Vector3(-5.7, 0.0, 17.5), "yaw": 90.0},
		{"pos": Vector3(5.7, 0.0, 17.5), "yaw": -90.0},
		{"pos": Vector3(-5.7, 0.0, 34.5), "yaw": 90.0},
		{"pos": Vector3(5.7, 0.0, 34.5), "yaw": -90.0},
	]
	for gp in garg_positions:
		var g := Node3D.new()
		g.position = gp["pos"]
		g.rotation_degrees.y = float(gp["yaw"])
		root.add_child(g)

		# Pedestal column
		var ped := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.15, 2.2, 1.15)
		ped.mesh = pm
		ped.position = Vector3(0.0, 1.1, 0.0)
		ped.material_override = _dark_stone_mat
		g.add_child(ped)

		# Crouched Gargoyle torso & head
		var torso := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.42
		tm.height = 0.9
		torso.mesh = tm
		torso.position = Vector3(0.0, 2.58, 0.05)
		torso.scale = Vector3(0.95, 1.0, 1.15)
		torso.material_override = _stone_mat
		g.add_child(torso)

		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.36, 0.34, 0.42)
		head.mesh = hm
		head.position = Vector3(0.0, 3.08, 0.22)
		head.material_override = _stone_mat
		g.add_child(head)

		# Swept Gothic Stone Wings & Horns
		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wm := PrismMesh.new()
			wm.size = Vector3(0.82, 1.05, 0.1)
			wing.mesh = wm
			wing.position = Vector3(side * 0.56, 2.95, -0.22)
			wing.rotation_degrees = Vector3(-18.0, side * -28.0, side * -32.0)
			wing.material_override = _dark_stone_mat
			g.add_child(wing)

			var horn := MeshInstance3D.new()
			var hcm := CylinderMesh.new()
			hcm.top_radius = 0.015
			hcm.bottom_radius = 0.06
			hcm.height = 0.32
			horn.mesh = hcm
			horn.position = Vector3(side * 0.16, 3.34, 0.18)
			horn.rotation_degrees = Vector3(-22.0, 0.0, side * -24.0)
			horn.material_override = _dark_stone_mat
			g.add_child(horn)


func _build_cemetery_gate_tombs_and_graves(root: Node3D) -> void:
	# 1. Wrought-Iron Cemetery Gate at z = 40.2 (wide open gothic iron doors + spiked arch!)
	var gate := Node3D.new()
	gate.position = Vector3(0.0, 0.0, 40.2)
	root.add_child(gate)

	for sx in [-5.3, 5.3]:
		_add_solid_box(gate, Vector3(sx, 2.4, 0.0), Vector3(1.1, 4.8, 1.1), _dark_stone_mat, true)
		var finial := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.02
		fm.bottom_radius = 0.32
		fm.height = 0.85
		finial.mesh = fm
		finial.position = Vector3(sx, 5.2, 0.0)
		finial.material_override = _iron_mat
		gate.add_child(finial)

	# Overhead wrought-iron arch crossbar + vertical iron spikes
	var top_bar := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(10.6, 0.24, 0.24)
	top_bar.mesh = tbm
	top_bar.position = Vector3(0.0, 4.65, 0.0)
	top_bar.material_override = _iron_mat
	gate.add_child(top_bar)

	var spike_m := CylinderMesh.new()
	spike_m.top_radius = 0.01
	spike_m.bottom_radius = 0.055
	spike_m.height = 0.52
	for sp_i in range(-9, 10):
		var sp := MeshInstance3D.new()
		sp.mesh = spike_m
		sp.position = Vector3(float(sp_i) * 0.52, 5.02, 0.0)
		sp.material_override = _iron_mat
		gate.add_child(sp)

	# Open iron gate leaves swung outward
	for side in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(side * 4.7, 0.0, 0.0)
		leaf.rotation_degrees.y = side * -68.0
		gate.add_child(leaf)
		for bi in range(6):
			var bar := MeshInstance3D.new()
			var brm := CylinderMesh.new()
			brm.top_radius = 0.045
			brm.bottom_radius = 0.045
			brm.height = 3.6
			bar.mesh = brm
			bar.position = Vector3(-side * (0.3 + float(bi) * 0.45), 1.8, 0.0)
			bar.material_override = _iron_mat
			leaf.add_child(bar)

	# 2. Stone Mausoleum Tombs (Grobowce) with solid collisions
	var tomb_positions := [
		Vector3(-14.5, 0.0, 46.5),
		Vector3(14.5, 0.0, 46.5),
		Vector3(-14.0, 0.0, 62.5),
		Vector3(14.0, 0.0, 63.0),
	]
	for tp in tomb_positions:
		_add_solid_box(root, tp + Vector3(0.0, 1.4, 0.0), Vector3(3.6, 2.8, 4.6), _stone_mat, true)
		var roof := MeshInstance3D.new()
		var rm := PrismMesh.new()
		rm.size = Vector3(4.1, 1.45, 5.0)
		roof.mesh = rm
		roof.position = tp + Vector3(0.0, 3.5, 0.0)
		roof.material_override = _dark_stone_mat
		root.add_child(roof)

	# 3. Weathered Gothic Headstones & Stone Crosses (Nagrobki)
	var graves := [
		Vector3(-8.2, 0.0, 45.0), Vector3(-6.2, 0.0, 48.5), Vector3(-9.5, 0.0, 51.5),
		Vector3(-7.0, 0.0, 57.5), Vector3(-10.5, 0.0, 60.0), Vector3(-16.2, 0.0, 53.5),
		Vector3(8.0, 0.0, 44.8), Vector3(6.5, 0.0, 49.0), Vector3(10.2, 0.0, 51.8),
		Vector3(7.4, 0.0, 58.2), Vector3(10.8, 0.0, 60.5), Vector3(15.5, 0.0, 54.0),
	]
	for i in range(graves.size()):
		var gpos: Vector3 = graves[i]
		var gnode := Node3D.new()
		gnode.position = gpos
		gnode.rotation_degrees = Vector3(randf_range(-5.0, 5.0), float((i * 37) % 30 - 15), randf_range(-6.0, 6.0))
		root.add_child(gnode)

		if i % 2 == 0:
			# Gothic arched tombstone
			var slab := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.75, 1.35, 0.22)
			slab.mesh = sm
			slab.position = Vector3(0.0, 0.68, 0.0)
			slab.material_override = _dark_stone_mat
			gnode.add_child(slab)
		else:
			# Carved gothic stone cross
			var vert := MeshInstance3D.new()
			var vm := BoxMesh.new()
			vm.size = Vector3(0.24, 1.55, 0.2)
			vert.mesh = vm
			vert.position = Vector3(0.0, 0.78, 0.0)
			vert.material_override = _stone_mat
			gnode.add_child(vert)

			var horiz := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(0.86, 0.22, 0.2)
			horiz.mesh = hm
			horiz.position = Vector3(0.0, 1.08, 0.0)
			horiz.material_override = _stone_mat
			gnode.add_child(horiz)


func _build_altar_dais(root: Node3D) -> void:
	# Grand 2-tier Octagonal Gothic Altar Dais at (0, 0, 89.5) in Zone D
	var step1 := MeshInstance3D.new()
	var s1m := CylinderMesh.new()
	s1m.top_radius = 6.8
	s1m.bottom_radius = 7.4
	s1m.height = 0.16
	s1m.radial_segments = 12
	step1.mesh = s1m
	step1.position = Vector3(0.0, 0.08, 89.5)
	step1.material_override = _dark_stone_mat
	root.add_child(step1)

	var step2 := MeshInstance3D.new()
	var s2m := CylinderMesh.new()
	s2m.top_radius = 4.6
	s2m.bottom_radius = 5.1
	s2m.height = 0.16
	s2m.radial_segments = 12
	step2.mesh = s2m
	step2.position = Vector3(0.0, 0.22, 89.5)
	step2.material_override = _bridge_mat
	root.add_child(step2)

	# Glowing Altar Rune Circle
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 4.2
	tor.outer_radius = 4.45
	ring.mesh = tor
	ring.position = Vector3(0.0, 0.31, 89.5)
	ring.scale = Vector3(1.0, 0.12, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.28, 0.78, 1.0)
	rmat.emission_enabled = true
	rmat.emission = Color(0.22, 0.72, 1.0)
	rmat.emission_energy_multiplier = 2.6
	ring.material_override = rmat
	root.add_child(ring)
