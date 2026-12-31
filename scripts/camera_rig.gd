class_name CameraRig
extends Node3D

enum CamMode { DYNAMIC_3D, TOP_DOWN }

var camera: Camera3D = null
var cam_mode: CamMode = CamMode.DYNAMIC_3D

var _target_pos := Vector3(1.1, 16.4, 13.4)
var _target_look := Vector3(1.1, 0.0, 1.15)
var _current_look := Vector3(1.1, 0.0, 1.15)
var _zoom_offset := 0.0
var _yaw_offset := 0.0
var _dragging := false

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 44.0
	camera.near = 0.2
	camera.far = 120.0
	add_child(camera)
	camera.position = _target_pos
	camera.look_at(_current_look, Vector3.UP)

func _process(delta: float) -> void:
	if camera == null:
		return
	var desired := _compute_desired_position()
	camera.position = camera.position.lerp(desired, clampf(delta * 5.2, 0.0, 1.0))
	_current_look = _current_look.lerp(_target_look, clampf(delta * 6.0, 0.0, 1.0))
	camera.look_at(_current_look, Vector3.UP)

func _compute_desired_position() -> Vector3:
	if cam_mode == CamMode.TOP_DOWN:
		return Vector3(0.0, 19.8 + _zoom_offset, 2.2)
	var rel := _target_pos - _target_look
	rel = rel.rotated(Vector3.UP, _yaw_offset)
	var dist := maxf(8.5, rel.length() + _zoom_offset)
	return _target_look + rel.normalized() * dist

func focus_overview() -> void:
	_target_pos = Vector3(1.1, 16.4, 13.4)
	_target_look = Vector3(1.1, 0.0, 1.15)

func focus_dice() -> void:
	if cam_mode == CamMode.TOP_DOWN:
		return
	_target_pos = Vector3(0.0, 10.6, 8.6)
	_target_look = Vector3(0.0, 0.2, 0.25)

func focus_tile(tile_pos: Vector3) -> void:
	if cam_mode == CamMode.TOP_DOWN:
		return
	# Gently blend toward the active pawn while keeping board readable!
	var blended := tile_pos * 0.42
	_target_look = Vector3(blended.x, 0.2, blended.z)
	_target_pos = Vector3(blended.x * 0.75, 11.4, blended.z * 0.75 + 9.4)

func toggle_mode() -> String:
	if cam_mode == CamMode.DYNAMIC_3D:
		cam_mode = CamMode.TOP_DOWN
		_yaw_offset = 0.0
		return "2.5D 전체"
	else:
		cam_mode = CamMode.DYNAMIC_3D
		focus_overview()
		return "3D 시네마틱"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_offset = clampf(_zoom_offset - 0.9, -4.0, 5.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_offset = clampf(_zoom_offset + 0.9, -4.0, 5.0)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging and cam_mode == CamMode.DYNAMIC_3D:
		var mm := event as InputEventMouseMotion
		_yaw_offset = clampf(_yaw_offset - mm.relative.x * 0.006, -0.75, 0.75)

func raycast_tile(screen_pos: Vector2) -> int:
	if camera == null:
		return -1
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 60.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return -1
	var collider: Object = hit.get("collider")
	if collider != null and collider.has_meta("tile_index"):
		return int(collider.get_meta("tile_index"))
	return -1
