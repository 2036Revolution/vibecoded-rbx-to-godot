extends RefCounted
class_name RobloxInstance

signal child_added(child: RobloxInstance)
signal child_removed(child: RobloxInstance)
signal parent_changed(new_parent: RobloxInstance)

signal property_changed(property_name: String, new_value: Variant)
signal attribute_changed(attribute_name: String, new_value: Variant)
signal ancestry_changed()
signal destroying()


const CLASS_ANCESTORS := {
	"Part": ["BasePart", "PVInstance", "Instance"],
	"MeshPart": ["BasePart", "PVInstance", "Instance"],
	"UnionOperation": ["PartOperation", "BasePart", "PVInstance", "Instance"],
	"PartOperation": ["BasePart", "PVInstance", "Instance"],
	"BasePart": ["PVInstance", "Instance"],
	"Model": ["PVInstance", "Instance"],
	"Folder": ["Instance"],
	"Workspace": ["WorldRoot", "Model", "PVInstance", "Instance"],
	"Script": ["LuaSourceContainer", "BaseScript", "Instance"],
	"LocalScript": ["LuaSourceContainer", "BaseScript", "Instance"],
	"ModuleScript": ["LuaSourceContainer", "BaseScript", "Instance"]
}

var roblox_class_name: String
var instance_name: String
var properties: Dictionary = {}
var attributes: Dictionary = {}

var _parent: RobloxInstance = null
var _children: Array[RobloxInstance] = []
var _is_destroyed: bool = false
var _is_destroying: bool = false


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
	if new_parent != null and new_parent._is_descendant_of(self):
		return false
	if _parent == new_parent:
		return true

	if _parent != null:
		_parent._remove_child_reference(self)

	_parent = new_parent

	if _parent != null:
		_parent._add_child_reference(self)

	parent_changed.emit(_parent)
	ancestry_changed.emit()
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
	if properties.get(property_name) == value and properties.has(property_name):
		return true
	properties[property_name] = value
	property_changed.emit(property_name, value)
	return true


func get_property(property_name: String, default_value: Variant = null) -> Variant:
	return properties.get(property_name, default_value)


func set_attribute(attribute_name: String, value: Variant) -> bool:
	if _is_destroyed:
		return false
	if attributes.get(attribute_name) == value and attributes.has(attribute_name):
		return true
	attributes[attribute_name] = value
	attribute_changed.emit(attribute_name, value)
	return true


func get_attribute(attribute_name: String, default_value: Variant = null) -> Variant:
	return attributes.get(attribute_name, default_value)


func get_attributes() -> Dictionary:
	return attributes.duplicate(true)


func is_destroyed() -> bool:
	return _is_destroyed


func destroy() -> void:
	if _is_destroyed or _is_destroying:
		return
	_is_destroying = true
	destroying.emit()
	# Roblox destruction recursively destroys descendants and permanently
	# detaches the instance from its parent.
	for child in _children.duplicate():
		child.destroy()
	set_parent(null)
	_is_destroyed = true
	_is_destroying = false

# Roblox-compatible method names. These are the public API surface that the
# Luau bridge will expose; the snake_case methods remain useful internally.
func GetChildren() -> Array[RobloxInstance]:
	return get_children()

func GetDescendants() -> Array[RobloxInstance]:
	return get_descendants()

func FindFirstChild(child_name: String, recursive: bool = false) -> RobloxInstance:
	return find_first_child(child_name, recursive)

func FindFirstDescendant(child_name: String) -> RobloxInstance:
	for descendant in get_descendants():
		if descendant.instance_name == child_name:
			return descendant
	return null

func IsA(target_class_name: String) -> bool:
	return is_a(target_class_name)

func GetFullName() -> String:
	return get_full_name()

func IsDescendantOf(ancestor: RobloxInstance) -> bool:
	var current := _parent
	while current != null:
		if current == ancestor:
			return true
		current = current._parent
	return false

func GetAttribute(attribute_name: String) -> Variant:
	return get_attribute(attribute_name)

func SetAttribute(attribute_name: String, value: Variant) -> void:
	set_attribute(attribute_name, value)

func GetAttributes() -> Dictionary:
	return get_attributes()

func GetAttributeChangedSignal(attribute_name: String) -> Signal:
	return attribute_changed

func ClearAllChildren() -> void:
	for child in _children.duplicate():
		child.destroy()

func Clone() -> RobloxInstance:
	if _is_destroyed:
		return null
	var copy := RobloxInstance.new(roblox_class_name, instance_name)
	copy.properties = properties.duplicate(true)
	copy.attributes = attributes.duplicate(true)
	for child in _children:
		var child_copy := child.Clone()
		if child_copy != null:
			copy.add_child_instance(child_copy)
	return copy

func Destroy() -> void:
	destroy()

func FindFirstChildOfClass(target_class_name: String) -> RobloxInstance:
	for child in _children:
		if child.roblox_class_name == target_class_name:
			return child
	return null

func FindFirstChildWhichIsA(target_class_name: String, recursive: bool = false) -> RobloxInstance:
	for child in _children:
		if child.is_a(target_class_name):
			return child
	if recursive:
		for child in _children:
			var found := child.FindFirstChildWhichIsA(target_class_name, true)
			if found != null:
				return found
	return null

func FindFirstAncestor(ancestor_name: String) -> RobloxInstance:
	var current := _parent
	while current != null:
		if current.instance_name == ancestor_name:
			return current
		current = current._parent
	return null

func FindFirstAncestorOfClass(target_class_name: String) -> RobloxInstance:
	var current := _parent
	while current != null:
		if current.roblox_class_name == target_class_name:
			return current
		current = current._parent
	return null

func FindFirstAncestorWhichIsA(target_class_name: String) -> RobloxInstance:
	var current := _parent
	while current != null:
		if current.is_a(target_class_name):
			return current
		current = current._parent
	return null


func _add_child_reference(child: RobloxInstance) -> void:
	if not _children.has(child):
		_children.append(child)
		child_added.emit(child)


func _remove_child_reference(child: RobloxInstance) -> void:
	var index := _children.find(child)
	if index >= 0:
		_children.remove_at(index)
		child_removed.emit(child)


func _is_descendant_of(candidate: RobloxInstance) -> bool:
	var current := candidate
	while current != null:
		if current == self:
			return true
		current = current._parent
	return false
