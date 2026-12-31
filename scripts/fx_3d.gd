class_name Fx3D
extends Node3D

var font_jua: Font = null

func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/Jua-Regular.ttf"):
		font_jua = load("res://assets/fonts/Jua-Regular.ttf")

func spawn_build_dust(world_pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos + Vector3(0.0, 0.25, 0.0)
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 18
	p.lifetime = 0.55
	p.direction = Vector3(0, 1, 0)
	p.spread = 80.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0, -4.5, 0)
	var mesh := SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#fef3c7")
	mat.roughness = 0.8
	mesh.material = mat
	p.mesh = mesh
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func spawn_coin_burst(world_pos: Vector3, count: int = 20) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos + Vector3(0.0, 0.45, 0.0)
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = count
	p.lifetime = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 48.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 6.2
	p.gravity = Vector3(0, -9.8, 0)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = 0.12
	mesh.height = 0.035
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#facc15")
	mat.metallic = 0.75
	mat.roughness = 0.2
	mat.emission_enabled = true
	mat.emission = Color("#f59e0b")
	mat.emission_energy_multiplier = 0.5
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.4).timeout.connect(p.queue_free)

func spawn_confetti_burst(world_pos: Vector3, count: int = 42) -> void:
	var colors := [Color("#ef4444"), Color("#facc15"), Color("#22c55e"), Color("#3b82f6"), Color("#ec4899")]
	for col in colors:
		var p := CPUParticles3D.new()
		p.position = world_pos + Vector3(0.0, 0.8, 0.0)
		p.one_shot = true
		p.explosiveness = 0.9
		p.amount = maxi(6, count / colors.size())
		p.lifetime = 1.45
		p.direction = Vector3(0, 1, 0)
		p.spread = 65.0
		p.initial_velocity_min = 4.5
		p.initial_velocity_max = 8.2
		p.gravity = Vector3(0, -6.5, 0)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.16, 0.04, 0.1)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = 0.35
		mesh.material = mat
		p.mesh = mesh
		add_child(p)
		p.emitting = true
		get_tree().create_timer(1.8).timeout.connect(p.queue_free)

func spawn_cash_float(world_pos: Vector3, delta_amount: int) -> void:
	if delta_amount == 0:
		return
	var lbl := Label3D.new()
	lbl.text = ("+%d만 💰" % delta_amount) if delta_amount > 0 else ("%d만 💸" % delta_amount)
	lbl.font = font_jua
	lbl.font_size = 76
	lbl.pixel_size = 0.008
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.modulate = Color("#16a34a") if delta_amount > 0 else Color("#dc2626")
	lbl.outline_modulate = Color("#ffffff")
	lbl.outline_size = 14
	lbl.position = world_pos + Vector3(0.0, 1.0, 0.0)
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.85, 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.4).set_delay(0.65)
	tw.tween_callback(lbl.queue_free)
