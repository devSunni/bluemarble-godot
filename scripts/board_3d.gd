class_name Board3D
extends Node3D

var font_jua: Font = null
var tile_nodes: Array[Node3D] = []
var tile_price_labels: Array[Label3D] = []
var tile_owner_rims: Array[MeshInstance3D] = []
var tile_flag_nodes: Array[Node3D] = []
var tile_building_roots: Array[Node3D] = []
var tile_building_levels: Array[int] = []
var tile_target_rings: Array[MeshInstance3D] = []

var pawn_nodes: Array[Node3D] = []
var pawn_crowns: Array[Node3D] = []
var welfare_label_3d: Label3D = null
var welfare_coins_root: Node3D = null
var key_deck_root: Node3D = null

var _pulse_time := 0.0
var _space_select_active := false

func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/Jua-Regular.ttf"):
		font_jua = load("res://assets/fonts/Jua-Regular.ttf")
	_build_tabletop_base()
	_build_center_medallion()
	_build_40_tiles()

func _process(delta: float) -> void:
	_pulse_time += delta
	if _space_select_active:
		var s := 1.0 + 0.12 * sin(_pulse_time * 6.0)
		for i in range(40):
			if i != 30 and tile_target_rings[i].visible:
				tile_target_rings[i].scale = Vector3(s, 1.0, s)
	# Active crown gentle bob & spin
	for crown in pawn_crowns:
		if crown.visible:
			crown.rotation.y += delta * 2.2
			crown.position.y = 1.28 + 0.07 * sin(_pulse_time * 4.2)

func _make_mat(col: Color, roughness: float = 0.45, metallic: float = 0.05, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	return m

func _build_tabletop_base() -> void:
	# Calm Nordic slate-sage studio desk surface (rich figure-ground contrast, zero glare!)
	var floor_mi := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(95.0, 95.0)
	floor_mi.mesh = floor_mesh
	floor_mi.material_override = _make_mat(Color("#324047"), 0.95, 0.0)
	floor_mi.position = Vector3(0.0, -0.58, 0.0)
	add_child(floor_mi)

	# Scandinavian rich walnut wooden board frame
	var wood_mi := MeshInstance3D.new()
	var wood_box := BoxMesh.new()
	wood_box.size = Vector3(14.75, 0.56, 14.75)
	wood_mi.mesh = wood_box
	wood_mi.material_override = _make_mat(Color("#6e4e35"), 0.62, 0.02)
	wood_mi.position = Vector3(0.0, -0.33, 0.0)
	add_child(wood_mi)

	# Warm matte stone-sand inner inlay
	var cream_mi := MeshInstance3D.new()
	var cream_box := BoxMesh.new()
	cream_box.size = Vector3(13.98, 0.14, 13.98)
	cream_mi.mesh = cream_box
	cream_mi.material_override = _make_mat(Color("#dfd7c8"), 0.78, 0.0)
	cream_mi.position = Vector3(0.0, -0.08, 0.0)
	add_child(cream_mi)

	# Center calm matte celadon-linen dice arena
	var center_mi := MeshInstance3D.new()
	var center_box := BoxMesh.new()
	center_box.size = Vector3(10.18, 0.08, 10.18)
	center_mi.mesh = center_box
	center_mi.material_override = _make_mat(Color("#bccbc3"), 0.88, 0.0)
	center_mi.position = Vector3(0.0, -0.01, 0.0)
	add_child(center_mi)

	# Static physics floor for the 3D dice!
	var arena_body := StaticBody3D.new()
	arena_body.name = "DiceArenaFloor"
	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(10.4, 0.4, 10.4)
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -0.17, 0.0)
	arena_body.add_child(floor_col)

	# 4 invisible containment walls around the center dice arena so physical dice stay neatly inside
	var wall_positions := [
		[Vector3(0, 2.0, -4.6), Vector3(9.4, 4.4, 0.4)],
		[Vector3(0, 2.0, 4.6), Vector3(9.4, 4.4, 0.4)],
		[Vector3(-4.6, 2.0, 0), Vector3(0.4, 4.4, 9.4)],
		[Vector3(4.6, 2.0, 0), Vector3(0.4, 4.4, 9.4)],
	]
	for w in wall_positions:
		var wc := CollisionShape3D.new()
		var ws := BoxShape3D.new()
		ws.size = w[1]
		wc.shape = ws
		wc.position = w[0]
		arena_body.add_child(wc)
	add_child(arena_body)

func _build_center_medallion() -> void:
	# Classic Blue Marble ocean disc (clickable to roll dice directly!)
	var ocean := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 3.15
	cyl.bottom_radius = 3.22
	cyl.height = 0.05
	cyl.radial_segments = 48
	ocean.mesh = cyl
	ocean.material_override = _make_mat(Color("#4b87a6"), 0.66, 0.02)
	ocean.position = Vector3(0.0, 0.03, 0.15)
	add_child(ocean)

	var dice_tap_body := StaticBody3D.new()
	dice_tap_body.set_meta("dice_tap", true)
	var dt_col := CollisionShape3D.new()
	var dt_shape := CylinderShape3D.new()
	dt_shape.radius = 3.15
	dt_shape.height = 0.35
	dt_col.shape = dt_shape
	dt_col.position = Vector3(0.0, 0.15, 0.15)
	dice_tap_body.add_child(dt_col)
	add_child(dice_tap_body)

	# Brushed matte brass compass rim ring around ocean disc
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.14
	torus.outer_radius = 3.26
	torus.rings = 48
	rim.mesh = torus
	rim.material_override = _make_mat(Color("#b89448"), 0.48, 0.28)
	rim.position = Vector3(0.0, 0.05, 0.15)
	add_child(rim)

	# Stylized muted botanical sage continents
	var cont_specs := [
		[Vector3(-1.3, 0.06, -0.45), Vector3(1.5, 0.05, 1.15)],
		[Vector3(1.15, 0.06, -0.75), Vector3(1.75, 0.05, 1.25)],
		[Vector3(-0.75, 0.06, 1.15), Vector3(0.95, 0.05, 1.1)],
		[Vector3(1.35, 0.06, 1.05), Vector3(1.05, 0.05, 0.8)],
	]
	var cont_mat := _make_mat(Color("#57946f"), 0.72, 0.0)
	for cs in cont_specs:
		var cm := MeshInstance3D.new()
		var cb := CylinderMesh.new()
		cb.top_radius = cs[1].x * 0.48
		cb.bottom_radius = cs[1].x * 0.52
		cb.height = cs[1].y
		cm.mesh = cb
		cm.scale = Vector3(1.0, 1.0, cs[1].z / cs[1].x)
		cm.material_override = cont_mat
		cm.position = cs[0]
		add_child(cm)

	# Center classic emblem label
	var title_lbl := Label3D.new()
	title_lbl.text = "부루마불"
	title_lbl.font = font_jua
	title_lbl.font_size = 104
	title_lbl.pixel_size = 0.0086
	title_lbl.modulate = Color("#28594d")
	title_lbl.outline_modulate = Color("#f8f6f0")
	title_lbl.outline_size = 12
	title_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	title_lbl.position = Vector3(0.0, 0.11, -3.55)
	add_child(title_lbl)

	# 3D Welfare Treasury Tray (soft blush-linen card)
	var w_root := Node3D.new()
	w_root.position = Vector3(-3.05, 0.04, -3.15)
	add_child(w_root)
	var w_pad := MeshInstance3D.new()
	var w_box := BoxMesh.new()
	w_box.size = Vector3(2.35, 0.1, 1.45)
	w_pad.mesh = w_box
	w_pad.material_override = _make_mat(Color("#ebd2dd"), 0.74, 0.0)
	w_root.add_child(w_pad)
	welfare_coins_root = Node3D.new()
	welfare_coins_root.position = Vector3(-0.72, 0.07, 0.0)
	w_root.add_child(welfare_coins_root)
	welfare_label_3d = Label3D.new()
	welfare_label_3d.text = "사회복지기금\n0만"
	welfare_label_3d.font = font_jua
	welfare_label_3d.font_size = 54
	welfare_label_3d.pixel_size = 0.0058
	welfare_label_3d.modulate = Color("#8f3a5e")
	welfare_label_3d.outline_modulate = Color("#faf7f2")
	welfare_label_3d.outline_size = 8
	welfare_label_3d.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	welfare_label_3d.position = Vector3(0.28, 0.07, 0.0)
	w_root.add_child(welfare_label_3d)

	# 3D Stacked Matte Champagne-Gold Golden Key Deck
	key_deck_root = Node3D.new()
	key_deck_root.position = Vector3(3.05, 0.04, -3.15)
	add_child(key_deck_root)
	for k in range(6):
		var card := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(2.05, 0.055, 1.32)
		card.mesh = cb
		card.material_override = _make_mat(Color("#deb856") if k == 5 else Color("#c2993c"), 0.54, 0.18)
		card.position = Vector3(0.0, 0.03 + k * 0.06, 0.0)
		card.rotation_degrees.y = (k - 2.5) * 1.4
		key_deck_root.add_child(card)
	var key_lbl := Label3D.new()
	key_lbl.text = "황금열쇠"
	key_lbl.font = font_jua
	key_lbl.font_size = 62
	key_lbl.pixel_size = 0.0062
	key_lbl.modulate = Color("#6b4c14")
	key_lbl.outline_modulate = Color("#faf4df")
	key_lbl.outline_size = 8
	key_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	key_lbl.position = Vector3(0.0, 0.37, 0.0)
	key_deck_root.add_child(key_lbl)

func _build_40_tiles() -> void:
	var tiles := BoardData.get_tiles()
	tile_nodes.resize(40)
	tile_price_labels.resize(40)
	tile_owner_rims.resize(40)
	tile_flag_nodes.resize(40)
	tile_building_roots.resize(40)
	tile_building_levels.resize(40)
	tile_target_rings.resize(40)

	for i in range(40):
		var t: Dictionary = tiles[i]
		var root := Node3D.new()
		root.name = "Tile_%02d" % i
		root.position = t["world_pos"]
		add_child(root)
		tile_nodes[i] = root
		tile_building_levels[i] = 0

		var is_corner: bool = t["corner"]
		var side: int = int(t["side"])
		var w := BoardData.CORNER_SIZE - 0.06
		var d := BoardData.CORNER_SIZE - 0.06
		if not is_corner:
			if side == 0 or side == 2:
				w = BoardData.EDGE_STEP - 0.05
				d = BoardData.CORNER_SIZE - 0.06
			else:
				w = BoardData.CORNER_SIZE - 0.06
				d = BoardData.EDGE_STEP - 0.05

		# Calm ceramic-ivory & soft pastel tile colors (calibrated for zero glare)
		var base_col := Color("#f0ebe1")
		match t["type"]:
			"start": base_col = Color("#c9e4d5")
			"island": base_col = Color("#edd1b5")
			"welfare_receive": base_col = Color("#e9cddb")
			"space": base_col = Color("#cadbec")
			"key": base_col = Color("#eedca8")
			"welfare_pay": base_col = Color("#edd4e1")
			"special_asset": base_col = Color("#ebd4a0") if t["is_flagship"] else Color("#c8e2ea")

		# Tactile matte ceramic 3D tile slab
		var slab := MeshInstance3D.new()
		var slab_mesh := BoxMesh.new()
		slab_mesh.size = Vector3(w, 0.16, d)
		slab.mesh = slab_mesh
		slab.material_override = _make_mat(base_col, 0.72, 0.0)
		slab.position = Vector3(0.0, 0.08, 0.0)
		root.add_child(slab)

		# Clickable 3D Raycast Collider
		var sb := StaticBody3D.new()
		sb.set_meta("tile_index", i)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(w, 0.22, d)
		cs.shape = shape
		cs.position = Vector3(0.0, 0.11, 0.0)
		sb.add_child(cs)
		root.add_child(sb)

		# Color Group Ribbon along the inward edge (like physical Blue Marble!)
		var ribbon_col := Color.TRANSPARENT
		if t["type"] == "city":
			ribbon_col = BoardData.COLOR_GROUPS[t["group"]]["color"]
		elif t["type"] == "special_asset":
			ribbon_col = Color("#c8544b") if t["is_flagship"] else Color("#408aa8")
		elif t["type"] == "key":
			ribbon_col = Color("#c49a38")
		elif t["type"] == "welfare_pay":
			ribbon_col = Color("#c4608a")

		if ribbon_col.a > 0.0:
			var rib := MeshInstance3D.new()
			var rbox := BoxMesh.new()
			var r_thick := 0.34
			if side == 0 or side == 2:
				rbox.size = Vector3(w - 0.02, 0.04, r_thick)
				rib.position = Vector3(0.0, 0.175, (-d * 0.5 + r_thick * 0.5) if side == 0 else (d * 0.5 - r_thick * 0.5))
			else:
				rbox.size = Vector3(r_thick, 0.04, d - 0.02)
				rib.position = Vector3((w * 0.5 - r_thick * 0.5) if side == 1 else (-w * 0.5 + r_thick * 0.5), 0.175, 0.0)
			rib.mesh = rbox
			rib.material_override = _make_mat(ribbon_col, 0.35, 0.06)
			root.add_child(rib)

		# Glowing Owner Frame Pedestal (wraps cleanly around tile base with zero Z-fighting!)
		var rim := MeshInstance3D.new()
		var rim_box := BoxMesh.new()
		rim_box.size = Vector3(w + 0.08, 0.11, d + 0.08)
		rim.mesh = rim_box
		rim.position = Vector3(0.0, 0.055, 0.0)
		rim.visible = false
		root.add_child(rim)
		tile_owner_rims[i] = rim

		# Owner 3D Flagpost (tucked neatly at outer corner, pennant pointing outward so it never covers text!)
		var flag_root := Node3D.new()
		flag_root.visible = false
		var out_dir := -BoardData.get_tile_inward_dir(i)
		var f_side := Vector3(0.42, 0.0, 0.0) if (side == 0 or side == 2) else Vector3(0.0, 0.0, 0.42)
		flag_root.position = Vector3(out_dir.x * 0.78 + f_side.x, 0.16, out_dir.z * 0.78 + f_side.z)
		var pole := MeshInstance3D.new()
		var pole_m := CylinderMesh.new()
		pole_m.top_radius = 0.024
		pole_m.bottom_radius = 0.032
		pole_m.height = 0.68
		pole.mesh = pole_m
		pole.material_override = _make_mat(Color("#f8fafc"), 0.25, 0.6)
		pole.position = Vector3(0.0, 0.34, 0.0)
		flag_root.add_child(pole)
		var pennant := MeshInstance3D.new()
		pennant.name = "Pennant"
		var pen_m := BoxMesh.new()
		pen_m.size = Vector3(0.32, 0.2, 0.04)
		pennant.mesh = pen_m
		pennant.position = Vector3(out_dir.x * 0.15, 0.56, out_dir.z * 0.15)
		if side == 0 or side == 2:
			pennant.rotation_degrees.y = 90.0
		flag_root.add_child(pennant)
		root.add_child(flag_root)
		tile_flag_nodes[i] = flag_root

		# Tile Name Label3D (large, ultra-crisp for phone & foldable screens!)
		var name_lbl := Label3D.new()
		name_lbl.text = t["short_name"]
		name_lbl.font = font_jua
		name_lbl.font_size = 60 if is_corner else 54
		name_lbl.pixel_size = 0.006
		name_lbl.modulate = Color("#0f172a")
		name_lbl.outline_modulate = Color("#ffffff")
		name_lbl.outline_size = 11
		name_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		name_lbl.position = Vector3(0.0, 0.195, -0.14 if is_corner else -0.05)
		root.add_child(name_lbl)

		# Price / Toll Label3D
		var p_lbl := Label3D.new()
		p_lbl.font = font_jua
		p_lbl.font_size = 46
		p_lbl.pixel_size = 0.0056
		p_lbl.outline_modulate = Color("#ffffff")
		p_lbl.outline_size = 10
		p_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		p_lbl.position = Vector3(0.0, 0.195, 0.38 if is_corner else 0.34)
		if t["type"] == "city" or t["type"] == "special_asset":
			p_lbl.text = "%d만" % int(t["price"])
			p_lbl.modulate = Color("#475569")
		elif t["type"] == "start":
			p_lbl.text = "◀ +20만"
			p_lbl.modulate = Color("#14532d")
		elif t["type"] == "island":
			p_lbl.text = "3턴 휴식"
			p_lbl.modulate = Color("#7c2d12")
		elif t["type"] == "welfare_receive":
			p_lbl.text = "0만"
			p_lbl.modulate = Color("#831843")
		elif t["type"] == "space":
			p_lbl.text = "로켓발사"
			p_lbl.modulate = Color("#1e3a8a")
		elif t["type"] == "welfare_pay":
			p_lbl.text = "-15만"
			p_lbl.modulate = Color("#9d174d")
		else:
			p_lbl.text = "카드"
			p_lbl.modulate = Color("#854d0e")
		root.add_child(p_lbl)
		tile_price_labels[i] = p_lbl

		# Building anchor root (positioned along the colored ribbon edge!)
		var b_root := Node3D.new()
		var in_dir := BoardData.get_tile_inward_dir(i)
		b_root.position = Vector3(in_dir.x * 0.62, 0.19, in_dir.z * 0.62)
		if side == 1 or side == 3:
			b_root.rotation_degrees.y = 90.0
		root.add_child(b_root)
		tile_building_roots[i] = b_root

		# Space Travel pulsing golden target ring
		var ring := MeshInstance3D.new()
		var ring_m := TorusMesh.new()
		ring_m.inner_radius = 0.42
		ring_m.outer_radius = 0.54
		ring.mesh = ring_m
		ring.material_override = _make_mat(Color("#facc15"), 0.2, 0.6, Color("#f59e0b"), 1.2)
		ring.position = Vector3(0.0, 0.26, 0.0)
		ring.visible = false
		root.add_child(ring)
		tile_target_rings[i] = ring

		# Iconic miniature 3D diorama props on signature tiles!
		if i == 10:
			_add_palm_tree_prop(root, Vector3(-0.58, 0.16, 0.56))
		elif i == 30:
			_add_rocket_prop(root, Vector3(0.58, 0.16, -0.56))
		elif i == 39:
			_add_namsan_tower_prop(root, Vector3(-0.62, 0.18, 0.0))

func _add_palm_tree_prop(parent: Node3D, pos: Vector3) -> void:
	var p := Node3D.new()
	p.position = pos
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.05
	tm.bottom_radius = 0.08
	tm.height = 0.65
	trunk.mesh = tm
	trunk.material_override = _make_mat(Color("#7a5033"), 0.78)
	trunk.position = Vector3(0, 0.32, 0)
	trunk.rotation_degrees.z = -12.0
	p.add_child(trunk)
	var leaf_mat := _make_mat(Color("#4d8c61"), 0.62)
	for ang in [0, 90, 180, 270]:
		var leaf := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.36, 0.05, 0.14)
		leaf.mesh = lm
		leaf.material_override = leaf_mat
		var rad := deg_to_rad(float(ang))
		leaf.position = Vector3(0.06 + cos(rad) * 0.16, 0.64, sin(rad) * 0.16)
		leaf.rotation_degrees = Vector3(0.0, -float(ang), -18.0)
		p.add_child(leaf)
	parent.add_child(p)

func _add_rocket_prop(parent: Node3D, pos: Vector3) -> void:
	var r := Node3D.new()
	r.position = pos
	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.11
	bm.bottom_radius = 0.14
	bm.height = 0.56
	body.mesh = bm
	body.material_override = _make_mat(Color("#f8fafc"), 0.25, 0.45)
	body.position = Vector3(0, 0.32, 0)
	r.add_child(body)
	var nose := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.01
	nm.bottom_radius = 0.115
	nm.height = 0.24
	nose.mesh = nm
	nose.material_override = _make_mat(Color("#c44b4b"), 0.42, 0.14)
	nose.position = Vector3(0, 0.72, 0)
	r.add_child(nose)
	var win := MeshInstance3D.new()
	var wm := SphereMesh.new()
	wm.radius = 0.06
	win.mesh = wm
	win.material_override = _make_mat(Color("#5998b8"), 0.28, 0.3)
	win.position = Vector3(0, 0.4, 0.11)
	r.add_child(win)
	parent.add_child(r)

func _add_namsan_tower_prop(parent: Node3D, pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.045
	sm.bottom_radius = 0.065
	sm.height = 0.68
	shaft.mesh = sm
	shaft.material_override = _make_mat(Color("#f8fafc"), 0.3, 0.4)
	shaft.position = Vector3(0, 0.34, 0)
	t.add_child(shaft)
	var pod := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.14
	pm.bottom_radius = 0.11
	pm.height = 0.16
	pod.mesh = pm
	pod.material_override = _make_mat(Color("#c99840"), 0.38, 0.45)
	pod.position = Vector3(0, 0.58, 0)
	t.add_child(pod)
	var ant := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.01
	am.bottom_radius = 0.02
	am.height = 0.24
	ant.mesh = am
	ant.material_override = _make_mat(Color("#c44b4b"), 0.42, 0.3)
	ant.position = Vector3(0, 0.78, 0)
	t.add_child(ant)
	parent.add_child(t)

func setup_pawns(players: Array) -> void:
	for pn in pawn_nodes:
		if is_instance_valid(pn):
			pn.queue_free()
	pawn_nodes.clear()
	pawn_crowns.clear()

	for p in players:
		var root := Node3D.new()
		root.name = "Pawn_%d" % int(p["id"])
		var col := Color.html(str(p["color_hex"]))
		var dark_col := Color.html(str(p["dark_hex"]))
		var cid := str(p["char_id"])

		# Pedestal base
		var base := MeshInstance3D.new()
		var base_m := CylinderMesh.new()
		base_m.top_radius = 0.24
		base_m.bottom_radius = 0.28
		base_m.height = 0.12
		base.mesh = base_m
		base.material_override = _make_mat(dark_col, 0.28, 0.2)
		base.position = Vector3(0.0, 0.06, 0.0)
		root.add_child(base)

		# Toy figurine body
		var body := MeshInstance3D.new()
		var body_m := CapsuleMesh.new()
		body_m.radius = 0.18
		body_m.height = 0.52
		body.mesh = body_m
		body.material_override = _make_mat(col, 0.32, 0.08)
		body.position = Vector3(0.0, 0.38, 0.0)
		root.add_child(body)

		# Cute sculpted head
		var head := MeshInstance3D.new()
		var head_m := SphereMesh.new()
		head_m.radius = 0.21
		head.mesh = head_m
		var head_col := Color("#f8fafc") if cid == "popo" else col.lightened(0.18)
		head.material_override = _make_mat(head_col, 0.35, 0.04)
		head.position = Vector3(0.0, 0.72, 0.0)
		root.add_child(head)

		# Distinct 3D animal ears / features!
		_add_animal_features(root, cid, col, dark_col)

		# Crisp floating name/crown badge above active pawn
		var crown := Node3D.new()
		crown.position = Vector3(0.0, 1.28, 0.0)
		var c_mesh := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.16
		cone.bottom_radius = 0.1
		cone.height = 0.14
		cone.radial_segments = 6
		c_mesh.mesh = cone
		c_mesh.material_override = _make_mat(Color("#facc15"), 0.2, 0.7, Color("#f59e0b"), 0.65)
		crown.add_child(c_mesh)
		crown.visible = false
		root.add_child(crown)
		pawn_crowns.append(crown)

		add_child(root)
		pawn_nodes.append(root)

func _add_animal_features(root: Node3D, cid: String, col: Color, dark_col: Color) -> void:
	# Cute vinyl-toy face (shiny dark eyes + rosy cheeks + cute nose facing +Z camera!)
	var eye_mat := _make_mat(Color("#0f172a"), 0.15, 0.1)
	var cheek_mat := _make_mat(Color("#fb7185"), 0.5)
	var nose_mat := _make_mat(Color("#f59e0b") if cid == "leo" else Color("#1e293b"), 0.3)
	for sx in [-0.075, 0.075]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.032
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(sx, 0.75, 0.185)
		root.add_child(eye)
		var cheek := MeshInstance3D.new()
		var chm := SphereMesh.new()
		chm.radius = 0.028
		cheek.mesh = chm
		cheek.material_override = cheek_mat
		cheek.position = Vector3(sx * 1.45, 0.69, 0.165)
		root.add_child(cheek)
	var nose := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.026
	nose.mesh = nm
	nose.material_override = nose_mat
	nose.position = Vector3(0.0, 0.71, 0.205)
	root.add_child(nose)

	var ear_mat := _make_mat(Color("#1e293b") if cid == "popo" else dark_col, 0.38, 0.05)
	if cid == "ruby":
		# Tall bunny ears
		for sx in [-0.09, 0.09]:
			var ear := MeshInstance3D.new()
			var em := CapsuleMesh.new()
			em.radius = 0.055
			em.height = 0.32
			ear.mesh = em
			ear.material_override = _make_mat(col.lightened(0.3), 0.35, 0.02)
			ear.position = Vector3(sx, 0.99, 0.0)
			ear.rotation_degrees.z = -10.0 if sx > 0 else 10.0
			root.add_child(ear)
	elif cid == "leo":
		# Golden lion mane ring
		var mane := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.18
		tm.outer_radius = 0.27
		mane.mesh = tm
		mane.material_override = _make_mat(Color("#f59e0b"), 0.45, 0.05)
		mane.position = Vector3(0.0, 0.72, 0.0)
		mane.rotation_degrees.x = 90.0
		root.add_child(mane)
	elif cid == "dino":
		# Cute dino crest ridge
		for i in range(3):
			var sp := MeshInstance3D.new()
			var sm := PrismMesh.new()
			sm.size = Vector3(0.08, 0.14, 0.1)
			sp.mesh = sm
			sp.material_override = _make_mat(Color("#fde047"), 0.35, 0.1)
			sp.position = Vector3(0.0, 0.93 - i * 0.05, -0.05 - i * 0.08)
			root.add_child(sp)
	else:
		# Cute round or pointed ears (panda / fox / cat)
		for sx in [-0.14, 0.14]:
			var ear := MeshInstance3D.new()
			if cid == "coco" or cid == "momo":
				var pm := PrismMesh.new()
				pm.size = Vector3(0.12, 0.16, 0.1)
				ear.mesh = pm
			else:
				var sm := SphereMesh.new()
				sm.radius = 0.075
				ear.mesh = sm
			ear.material_override = ear_mat
			ear.position = Vector3(sx, 0.9, 0.0)
			root.add_child(ear)

func _create_3d_building(kind: String) -> Node3D:
	var b := Node3D.new()
	if kind == "villa":
		# Matte botanical sage-green pitched cottage
		var walls := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(0.26, 0.24, 0.24)
		walls.mesh = wb
		walls.material_override = _make_mat(Color("#f7f4ec"), 0.65, 0.0)
		walls.position = Vector3(0.0, 0.12, 0.0)
		b.add_child(walls)
		var roof := MeshInstance3D.new()
		var rp := PrismMesh.new()
		rp.size = Vector3(0.33, 0.19, 0.29)
		roof.mesh = rp
		roof.material_override = _make_mat(Color("#3d8f66"), 0.58, 0.04)
		roof.position = Vector3(0.0, 0.32, 0.0)
		b.add_child(roof)
		var win := MeshInstance3D.new()
		var winb := BoxMesh.new()
		winb.size = Vector3(0.09, 0.09, 0.255)
		win.mesh = winb
		win.material_override = _make_mat(Color("#f5dfa0"), 0.4, 0.0, Color("#f0cb75"), 0.35)
		win.position = Vector3(0.0, 0.13, 0.0)
		b.add_child(win)
	elif kind == "building":
		# Modern matte steel-blue architectural tower
		var tower := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.26, 0.56, 0.26)
		tower.mesh = tb
		tower.material_override = _make_mat(Color("#416db5"), 0.5, 0.12)
		tower.position = Vector3(0.0, 0.28, 0.0)
		b.add_child(tower)
		for row in [0.18, 0.34, 0.48]:
			var wband := MeshInstance3D.new()
			var wb := BoxMesh.new()
			wb.size = Vector3(0.275, 0.055, 0.18)
			wband.mesh = wb
			wband.material_override = _make_mat(Color("#f6e7bd"), 0.35, 0.0, Color("#f0d48a"), 0.3)
			wband.position = Vector3(0.0, row, 0.0)
			b.add_child(wband)
		var spire := MeshInstance3D.new()
		var spm := CylinderMesh.new()
		spm.top_radius = 0.015
		spm.bottom_radius = 0.03
		spm.height = 0.18
		spire.mesh = spm
		spire.material_override = _make_mat(Color("#cbd5e1"), 0.35, 0.5)
		spire.position = Vector3(0.0, 0.64, 0.0)
		b.add_child(spire)
	else:
		# Boutique terracotta-crimson grand hotel with brushed brass crown
		var main_b := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.38, 0.66, 0.3)
		main_b.mesh = mb
		main_b.material_override = _make_mat(Color("#c94b4b"), 0.5, 0.1)
		main_b.position = Vector3(0.0, 0.33, 0.0)
		b.add_child(main_b)
		var crown := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.1
		cm.height = 0.16
		cm.radial_segments = 6
		crown.mesh = cm
		crown.material_override = _make_mat(Color("#deb65b"), 0.3, 0.6, Color("#d4a442"), 0.35)
		crown.position = Vector3(0.0, 0.74, 0.0)
		b.add_child(crown)
		var door := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(0.14, 0.18, 0.315)
		door.mesh = db
		door.material_override = _make_mat(Color("#e6c56e"), 0.35, 0.45)
		door.position = Vector3(0.0, 0.1, 0.0)
		b.add_child(door)
	return b

func sync_board_state(engine: GameEngine, animate_tile: int = -1) -> void:
	var tiles := BoardData.get_tiles()
	var s := engine.state

	# Update welfare treasury coins & counter!
	var wf: int = int(s["welfare_fund"])
	welfare_label_3d.text = "사회복지기금\n%d만" % wf
	tile_price_labels[20].text = "%d만" % wf
	_rebuild_welfare_coins(wf)

	_space_select_active = (str(s["phase"]) == "space_select")
	for i in range(40):
		tile_target_rings[i].visible = _space_select_active and i != 30
		var t: Dictionary = tiles[i]
		if t["type"] != "city" and t["type"] != "special_asset":
			continue
		var own: Dictionary = s["ownership"][i]
		var owner_id: int = int(own["owner_id"])
		var lvl: int = int(own["level"])

		if owner_id >= 0:
			var owner: Dictionary = s["players"][owner_id]
			var o_col := Color.html(str(owner["color_hex"]))
			tile_owner_rims[i].visible = true
			tile_owner_rims[i].material_override = _make_mat(o_col, 0.3, 0.2, o_col, 0.28)
			tile_flag_nodes[i].visible = true
			var pen: MeshInstance3D = tile_flag_nodes[i].get_node("Pennant")
			pen.material_override = _make_mat(o_col, 0.3, 0.15)
			tile_price_labels[i].text = "%s %d만" % [owner["emoji"], engine.get_tile_toll(i)]
			tile_price_labels[i].modulate = o_col
		else:
			tile_owner_rims[i].visible = false
			tile_flag_nodes[i].visible = false
			tile_price_labels[i].text = "%d만" % int(t["price"])
			tile_price_labels[i].modulate = Color("#475569")

		# Sync 3D miniature buildings (drop from sky with squash-and-stretch when newly built!)
		if t["type"] == "city" and tile_building_levels[i] != lvl:
			var old_lvl := tile_building_levels[i]
			tile_building_levels[i] = lvl
			var broot := tile_building_roots[i]
			for c in broot.get_children():
				c.queue_free()
			var specs: Array = []
			if lvl >= 1:
				specs.append(["villa", Vector3(-0.34, 0.0, 0.0)])
			if lvl >= 2:
				specs.append(["building", Vector3(0.0, 0.0, 0.0)])
			if lvl >= 3:
				specs.append(["hotel", Vector3(0.36, 0.0, 0.0)])
			for idx_b in range(specs.size()):
				var bnode := _create_3d_building(specs[idx_b][0])
				var target_pos: Vector3 = specs[idx_b][1]
				broot.add_child(bnode)
				if i == animate_tile and (idx_b + 1) > old_lvl:
					bnode.position = target_pos + Vector3(0.0, 2.8, 0.0)
					var tw := create_tween()
					tw.tween_property(bnode, "position", target_pos, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
					tw.parallel().tween_property(bnode, "scale", Vector3(1.22, 0.78, 1.22), 0.14).set_delay(0.16)
					tw.tween_property(bnode, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK)
				else:
					bnode.position = target_pos

	sync_pawns_instant(engine)

func _rebuild_welfare_coins(welfare_fund: int) -> void:
	for c in welfare_coins_root.get_children():
		c.queue_free()
	var coin_count := mini(12, welfare_fund / 15)
	var coin_mat := _make_mat(Color("#facc15"), 0.2, 0.8, Color("#f59e0b"), 0.3)
	for i in range(coin_count):
		var cm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.2
		cyl.bottom_radius = 0.2
		cyl.height = 0.055
		cm.mesh = cyl
		cm.material_override = coin_mat
		var stack_x := -0.15 if i % 2 == 0 else 0.18
		cm.position = Vector3(stack_x, 0.03 + float(i / 2) * 0.06, 0.0)
		welfare_coins_root.add_child(cm)

func get_pawn_slot_world_pos(engine: GameEngine, player_id: int, tile_index: int) -> Vector3:
	var base := BoardData.get_tile_world_pos(tile_index)
	var same_tile: Array[int] = []
	for p in engine.state["players"]:
		if not p["bankrupt"] and int(p["pos"]) == tile_index:
			same_tile.append(int(p["id"]))
	var slot := same_tile.find(player_id)
	if slot < 0:
		slot = 0
	var offsets := [
		Vector3(-0.24, 0.0, 0.16),
		Vector3(0.24, 0.0, 0.16),
		Vector3(-0.24, 0.0, -0.16),
		Vector3(0.24, 0.0, -0.16),
	]
	var off: Vector3 = Vector3.ZERO if same_tile.size() <= 1 else offsets[slot % 4]
	return Vector3(base.x + off.x, 0.17, base.z + off.z)

func sync_pawns_instant(engine: GameEngine) -> void:
	var active_idx: int = int(engine.state["turn_index"])
	for p in engine.state["players"]:
		var pid: int = int(p["id"])
		if pid >= pawn_nodes.size():
			continue
		var pn := pawn_nodes[pid]
		pn.visible = not p["bankrupt"]
		pawn_crowns[pid].visible = (pid == active_idx and not p["bankrupt"])
		if pn.visible:
			pn.position = get_pawn_slot_world_pos(engine, pid, int(p["pos"]))

func animate_pawn_hop(engine: GameEngine, player_id: int, to_tile: int, duration: float = 0.18) -> void:
	if player_id >= pawn_nodes.size():
		return
	var pn := pawn_nodes[player_id]
	var start_pos := pn.position
	var end_pos := get_pawn_slot_world_pos(engine, player_id, to_tile)
	var mid_pos := start_pos.lerp(end_pos, 0.5) + Vector3(0.0, 0.85, 0.0)
	var tw := create_tween()
	tw.tween_property(pn, "position", mid_pos, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pn, "scale", Vector3(0.88, 1.18, 0.88), duration * 0.5)
	tw.tween_property(pn, "position", end_pos, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(pn, "scale", Vector3(1.16, 0.84, 1.16), duration * 0.32)
	tw.tween_property(pn, "scale", Vector3.ONE, duration * 0.22)
	await tw.finished

func animate_pawn_rocket(engine: GameEngine, player_id: int, to_tile: int) -> void:
	if player_id >= pawn_nodes.size():
		return
	var pn := pawn_nodes[player_id]
	var start_pos := pn.position
	var end_pos := get_pawn_slot_world_pos(engine, player_id, to_tile)
	var peak := start_pos.lerp(end_pos, 0.5) + Vector3(0.0, 4.6, 0.0)
	var tw := create_tween()
	tw.tween_property(pn, "position", peak, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pn, "rotation_degrees:y", pn.rotation_degrees.y + 360.0, 0.68)
	tw.tween_property(pn, "position", end_pos, 0.36).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished

func bump_key_deck() -> void:
	if not is_instance_valid(key_deck_root):
		return
	var tw := create_tween()
	tw.tween_property(key_deck_root, "scale", Vector3(1.18, 1.25, 1.18), 0.14).set_trans(Tween.TRANS_BACK)
	tw.tween_property(key_deck_root, "scale", Vector3.ONE, 0.18)
