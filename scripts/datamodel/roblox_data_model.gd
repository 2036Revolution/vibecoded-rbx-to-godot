extends RefCounted
class_name RobloxDataModel

const RobloxInstance = preload("res://scripts/datamodel/roblox_instance.gd")

const INITIAL_SERVICES := [
    "Workspace", "Players", "Lighting", "ReplicatedStorage",
    "ServerScriptService", "ServerStorage", "StarterGui", "StarterPlayer",
    "RunService", "HttpService", "TweenService", "UserInputService",
    "CollectionService", "SoundService", "Teams"
]

var root: RobloxInstance
var _services: Dictionary = {}

func _init() -> void:
    root = RobloxInstance.new("DataModel", "game")

func get_service(service_class_name: String) -> RobloxInstance:
    if _services.has(service_class_name):
        return _services[service_class_name]
    if service_class_name not in INITIAL_SERVICES:
        return null
    var service := RobloxInstance.new(service_class_name, service_class_name)
    if not root.add_child_instance(service):
        return null
    _services[service_class_name] = service
    return service

func find_service(service_class_name: String) -> RobloxInstance:
    return _services.get(service_class_name)

func get_services() -> Array[RobloxInstance]:
    var result: Array[RobloxInstance] = []
    for service in _services.values():
        result.append(service)
    return result

func GetService(service_class_name: String) -> RobloxInstance:
    return get_service(service_class_name)

func FindService(service_class_name: String) -> RobloxInstance:
    return find_service(service_class_name)

func GetServices() -> Array[RobloxInstance]:
    return get_services()

func get_game() -> RobloxInstance:
    return root

func get_workspace() -> RobloxInstance:
    return get_service("Workspace")

func CreateInstance(class_name: String, instance_name: String = "") -> RobloxInstance:
    var resolved_name := instance_name if not instance_name.is_empty() else class_name
    return RobloxInstance.new(class_name, resolved_name)
