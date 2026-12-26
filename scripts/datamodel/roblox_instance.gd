extends RefCounted
class_name RobloxInstance

signal child_added(child: RobloxInstance)
signal child_removed(child: RobloxInstance)
signal parent_changed(new_parent: RobloxInstance)

const CLASS_ANCESTORS := {
	"Part": ["FormFactorPart", "BasePart", "PVInstance", "Instance"],
	"WedgePart": ["FormFactorPart", "BasePart", "PVInstance", "Instance"],
	"CornerWedgePart": ["BasePart", "PVInstance", "Instance"],
	"MeshPart": ["TriangleMeshPart", "BasePart", "PVInstance", "Instance"],
	"UnionOperation": ["PartOperation", "TriangleMeshPart", "BasePart", "PVInstance", "Instance"],
	"NegateOperation": ["PartOperation", "TriangleMeshPart", "BasePart", "PVInstance", "Instance"],
	"PartOperation": ["TriangleMeshPart", "BasePart", "PVInstance", "Instance"],
	"BasePart": ["PVInstance", "Instance"],
	"Model": ["PVInstance", "Instance"],
	"Folder": ["Instance"],
	"Workspace": ["WorldRoot", "Model", "PVInstance", "Instance"],
	"Script": ["LuaSourceContainer", "BaseScript", "Instance"],
	"LocalScript": ["LuaSourceContainer", "BaseScript", "Instance"],
	"ModuleScript": ["LuaSourceContainer", "Instance"]
}

var roblox_class_name: String
var instance_name: String
var properties: Dictionary = {}
var attributes: Dictionary = {}

var _parent: RobloxInstance = null
var _children: Array[RobloxInstance] = []
var _is_destroyed: bool = false


func _init(class_name_value: String = "Instance", name_value: String = "Instance") -> void:
	roblox_class_name = class_name_value
	instance_name = name_value


func get_parent_instance() -> RobloxInstance:
	return _parent


func set_parent(new_parent: RobloxInstance) -> bool:
	if _is_destroyed:
		return false
	if new_parent == self:
		return false
	if new_parent != null and _is_ancestor_of(new_parent):
		return false
	if _parent == new_parent:
		return true

	if _parent != null:
		_parent._remove_child_reference(self)

	_parent = new_parent

	if _parent != null:
		_parent._add_child_reference(self)

	parent_changed.emit(_parent)
	return true


func add_child_instance(child: RobloxInstance) -> bool:
	if child == null:
		return false
	return child.set_parent(self)


func remove_child_instance(child: RobloxInstance) -> bool:
	if child == null or child._parent != self:
		return false
	return child.set_parent(null)


func get_children() -> Array[RobloxInstance]:
	return _children.duplicate()


func get_descendants() -> Array[RobloxInstance]:
	var result: Array[RobloxInstance] = []
	for child in _children:
		result.append(child)
		result.append_array(child.get_descendants())
	return result


func find_first_child(child_name: String, recursive: bool = false) -> RobloxInstance:
	for child in _children:
		if child.instance_name == child_name:
			return child

	if recursive:
		for child in _children:
			var found := child.find_first_child(child_name, true)
			if found != null:
				return found

	return null


func is_a(target_class_name: String) -> bool:
	if roblox_class_name == target_class_name:
		return true
	var ancestors: Array = CLASS_ANCESTORS.get(roblox_class_name, ["Instance"])
	return target_class_name in ancestors or target_class_name == "Instance"


func get_full_name() -> String:
	var names: Array[String] = [instance_name]
	var current := _parent
	while current != null:
		names.push_front(current.instance_name)
		current = current._parent
	return ".".join(names)


func set_property(property_name: String, value: Variant) -> bool:
	if _is_destroyed:
		return false
	properties[property_name] = value
	return true


func get_property(property_name: String, default_value: Variant = null) -> Variant:
	return properties.get(property_name, default_value)


func set_attribute(attribute_name: String, value: Variant) -> bool:
	if _is_destroyed:
		return false
	attributes[attribute_name] = value
	return true


func get_attribute(attribute_name: String, default_value: Variant = null) -> Variant:
	return attributes.get(attribute_name, default_value)


func get_attributes() -> Dictionary:
	return attributes.duplicate(true)


func is_destroyed() -> bool:
	return _is_destroyed


func destroy() -> void:
	if _is_destroyed:
		return

	for child in _children.duplicate():
		child.destroy()

	set_parent(null)
	_is_destroyed = true


func _add_child_reference(child: RobloxInstance) -> void:
	if not _children.has(child):
		_children.append(child)
		child_added.emit(child)


func _remove_child_reference(child: RobloxInstance) -> void:
	var index := _children.find(child)
	if index >= 0:
		_children.remove_at(index)
		child_removed.emit(child)


func _is_ancestor_of(candidate: RobloxInstance) -> bool:
	var current := candidate
	while current != null:
		if current == self:
			return true
		current = current._parent
	return false
