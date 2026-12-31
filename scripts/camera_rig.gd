class_name CameraRig
extends Node3D

# 100% motion-sickness-free tabletop camera modes:
# STEADY_3D: gentle elevated tabletop angle, completely fixed during dice & pawn movement
# TOP_DOWN: classic flat overhead board view, zero perspective tilt
enum CamMode { STEADY_3D, TOP_DOWN }

var camera: Camera3D = null
var cam_mode: CamMode = CamMode.STEADY_3D

var _target_pos := Vector3(1.15, 17.6, 11.4)
var _target_look := Vector3(1.15, 0.0, 0.95)
var _current_look := Vector3(1.15, 0.0, 0.95)
var _zoom_offset := 0.0
var _touches: Dictionary = {}
var _prev_pinch_dist := 0.0

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 40.0
	camera.near = 0.2
	camera.far = 140.0
	add_child(camera)
	focus_overview()
	camera.position = _compute_desired_position()
	_current_look = _target_look
	camera.look_at(_current_look, Vector3.UP)

func _get_aspect() -> float:
	var vp := get_viewport()
	if vp == null:
		return 1.6
	var sz := vp.get_visible_rect().size
	if sz.y <= 1.0:
		return 1.6
	return sz.x / sz.y

func is_portrait() -> bool:
	return _get_aspect() < 0.98

func _process(delta: float) -> void:
	if camera == null:
		return
	var desired := _compute_desired_position()
	# Gentle, critically damped transition ONLY when user switches mode or pinches zoom
	camera.position = camera.position.lerp(desired, clampf(delta * 4.5, 0.0, 1.0))
	_current_look = _current_look.lerp(_target_look, clampf(delta * 4.5, 0.0, 1.0))
	camera.look_at(_current_look, Vector3.UP)

func _compute_desired_position() -> Vector3:
	var aspect := _get_aspect()
	var portrait_scale := 1.0
	if aspect < 1.08:
		portrait_scale = clampf(1.22 / maxf(0.42, aspect), 1.0, 2.45)

	if cam_mode == CamMode.TOP_DOWN:
		var top_x := 0.0 if is_portrait() else 1.25
		return Vector3(top_x, (21.2 * portrait_scale) + _zoom_offset, 1.15 * portrait_scale)

	var rel := _target_pos - _target_look
	var dist := maxf(10.5, rel.length() * portrait_scale + _zoom_offset)
	return _target_look + rel.normalized() * dist

func focus_overview() -> void:
	if is_portrait():
		_target_pos = Vector3(0.0, 17.8, 9.6)
		_target_look = Vector3(0.0, 0.0, 0.35)
	else:
		_target_pos = Vector3(1.15, 19.6, 12.2)
		_target_look = Vector3(1.15, 0.0, 1.15)

# Intentionally no-ops to prevent motion sickness during dice rolls and pawn hops
func focus_dice() -> void:
	pass

func focus_tile(_tile_pos: Vector3) -> void:
	pass

func toggle_mode() -> String:
	_zoom_offset = 0.0
	if cam_mode == CamMode.STEADY_3D:
		cam_mode = CamMode.TOP_DOWN
		focus_overview()
		return "탑뷰"
	else:
		cam_mode = CamMode.STEADY_3D
		focus_overview()
		return "고정"

func _unhandled_input(event: InputEvent) -> void:
	# Allow ONLY deliberate zoom (mouse wheel or two-finger pinch); disable accidental yaw spinning!
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_offset = clampf(_zoom_offset - 0.8, -4.0, 5.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_offset = clampf(_zoom_offset + 0.8, -4.0, 5.0)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
			_prev_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 2:
			var pts := _touches.values()
			var d := (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _prev_pinch_dist > 0.0:
				_zoom_offset = clampf(_zoom_offset - (d - _prev_pinch_dist) * 0.02, -4.0, 5.0)
			_prev_pinch_dist = d

func raycast_hit(screen_pos: Vector2) -> Dictionary:
	if camera == null:
		return {}
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 75.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return {}
	var collider: Object = hit.get("collider")
	if collider == null:
		return {}
	if collider.has_meta("tile_index"):
		return {"tile": int(collider.get_meta("tile_index"))}
	if collider.has_meta("dice_tap"):
		return {"dice": true}
	return {}
