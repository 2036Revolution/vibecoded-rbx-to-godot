extends "res://scripts/datamodel/roblox_instance.gd"
class_name RobloxAttachment

# DataModel-side Attachment implementation. Transform3D is the internal
# representation; coordinate conversion belongs at the Godot adapter boundary.
var _local_cframe: Transform3D = Transform3D.IDENTITY
var _visible := false

func _init(class_name_value: String = "Attachment", name_value: String = "Attachment") -> void:
	super(class_name_value, name_value)

func set_property(property_name: String, value: Variant) -> bool:
	if is_destroyed():
		return false
	match property_name:
		"CFrame":
			if not (value is Transform3D): return false
			_local_cframe = Transform3D(value.basis.orthonormalized(), value.origin)
			return true
		"Position":
			if not (value is Vector3): return false
			_local_cframe.origin = value
			return true
		"Orientation":
			if not (value is Vector3): return false
			_local_cframe.basis = Basis.from_euler(value, EULER_ORDER_ZXY).orthonormalized()
			return true
		"Rotation":
			if not (value is Vector3): return false
			_local_cframe.basis = Basis.from_euler(value, EULER_ORDER_ZYX).orthonormalized()
			return true
		"WorldRotation":
			return false
		"Axis":
			if not (value is Vector3) or value.is_zero_approx(): return false
			var secondary: Vector3 = get_property("SecondaryAxis")
			_set_local_axes(value.normalized(), secondary)
			return true
		"SecondaryAxis":
			if not (value is Vector3) or value.is_zero_approx(): return false
			var axis: Vector3 = get_property("Axis")
			_set_local_axes(axis, value.normalized())
			return true
		"WorldCFrame":
			if not (value is Transform3D): return false
			return set_world_cframe(value)
		"WorldPosition":
			if not (value is Vector3): return false
			var world := get_world_cframe()
			world.origin = value
			return set_world_cframe(world)
		"WorldOrientation":
			if not (value is Vector3): return false
			var world := get_world_cframe()
			world.basis = Basis.from_euler(value, EULER_ORDER_ZXY).orthonormalized()
			return set_world_cframe(world)
		"WorldAxis":
			if not (value is Vector3) or value.is_zero_approx(): return false
			var world := get_world_cframe()
			var x_axis: Vector3 = value.normalized()
			var y_axis: Vector3 = world.basis.y.normalized()
			y_axis = (y_axis - x_axis * y_axis.dot(x_axis)).normalized()
			if y_axis.is_zero_approx(): y_axis = _perpendicular_to(x_axis)
			world.basis = _basis_from_xy(x_axis, y_axis)
			return set_world_cframe(world)
		"WorldSecondaryAxis":
			if not (value is Vector3) or value.is_zero_approx(): return false
			var world := get_world_cframe()
			var y_axis: Vector3 = value.normalized()
			var x_axis: Vector3 = world.basis.x.normalized()
			x_axis = (x_axis - y_axis * x_axis.dot(y_axis)).normalized()
			if x_axis.is_zero_approx(): x_axis = _perpendicular_to(y_axis)
			world.basis = _basis_from_xy(x_axis, y_axis)
			return set_world_cframe(world)
		"Visible":
			if typeof(value) != TYPE_BOOL: return false
			_visible = value
			return true
		_:
			return super.set_property(property_name, value)

func get_property(property_name: String, default_value: Variant = null) -> Variant:
	match property_name:
		"CFrame": return _local_cframe
		"Position": return _local_cframe.origin
		"Orientation": return _local_cframe.basis.get_euler(EULER_ORDER_ZXY)
		"Rotation": return _local_cframe.basis.get_euler(EULER_ORDER_ZYX)
		"Axis": return _local_cframe.basis.x.normalized()
		"SecondaryAxis": return _local_cframe.basis.y.normalized()
		"WorldCFrame": return get_world_cframe()
		"WorldPosition": return get_world_cframe().origin
		"WorldOrientation": return get_world_cframe().basis.get_euler(EULER_ORDER_ZXY)
		"WorldRotation": return get_world_cframe().basis.get_euler(EULER_ORDER_ZYX)
		"WorldAxis": return get_world_cframe().basis.x.normalized()
		"WorldSecondaryAxis": return get_world_cframe().basis.y.normalized()
		"Visible": return _visible
		_: return super.get_property(property_name, default_value)

func get_world_cframe() -> Transform3D:
	var parent_instance := get_parent_instance()
	if parent_instance == null:
		return _local_cframe
	return _get_parent_world_cframe(parent_instance) * _local_cframe

func set_world_cframe(world_frame: Transform3D) -> bool:
	var parent_instance := get_parent_instance()
	if parent_instance == null:
		_local_cframe = Transform3D(world_frame.basis.orthonormalized(), world_frame.origin)
	else:
		var local_frame := _get_parent_world_cframe(parent_instance).affine_inverse() * world_frame
		_local_cframe = Transform3D(local_frame.basis.orthonormalized(), local_frame.origin)
	return true

func _get_parent_world_cframe(parent_instance: RobloxInstance) -> Transform3D:
	if parent_instance.has_method("get_world_cframe"):
		return parent_instance.call("get_world_cframe")
	if parent_instance.is_a("PVInstance") or parent_instance.is_a("Bone"):
		var candidate: Variant = parent_instance.get_property("CFrame", Transform3D.IDENTITY)
		if candidate is Transform3D:
			return candidate
	return Transform3D.IDENTITY

func _set_local_axes(x_axis: Vector3, y_axis: Vector3) -> void:
	var x := x_axis.normalized()
	var y := (y_axis - x * y_axis.dot(x)).normalized()
	if y.is_zero_approx(): y = _perpendicular_to(x)
	_local_cframe.basis = _basis_from_xy(x, y)

func _basis_from_xy(x_axis: Vector3, y_axis: Vector3) -> Basis:
	var x := x_axis.normalized()
	var y := (y_axis - x * y_axis.dot(x)).normalized()
	var z := x.cross(y).normalized()
	y = z.cross(x).normalized()
	return Basis(x, y, z).orthonormalized()

func _perpendicular_to(axis: Vector3) -> Vector3:
	var candidate := Vector3.UP
	if absf(axis.dot(candidate)) > 0.98:
		candidate = Vector3.RIGHT
	return (candidate - axis * candidate.dot(axis)).normalized()
