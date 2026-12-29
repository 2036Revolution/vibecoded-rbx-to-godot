extends RefCounted
class_name RobloxDataModel

const RobloxInstance = preload("res://scripts/datamodel/roblox_instance.gd")
const RobloxAttachment = preload("res://scripts/datamodel/roblox_attachment.gd")
const RobloxWeld = preload("res://scripts/datamodel/roblox_weld.gd")

const INITIAL_SERVICES := ["Workspace", "Players", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPlayer", "RunService", "HttpService", "TweenService", "UserInputService", "CollectionService", "SoundService", "Teams"]

var root: RobloxInstance
var _services: Dictionary = {}

func _init() -> void:
	root = RobloxInstance.new("DataModel", "game")

func get_service(service_class_name: String) -> RobloxInstance:
	if _services.has(service_class_name): return _services[service_class_name]
	if service_class_name not in INITIAL_SERVICES: return null
	var service := RobloxInstance.new(service_class_name, service_class_name)
	if not root.add_child_instance(service): return null
	_services[service_class_name] = service
	return service

func create_instance(class_name_value: String, name_value: String = "") -> RobloxInstance:
	var instance_name := name_value if not name_value.is_empty() else class_name_value
	match class_name_value:
		"Attachment":
			return RobloxAttachment.new("Attachment", instance_name)
		"Bone":
			return RobloxAttachment.new("Bone", instance_name)
		"Weld", "WeldConstraint":
			return RobloxWeld.new(class_name_value, instance_name)
		_:
			return RobloxInstance.new(class_name_value, instance_name)

func find_service(service_class_name: String) -> RobloxInstance:
	return _services.get(service_class_name)

func get_services() -> Array[RobloxInstance]:
	var result: Array[RobloxInstance] = []
	for service in _services.values(): result.append(service)
	return result
