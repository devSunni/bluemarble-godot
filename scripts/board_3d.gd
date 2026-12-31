class_name Board3D
extends Node3D

var font_jua: Font = null
var _scn_villa: PackedScene = null
var _scn_tower: PackedScene = null
var _scn_hotel: PackedScene = null
var _scn_pawn: PackedScene = null
var _scn_palm: PackedScene = null
var _scn_rocket: PackedScene = null
var _scn_namsan: PackedScene = null
var _scn_key_card: PackedScene = null

var tile_nodes: Array[Node3D] = []
var tile_owner_badges: Array[Node3D] = []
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
	_scn_villa = _load_scene("res://assets/models/building_villa.glb")
	_scn_tower = _load_scene("res://assets/models/building_tower.glb")
	_scn_hotel = _load_scene("res://assets/models/building_hotel.glb")
	_scn_pawn = _load_scene("res://assets/models/pawn_base.glb")
	_scn_palm = _load_scene("res://assets/models/prop_palm.glb")
	_scn_rocket = _load_scene("res://assets/models/prop_rocket.glb")
	_scn_namsan = _load_scene("res://assets/models/prop_namsan.glb")
	_scn_key_card = _load_scene("res://assets/models/key_card.glb")

	_build_tabletop_base()
	_build_center_medallion()
	_build_40_tiles()

func _load_scene(path: String) -> PackedScene:
	if ResourceLoader.exists(path):
		return load(path) as PackedScene
	return null

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _process(delta: float) -> void:
	_pulse_time += delta
	if _space_select_active:
		var s := 1.0 + 0.08 * sin(_pulse_time * 3.0)
		for i in range(40):
			if i != 30 and tile_target_rings[i].visible:
				tile_target_rings[i].scale = Vector3(s, 1.0, s)
	# Calm, subtle active crown bob (zero dizzy spinning)
	for crown in pawn_crowns:
		if crown.visible:
			crown.position.y = 1.24 + 0.03 * sin(_pulse_time * 2.2)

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
	# Tactile Nordic slate-linen studio desk mat with woven PBR normal map!
	var floor_mi := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(96.0, 96.0)
	floor_mi.mesh = floor_mesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_texture = _load_tex("res://assets/textures/desk_felt_albedo.png")
	fmat.normal_enabled = true
	fmat.normal_texture = _load_tex("res://assets/textures/desk_felt_normal.png")
	fmat.normal_scale = 0.55
	fmat.roughness = 0.90
	fmat.metallic = 0.0
	fmat.uv1_scale = Vector3(14.0, 14.0, 1.0)
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(0.0, -0.58, 0.0)
	add_child(floor_mi)

	# Handcrafted oiled walnut wooden board tray with full PBR albedo + normal + roughness!
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_texture = _load_tex("res://assets/textures/wood_walnut_albedo.png")
	wood_mat.normal_enabled = true
	wood_mat.normal_texture = _load_tex("res://assets/textures/wood_walnut_normal.png")
	wood_mat.normal_scale = 0.72
	wood_mat.roughness_texture = _load_tex("res://assets/textures/wood_walnut_roughness.png")
	wood_mat.roughness = 0.65
	wood_mat.metallic = 0.04
	wood_mat.uv1_triplanar = true
	wood_mat.uv1_scale = Vector3(0.24, 0.24, 0.24)

	var wood_mi := MeshInstance3D.new()
	var wood_box := BoxMesh.new()
	wood_box.size = Vector3(14.88, 0.58, 14.88)
	wood_mi.mesh = wood_box
	wood_mi.material_override = wood_mat
	wood_mi.position = Vector3(0.0, -0.34, 0.0)
	add_child(wood_mi)

	# Subtle chamfered top bevel lip + brushed brass inlay rails around the wooden tray
	var brass_mat := _make_mat(Color("#c9a350"), 0.28, 0.80)
	var rail_len := 14.42
	var rail_off := 7.18
	for spec in [
		[Vector3(0, -0.04, -rail_off), Vector3(rail_len, 0.035, 0.055)],
		[Vector3(0, -0.04, rail_off), Vector3(rail_len, 0.035, 0.055)],
		[Vector3(-rail_off, -0.04, 0), Vector3(0.055, 0.035, rail_len)],
		[Vector3(rail_off, -0.04, 0), Vector3(0.055, 0.035, rail_len)],
	]:
		var rail := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = spec[1]
		rail.mesh = rb
		rail.material_override = brass_mat
		rail.position = spec[0]
		add_child(rail)

	# Warm stone-linen inner recessed inlay bed
	var cream_mi := MeshInstance3D.new()
	var cream_box := BoxMesh.new()
	cream_box.size = Vector3(14.04, 0.14, 14.04)
	cream_mi.mesh = cream_box
	cream_mi.material_override = _make_mat(Color("#d8d1c4"), 0.82, 0.0)
	cream_mi.position = Vector3(0.0, -0.08, 0.0)
	add_child(cream_mi)

	# Center 2K Deluxe Illustrated World-Map Board Surface!
	var center_mi := MeshInstance3D.new()
	var center_plane := PlaneMesh.new()
	center_plane.size = Vector2(10.18, 10.18)
	center_mi.mesh = center_plane
	var cmat := StandardMaterial3D.new()
	cmat.albedo_texture = _load_tex("res://assets/textures/center_board_art.png")
	cmat.roughness = 0.72
	cmat.metallic = 0.02
	cmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	center_mi.material_override = cmat
	center_mi.position = Vector3(0.0, 0.035, 0.0)
	add_child(center_mi)

	# Static physics floor + 4 invisible dice arena containment walls
	var arena_body := StaticBody3D.new()
	arena_body.name = "DiceArenaFloor"
	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(10.4, 0.4, 10.4)
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -0.165, 0.0)
	arena_body.add_child(floor_col)

	var wall_positions := [
		[Vector3(0, 2.0, -4.5), Vector3(9.2, 4.4, 0.4)],
		[Vector3(0, 2.0, 4.5), Vector3(9.2, 4.4, 0.4)],
		[Vector3(-4.5, 2.0, 0), Vector3(0.4, 4.4, 9.2)],
		[Vector3(4.5, 2.0, 0), Vector3(0.4, 4.4, 9.2)],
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
	# Clickable dice-tap collider right over the illustrated globe!
	var dice_tap_body := StaticBody3D.new()
	dice_tap_body.set_meta("dice_tap", true)
	var dt_col := CollisionShape3D.new()
	var dt_shape := CylinderShape3D.new()
	dt_shape.radius = 3.05
	dt_shape.height = 0.35
	dt_col.shape = dt_shape
	dt_col.position = Vector3(0.0, 0.16, 0.29)
	dice_tap_body.add_child(dt_col)
	add_child(dice_tap_body)

	# Tactile 3D sculpted brushed-brass compass bezel rim around the illustrated ocean medallion!
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.99
	torus.outer_radius = 3.11
	torus.rings = 64
	torus.ring_segments = 16
	rim.mesh = torus
	rim.material_override = _make_mat(Color("#cfa952"), 0.26, 0.84)
	rim.position = Vector3(0.0, 0.048, 0.29)
	add_child(rim)

	# 3D Welfare Treasury Tray (aligned cleanly with engraved box on center_board_art.png!)
	var w_root := Node3D.new()
	w_root.position = Vector3(-3.15, 0.04, -3.35)
	add_child(w_root)
	welfare_coins_root = Node3D.new()
	welfare_coins_root.position = Vector3(-0.82, 0.01, 0.0)
	w_root.add_child(welfare_coins_root)
	welfare_label_3d = Label3D.new()
	welfare_label_3d.text = "사회복지기금\n0만"
	welfare_label_3d.font = font_jua
	welfare_label_3d.font_size = 52
	welfare_label_3d.pixel_size = 0.0054
	welfare_label_3d.modulate = Color("#7d2e50")
	welfare_label_3d.outline_modulate = Color("#faf6f2")
	welfare_label_3d.outline_size = 8
	welfare_label_3d.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	welfare_label_3d.position = Vector3(0.32, 0.02, 0.0)
	w_root.add_child(welfare_label_3d)

	# 3D Stacked Beveled Golden Key Deck (using key_card.glb!)
	key_deck_root = Node3D.new()
	key_deck_root.position = Vector3(3.15, 0.04, -3.35)
	add_child(key_deck_root)
	for k in range(6):
		var card_node: Node3D
		if _scn_key_card != null:
			card_node = _scn_key_card.instantiate()
		else:
			var card := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(2.02, 0.055, 1.28)
			card.mesh = cb
			card.material_override = _make_mat(Color("#deb856"), 0.38, 0.35)
			card_node = card
		card_node.position = Vector3(0.0, 0.035 + k * 0.06, 0.0)
		card_node.rotation_degrees.y = (k - 2.5) * 1.15
		key_deck_root.add_child(card_node)
	var key_lbl := Label3D.new()
	key_lbl.text = "황금열쇠"
	key_lbl.font = font_jua
	key_lbl.font_size = 60
	key_lbl.pixel_size = 0.006
	key_lbl.modulate = Color("#5c3e0e")
	key_lbl.outline_modulate = Color("#fbf2d6")
	key_lbl.outline_size = 8
	key_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	key_lbl.position = Vector3(0.0, 0.385, 0.0)
	key_deck_root.add_child(key_lbl)

func _build_40_tiles() -> void:
	var tiles := BoardData.get_tiles()
	tile_nodes.resize(40)
	tile_owner_badges.resize(40)
	tile_price_labels.resize(40)
	tile_owner_rims.resize(40)
	tile_flag_nodes.resize(40)
	tile_building_roots.resize(40)
	tile_building_levels.resize(40)
	tile_target_rings.resize(40)

	var slab_edge_mat := _make_mat(Color("#e0d8c8"), 0.68, 0.02)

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
		var w := BoardData.CORNER_SIZE - 0.05
		var d := BoardData.CORNER_SIZE - 0.05
		if not is_corner:
			if side == 0 or side == 2:
				w = BoardData.EDGE_STEP - 0.04
				d = BoardData.CORNER_SIZE - 0.05
			else:
				w = BoardData.CORNER_SIZE - 0.05
				d = BoardData.EDGE_STEP - 0.04

		# Physical ceramic-wood 3D tile slab base
		var slab := MeshInstance3D.new()
		var slab_mesh := BoxMesh.new()
		slab_mesh.size = Vector3(w, 0.16, d)
		slab.mesh = slab_mesh
		slab.material_override = slab_edge_mat
		slab.position = Vector3(0.0, 0.08, 0.0)
		root.add_child(slab)

		# High-resolution printed top tile graphic (flags, icons, ribbon, typography!)
		var top_face := MeshInstance3D.new()
		var top_plane := PlaneMesh.new()
		top_plane.size = Vector2(w - 0.01, d - 0.01)
		top_face.mesh = top_plane
		var tmat := StandardMaterial3D.new()
		tmat.albedo_texture = _load_tex("res://assets/textures/tiles/tile_%02d.png" % i)
		tmat.roughness = 0.64
		tmat.metallic = 0.02
		tmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		top_face.material_override = tmat
		top_face.position = Vector3(0.0, 0.163, 0.0)
		root.add_child(top_face)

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

		# Ownership pedestal frame around tile base (shows cleanly when owned!)
		var rim := MeshInstance3D.new()
		var rim_box := BoxMesh.new()
		rim_box.size = Vector3(w + 0.07, 0.12, d + 0.07)
		rim.mesh = rim_box
		rim.position = Vector3(0.0, 0.06, 0.0)
		rim.visible = false
		root.add_child(rim)
		tile_owner_rims[i] = rim

		# Owner 3D miniature brass flagpole at outer corner
		var flag_root := Node3D.new()
		flag_root.visible = false
		var out_dir := -BoardData.get_tile_inward_dir(i)
		var f_side := Vector3(0.42, 0.0, 0.0) if (side == 0 or side == 2) else Vector3(0.0, 0.0, 0.42)
		flag_root.position = Vector3(out_dir.x * 0.77 + f_side.x, 0.16, out_dir.z * 0.77 + f_side.z)
		var pole := MeshInstance3D.new()
		var pole_m := CylinderMesh.new()
		pole_m.top_radius = 0.022
		pole_m.bottom_radius = 0.03
		pole_m.height = 0.66
		pole.mesh = pole_m
		pole.material_override = _make_mat(Color("#d8b664"), 0.25, 0.82)
		pole.position = Vector3(0.0, 0.33, 0.0)
		flag_root.add_child(pole)
		var pennant := MeshInstance3D.new()
		pennant.name = "Pennant"
		var pen_m := BoxMesh.new()
		pen_m.size = Vector3(0.30, 0.18, 0.035)
		pennant.mesh = pen_m
		pennant.position = Vector3(out_dir.x * 0.14, 0.55, out_dir.z * 0.14)
		if side == 0 or side == 2:
			pennant.rotation_degrees.y = 90.0
		flag_root.add_child(pennant)
		root.add_child(flag_root)
		tile_flag_nodes[i] = flag_root

		# Dynamic Ownership / Toll Plaque (hidden until owned, or live fund on tile 20!)
		var badge_root := Node3D.new()
		badge_root.visible = (i == 20)
		var b_bg := MeshInstance3D.new()
		b_bg.name = "BadgeBg"
		var b_box := BoxMesh.new()
		b_box.size = Vector3(0.84, 0.028, 0.26)
		b_bg.mesh = b_box
		b_bg.material_override = _make_mat(Color("#faf7f2"), 0.55, 0.02)
		badge_root.add_child(b_bg)

		var p_lbl := Label3D.new()
		p_lbl.font = font_jua
		p_lbl.font_size = 44
		p_lbl.pixel_size = 0.0046
		p_lbl.modulate = Color("#ffffff")
		p_lbl.outline_modulate = Color(0, 0, 0, 0.28)
		p_lbl.outline_size = 4
		p_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		p_lbl.position = Vector3(0.0, 0.018, 0.0)
		if i == 20:
			p_lbl.text = "0만"
			p_lbl.modulate = Color("#8c2f58")
		badge_root.add_child(p_lbl)

		# Position badge neatly over the printed price pill!
		if is_corner:
			badge_root.position = Vector3(0.0, 0.172, 0.52)
		elif side == 0:
			badge_root.position = Vector3(0.0, 0.172, 0.59)
		elif side == 2:
			badge_root.position = Vector3(0.0, 0.172, 0.25)
		elif side == 1:
			badge_root.position = Vector3(-0.18, 0.172, 0.30)
		else:
			badge_root.position = Vector3(0.18, 0.172, 0.30)
		root.add_child(badge_root)
		tile_owner_badges[i] = badge_root
		tile_price_labels[i] = p_lbl

		# Building anchor root along the inward colored ribbon!
		var b_root := Node3D.new()
		var in_dir := BoardData.get_tile_inward_dir(i)
		b_root.position = Vector3(in_dir.x * 0.64, 0.165, in_dir.z * 0.64)
		if side == 1 or side == 3:
			b_root.rotation_degrees.y = 90.0
		root.add_child(b_root)
		tile_building_roots[i] = b_root

		# Space Travel pulsing brass target ring
		var ring := MeshInstance3D.new()
		var ring_m := TorusMesh.new()
		ring_m.inner_radius = 0.42
		ring_m.outer_radius = 0.52
		ring.mesh = ring_m
		ring.material_override = _make_mat(Color("#e8c052"), 0.22, 0.72, Color("#d4a438"), 0.65)
		ring.position = Vector3(0.0, 0.24, 0.0)
		ring.visible = false
		root.add_child(ring)
		tile_target_rings[i] = ring

		# Sculpted 3D GLB Diorama Props on signature tiles!
		if i == 10 and _scn_palm != null:
			var palm := _scn_palm.instantiate()
			palm.position = Vector3(-0.56, 0.162, 0.52)
			palm.scale = Vector3.ONE * 1.15
			root.add_child(palm)
		elif i == 30 and _scn_rocket != null:
			var rocket := _scn_rocket.instantiate()
			rocket.position = Vector3(0.56, 0.162, -0.52)
			rocket.scale = Vector3.ONE * 1.05
			root.add_child(rocket)
		elif i == 39 and _scn_namsan != null:
			var tower := _scn_namsan.instantiate()
			tower.position = Vector3(-0.66, 0.162, 0.0)
			tower.scale = Vector3.ONE * 0.96
			root.add_child(tower)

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

		# Sculpted lathe-turned ceramic/wood board-game figurine body!
		var body_mat := _make_mat(col, 0.24, 0.06)
		if _scn_pawn != null:
			var pbase := _scn_pawn.instantiate()
			_override_first_surface(pbase, body_mat)
			root.add_child(pbase)
		else:
			var body := MeshInstance3D.new()
			var body_m := CapsuleMesh.new()
			body_m.radius = 0.18
			body_m.height = 0.54
			body.mesh = body_m
			body.material_override = body_mat
			body.position = Vector3(0.0, 0.36, 0.0)
			root.add_child(body)

		# Smooth glossy ceramic sculpted head
		var head := MeshInstance3D.new()
		var head_m := SphereMesh.new()
		head_m.radius = 0.205
		head_m.radial_segments = 24
		head_m.rings = 16
		head.mesh = head_m
		var head_col := Color("#f8f6f0") if cid == "popo" else col.lightened(0.22)
		head.material_override = _make_mat(head_col, 0.26, 0.03)
		head.position = Vector3(0.0, 0.78, 0.0)
		root.add_child(head)

		_add_animal_features(root, cid, col, dark_col)

		# Brushed-brass active player halo/crown above active pawn
		var crown := Node3D.new()
		crown.position = Vector3(0.0, 1.24, 0.0)
		var c_mesh := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.10
		torus.outer_radius = 0.145
		c_mesh.mesh = torus
		c_mesh.material_override = _make_mat(Color("#e8c45e"), 0.22, 0.82, Color("#d9a93c"), 0.55)
		crown.add_child(c_mesh)
		crown.visible = false
		root.add_child(crown)
		pawn_crowns.append(crown)

		add_child(root)
		pawn_nodes.append(root)

func _override_first_surface(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mi.set_surface_override_material(0, mat)
	for child in node.get_children():
		_override_first_surface(child, mat)

func _add_animal_features(root: Node3D, cid: String, col: Color, dark_col: Color) -> void:
	var eye_mat := _make_mat(Color("#19232e"), 0.12, 0.15)
	var cheek_mat := _make_mat(Color("#e88c9a"), 0.45, 0.0)
	var nose_mat := _make_mat(Color("#c98834") if cid == "leo" else Color("#24303e"), 0.28, 0.05)
	for sx in [-0.072, 0.072]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.030
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(sx, 0.81, 0.182)
		root.add_child(eye)
		var cheek := MeshInstance3D.new()
		var chm := SphereMesh.new()
		chm.radius = 0.026
		cheek.mesh = chm
		cheek.material_override = cheek_mat
		cheek.position = Vector3(sx * 1.45, 0.75, 0.162)
		root.add_child(cheek)
	var nose := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.025
	nose.mesh = nm
	nose.material_override = nose_mat
	nose.position = Vector3(0.0, 0.77, 0.20)
	root.add_child(nose)

	var ear_mat := _make_mat(Color("#24303e") if cid == "popo" else dark_col, 0.30, 0.04)
	if cid == "ruby":
		for sx in [-0.085, 0.085]:
			var ear := MeshInstance3D.new()
			var em := CapsuleMesh.new()
			em.radius = 0.05
			em.height = 0.29
			ear.mesh = em
			ear.material_override = _make_mat(col.lightened(0.32), 0.28, 0.02)
			ear.position = Vector3(sx, 1.03, 0.0)
			ear.rotation_degrees.z = -10.0 if sx > 0 else 10.0
			root.add_child(ear)
	elif cid == "leo":
		var mane := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.175
		tm.outer_radius = 0.26
		mane.mesh = tm
		mane.material_override = _make_mat(Color("#d4933a"), 0.42, 0.04)
		mane.position = Vector3(0.0, 0.78, 0.0)
		mane.rotation_degrees.x = 90.0
		root.add_child(mane)
	elif cid == "dino":
		for i in range(3):
			var sp := MeshInstance3D.new()
			var sm := PrismMesh.new()
			sm.size = Vector3(0.075, 0.13, 0.095)
			sp.mesh = sm
			sp.material_override = _make_mat(Color("#e6c456"), 0.34, 0.08)
			sp.position = Vector3(0.0, 0.98 - i * 0.05, -0.05 - i * 0.08)
			root.add_child(sp)
	else:
		for sx in [-0.135, 0.135]:
			var ear := MeshInstance3D.new()
			if cid == "coco" or cid == "momo":
				var pm := PrismMesh.new()
				pm.size = Vector3(0.11, 0.15, 0.095)
				ear.mesh = pm
			else:
				var sm := SphereMesh.new()
				sm.radius = 0.072
				ear.mesh = sm
			ear.material_override = ear_mat
			ear.position = Vector3(sx, 0.95, 0.0)
			root.add_child(ear)

func _create_3d_building(kind: String) -> Node3D:
	var scn: PackedScene = _scn_villa if kind == "villa" else (_scn_tower if kind == "building" else _scn_hotel)
	if scn != null:
		var inst := scn.instantiate()
		inst.scale = Vector3.ONE * 1.05
		return inst
	var fallback := Node3D.new()
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.28, 0.38, 0.28)
	m.mesh = b
	fallback.add_child(m)
	return fallback

func sync_board_state(engine: GameEngine, animate_tile: int = -1) -> void:
	var tiles := BoardData.get_tiles()
	var s := engine.state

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
			tile_owner_rims[i].material_override = _make_mat(o_col, 0.34, 0.16)
			tile_flag_nodes[i].visible = true
			var pen: MeshInstance3D = tile_flag_nodes[i].get_node("Pennant")
			pen.material_override = _make_mat(o_col, 0.34, 0.10)
			tile_owner_badges[i].visible = true
			var bbg: MeshInstance3D = tile_owner_badges[i].get_node("BadgeBg")
			bbg.material_override = _make_mat(o_col, 0.42, 0.05)
			tile_price_labels[i].text = "%d만" % engine.get_tile_toll(i)
			tile_price_labels[i].modulate = Color("#ffffff")
		else:
			tile_owner_rims[i].visible = false
			tile_flag_nodes[i].visible = false
			tile_owner_badges[i].visible = false

		if t["type"] == "city" and tile_building_levels[i] != lvl:
			var old_lvl := tile_building_levels[i]
			tile_building_levels[i] = lvl
			var broot := tile_building_roots[i]
			for c in broot.get_children():
				c.queue_free()
			var specs: Array = []
			if lvl >= 1:
				specs.append(["villa", Vector3(-0.33, 0.0, 0.0)])
			if lvl >= 2:
				specs.append(["building", Vector3(0.0, 0.0, 0.0)])
			if lvl >= 3:
				specs.append(["hotel", Vector3(0.35, 0.0, 0.0)])
			for idx_b in range(specs.size()):
				var bnode := _create_3d_building(specs[idx_b][0])
				var target_pos: Vector3 = specs[idx_b][1]
				broot.add_child(bnode)
				if i == animate_tile and (idx_b + 1) > old_lvl:
					bnode.position = target_pos + Vector3(0.0, 2.8, 0.0)
					var tw := create_tween()
					tw.tween_property(bnode, "position", target_pos, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
					tw.parallel().tween_property(bnode, "scale", Vector3(1.22, 0.80, 1.22), 0.14).set_delay(0.16)
					tw.tween_property(bnode, "scale", Vector3.ONE * 1.05, 0.14).set_trans(Tween.TRANS_BACK)
				else:
					bnode.position = target_pos

	sync_pawns_instant(engine)

func _rebuild_welfare_coins(welfare_fund: int) -> void:
	for c in welfare_coins_root.get_children():
		c.queue_free()
	var coin_count := mini(12, welfare_fund / 15)
	var coin_mat := _make_mat(Color("#e2b94e"), 0.24, 0.84)
	for i in range(coin_count):
		var cm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.20
		cyl.bottom_radius = 0.20
		cyl.height = 0.055
		cyl.radial_segments = 24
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
	var mid_pos := start_pos.lerp(end_pos, 0.5) + Vector3(0.0, 0.82, 0.0)
	var tw := create_tween()
	tw.tween_property(pn, "position", mid_pos, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pn, "scale", Vector3(0.90, 1.15, 0.90), duration * 0.5)
	tw.tween_property(pn, "position", end_pos, duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(pn, "scale", Vector3(1.14, 0.86, 1.14), duration * 0.30)
	tw.tween_property(pn, "scale", Vector3.ONE, duration * 0.22)
	await tw.finished

func animate_pawn_rocket(engine: GameEngine, player_id: int, to_tile: int) -> void:
	if player_id >= pawn_nodes.size():
		return
	var pn := pawn_nodes[player_id]
	var start_pos := pn.position
	var end_pos := get_pawn_slot_world_pos(engine, player_id, to_tile)
	var peak := start_pos.lerp(end_pos, 0.5) + Vector3(0.0, 4.4, 0.0)
	var tw := create_tween()
	tw.tween_property(pn, "position", peak, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pn, "rotation_degrees:y", pn.rotation_degrees.y + 360.0, 0.68)
	tw.tween_property(pn, "position", end_pos, 0.36).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished

func bump_key_deck() -> void:
	if not is_instance_valid(key_deck_root):
		return
	var tw := create_tween()
	tw.tween_property(key_deck_root, "scale", Vector3(1.15, 1.20, 1.15), 0.14).set_trans(Tween.TRANS_BACK)
	tw.tween_property(key_deck_root, "scale", Vector3.ONE, 0.18)
