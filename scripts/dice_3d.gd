class_name Dice3D
extends Node3D

signal dice_bounced

const DIE_SIZE := 0.82
# Local face normal -> face value (opposite faces sum to 7!)
const FACE_MAP := [
	[Vector3.UP, 1],
	[Vector3.DOWN, 6],
	[Vector3.BACK, 2],
	[Vector3.FORWARD, 5],
	[Vector3.RIGHT, 3],
	[Vector3.LEFT, 4],
]

var dice_bodies: Array[RigidBody3D] = []
var _rng := RandomNumberGenerator.new()
var _last_clack_msec := 0

func _ready() -> void:
	_rng.randomize()
	for i in range(2):
		var body := _create_die_body(i)
		add_child(body)
		dice_bodies.append(body)
	park_dice_display(1, 1)

func _create_die_body(idx: int) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.name = "Die_%d" % idx
	rb.mass = 1.2
	rb.gravity_scale = 2.6
	rb.linear_damp = 0.45
	rb.angular_damp = 0.55
	rb.contact_monitor = true
	rb.max_contacts_reported = 4
	rb.body_entered.connect(_on_die_contact)

	var pmat := PhysicsMaterial.new()
	pmat.bounce = 0.38
	pmat.friction = 0.6
	rb.physics_material_override = pmat

	var col := CollisionShape3D.new()
	var cshape := BoxShape3D.new()
	cshape.size = Vector3.ONE * DIE_SIZE
	col.shape = cshape
	rb.add_child(col)

	# Matte resin ivory cube body
	var cube := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3.ONE * DIE_SIZE
	cube.mesh = bmesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#f8f5ec")
	mat.roughness = 0.34
	mat.metallic = 0.02
	cube.material_override = mat
	rb.add_child(cube)

	# Tactile matte charcoal & muted crimson pips
	var pip_navy := StandardMaterial3D.new()
	pip_navy.albedo_color = Color("#243242")
	pip_navy.roughness = 0.42
	var pip_red := StandardMaterial3D.new()
	pip_red.albedo_color = Color("#c44b4b")
	pip_red.roughness = 0.38

	_add_face_pips(rb, Vector3.UP, Vector3.RIGHT, Vector3.BACK, 1, pip_red)
	_add_face_pips(rb, Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD, 6, pip_navy)
	_add_face_pips(rb, Vector3.BACK, Vector3.RIGHT, Vector3.DOWN, 2, pip_navy)
	_add_face_pips(rb, Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN, 5, pip_navy)
	_add_face_pips(rb, Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN, 3, pip_navy)
	_add_face_pips(rb, Vector3.LEFT, Vector3.BACK, Vector3.DOWN, 4, pip_navy)
	return rb

func _add_face_pips(parent: Node3D, normal: Vector3, u_axis: Vector3, v_axis: Vector3, value: int, mat: Material) -> void:
	var coords: Array = []
	var o := 0.22
	match value:
		1: coords = [[0, 0]]
		2: coords = [[-o, -o], [o, o]]
		3: coords = [[-o, -o], [0, 0], [o, o]]
		4: coords = [[-o, -o], [o, -o], [-o, o], [o, o]]
		5: coords = [[-o, -o], [o, -o], [0, 0], [-o, o], [o, o]]
		6: coords = [[-o, -o], [o, -o], [-o, 0], [o, 0], [-o, o], [o, o]]

	var radius := 0.105 if value == 1 else 0.072
	var half := DIE_SIZE * 0.5
	for c in coords:
		var pip := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 1.2
		pip.mesh = sm
		pip.material_override = mat
		pip.position = normal * (half - 0.015) + u_axis * float(c[0]) + v_axis * float(c[1])
		parent.add_child(pip)

func _on_die_contact(_other: Node) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_clack_msec > 90:
		_last_clack_msec = now
		dice_bounced.emit()

func park_dice_display(d1: int, d2: int) -> void:
	var vals := [d1, d2]
	var xs := [-0.72, 0.72]
	for i in range(2):
		var rb := dice_bodies[i]
		rb.freeze = true
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.position = Vector3(xs[i], DIE_SIZE * 0.5 + 0.06, 0.45)
		rb.rotation_degrees = _rotation_for_face(vals[i])

func _rotation_for_face(val: int) -> Vector3:
	match val:
		1: return Vector3(0, 0, 0)
		2: return Vector3(-90, 0, 0)
		3: return Vector3(0, 0, 90)
		4: return Vector3(0, 0, -90)
		5: return Vector3(90, 0, 0)
		_: return Vector3(180, 0, 0)

func read_top_value(rb: RigidBody3D) -> int:
	var best_dot := -2.0
	var best_val := 1
	var b := rb.global_transform.basis
	for item in FACE_MAP:
		var world_n: Vector3 = (b * (item[0] as Vector3)).normalized()
		var d := world_n.dot(Vector3.UP)
		if d > best_dot:
			best_dot = d
			best_val = int(item[1])
	return best_val

func throw_and_settle(speed_mult: float = 1.0) -> Array[int]:
	for i in range(2):
		var rb := dice_bodies[i]
		rb.freeze = false
		var start_x := (-1.1 if i == 0 else 1.1) + _rng.randf_range(-0.3, 0.3)
		var start_z := 1.8 + _rng.randf_range(-0.4, 0.4)
		rb.position = Vector3(start_x, 3.1 + i * 0.35, start_z)
		rb.rotation = Vector3(_rng.randf_range(0, TAU), _rng.randf_range(0, TAU), _rng.randf_range(0, TAU))
		rb.linear_velocity = Vector3(_rng.randf_range(-2.2, 2.2), -2.5, _rng.randf_range(-4.2, -1.6))
		rb.angular_velocity = Vector3(_rng.randf_range(-16, 16), _rng.randf_range(-16, 16), _rng.randf_range(-16, 16))

	var elapsed := 0.0
	var max_wait := 1.45 / maxf(1.0, speed_mult)
	var min_wait := 0.55 / maxf(1.0, speed_mult)
	var settled_frames := 0

	while elapsed < max_wait:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if elapsed < min_wait:
			continue
		var both_calm := true
		for rb in dice_bodies:
			if rb.linear_velocity.length() > 0.14 or rb.angular_velocity.length() > 0.28:
				both_calm = false
				break
		if both_calm:
			settled_frames += 1
			if settled_frames >= 6:
				break
		else:
			settled_frames = 0

	var v1 := read_top_value(dice_bodies[0])
	var v2 := read_top_value(dice_bodies[1])
	# Snap cleanly upright if slightly cocked on a wall
	for i in range(2):
		var rb := dice_bodies[i]
		rb.freeze = true
		var val := v1 if i == 0 else v2
		var target_pos := Vector3(clampf(rb.position.x, -3.2, 3.2), DIE_SIZE * 0.5 + 0.06, clampf(rb.position.z, -2.1, 2.6))
		var tw := create_tween()
		tw.tween_property(rb, "position", target_pos, 0.14).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(rb, "rotation_degrees", _rotation_for_face(val), 0.14).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.15).timeout
	return [v1, v2]
