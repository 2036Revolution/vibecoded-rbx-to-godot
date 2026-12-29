extends "res://scripts/datamodel/roblox_instance.gd"
class_name RobloxWeld

# DataModel representation only. Active remains false until a solver-backed
# Godot physics adapter exists; this class does not simulate a rigid joint.
var _enabled := true

func _init(class_name_value: String = "Weld", name_value: String = "Weld") -> void:
	super(class_name_value, name_value)

func set_property(property_name: String, value: Variant) -> bool:
	if is_destroyed(): return false
	match property_name:
		"Part0", "Part1":
			if value != null and not (value is RobloxInstance): return false
			return super.set_property(property_name, value)
		"C0", "C1":
			if roblox_class_name != "Weld" or not (value is Transform3D): return false
			return super.set_property(property_name, value)
		"Enabled":
			if typeof(value) != TYPE_BOOL: return false
			_enabled = value
			return true
		"Active":
			return false
		_:
			return super.set_property(property_name, value)

func get_property(property_name: String, default_value: Variant = null) -> Variant:
	match property_name:
		"Enabled": return _enabled
		"Active": return false
		"C0", "C1":
			if roblox_class_name == "Weld":
				return super.get_property(property_name, Transform3D.IDENTITY)
			return default_value
		_: return super.get_property(property_name, default_value)

func is_ready_for_physics() -> bool:
	var part0: Variant = super.get_property("Part0")
	var part1: Variant = super.get_property("Part1")
	return _enabled and part0 is RobloxInstance and part1 is RobloxInstance and not part0.is_destroyed() and not part1.is_destroyed() and part0.is_a("BasePart") and part1.is_a("BasePart")
