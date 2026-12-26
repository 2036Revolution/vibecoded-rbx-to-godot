extends CharacterBody3D
## Walks like a Roblox character: WASD, Space, right mouse to look, wheel to zoom, F to fly. Starts on a SpawnLocation.

@export var walk_speed := 16.0
@export var jump_power := 50.0
@export var lowest := -500.0
@export var flying := false

var _turn := 0.0
var _tilt := -.35
var _zoom := 12.5
var _eye := Camera3D.new()
var _body := MeshInstance3D.new()

func _ready() -> void:
	var s := CollisionShape3D.new()
	s.shape = CapsuleShape3D.new()
	s.shape.radius = 1.0
	s.shape.height = 5.0
	add_child(s)
	_body.mesh = CapsuleMesh.new()
	_body.mesh.radius = 1.0
	_body.mesh.height = 5.0
	add_child(_body)
	_eye.far = 10000
	_eye.fov = 70
	_eye.top_level = true
	add_child(_eye)
	floor_max_angle = deg_to_rad(60)
	spawn()

func spawn() -> void:
	velocity = Vector3.ZERO
	var spots := get_tree().get_nodes_in_group("roblox_spawn")
	if spots.is_empty(): global_position = Vector3(0, 20, 30) if flying else Vector3(0, 100, 0)
	else:
		var n: Node3D = spots.pick_random()
		global_position = n.global_position + n.global_basis.y.normalized() * (n.get_meta("top", .5) + 3)
	reset_physics_interpolation()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_turn -= e.relative.x * .006
		_tilt = clampf(_tilt - e.relative.y * .006, -1.4, 1.4)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(_zoom * .87, .5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(_zoom * 1.15, 128)
	elif e is InputEventPanGesture: _zoom = clampf(_zoom * (1 + e.delta.y * .05), .5, 128)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F: flying = not flying

static func _key(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0

func _physics_process(dt: float) -> void:
	var way := Vector3(_key(KEY_D) - _key(KEY_A), 0, _key(KEY_S) - _key(KEY_W))
	if flying:
		global_position += (_eye.global_basis * way + Vector3.UP * (_key(KEY_E) - _key(KEY_Q))).limit_length() * walk_speed * 4 * dt
		return
	var go := (Basis(Vector3.UP, _turn) * way).limit_length() * walk_speed
	velocity = Vector3(go.x, velocity.y + get_gravity().y * dt, go.z)
	if is_on_floor() and _key(KEY_SPACE): velocity.y = jump_power
	move_and_slide()
	if global_position.y < lowest: spawn()

func _process(_dt: float) -> void:
	_body.visible = _zoom > 1 and not flying
	var b := Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, _tilt)
	var from := global_position + Vector3.UP * 1.5
	var to := from + b.z * (_zoom if not flying else 0.0)
	if not flying and _zoom > 1:          # no walls between you and the camera
		var q := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit: to = hit.position + (from - to).normalized() * .3
	_eye.global_transform = Transform3D(b, to)
