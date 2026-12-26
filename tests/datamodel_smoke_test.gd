extends SceneTree

const RobloxInstance = preload("res://scripts/datamodel/roblox_instance.gd")
const RobloxDataModel = preload("res://scripts/datamodel/roblox_data_model.gd")

var _failures := 0


# Not assert(): a failed assert stops the script before quit(), so a headless run hangs until CI times out.
func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAILED: " + message)


func _initialize() -> void:
	# Fail by default: a script error below then ends the run instead of hanging it.
	quit(1)

	var root := RobloxInstance.new("Folder", "Root")
	var part := RobloxInstance.new("Part", "Block")
	var nested := RobloxInstance.new("Folder", "Nested")
	var nested_part := RobloxInstance.new("Part", "NestedBlock")

	_check(root.add_child_instance(part), "add a Part to a Folder")
	_check(root.add_child_instance(nested), "add a Folder to a Folder")
	_check(nested.add_child_instance(nested_part), "add a nested Part")
	_check(part.get_parent_instance() == root, "parent is set")
	_check(root.find_first_child("Block") == part, "find a direct child")
	_check(root.find_first_child("NestedBlock", true) == nested_part, "find a nested child")
	_check(root.get_descendants().size() == 3, "count descendants")
	_check(part.is_a("BasePart"), "Part is a BasePart")
	_check(part.is_a("Instance"), "Part is an Instance")
	_check(not RobloxInstance.new("ModuleScript").is_a("BaseScript"), "ModuleScript is not a BaseScript")

	_check(not root.set_parent(root), "an Instance cannot be its own parent")
	_check(not root.set_parent(nested), "an ancestor cannot move below its child")
	_check(not root.set_parent(nested_part), "an ancestor cannot move below a deeper descendant")
	_check(root.get_parent_instance() == null, "a refused move changes nothing")
	_check(nested_part.set_parent(root), "a descendant can move up to a higher ancestor")
	_check(nested_part.get_full_name() == "Root.NestedBlock", "full name follows the move")
	_check(nested.get_children().is_empty(), "the old parent lets go of the child")

	part.set_property("Transparency", 0.5)
	part.set_attribute("ImportedFromRBXM", true)
	_check(is_equal_approx(part.get_property("Transparency"), 0.5), "property is stored")
	_check(part.get_attribute("ImportedFromRBXM") == true, "attribute is stored")

	var data_model := RobloxDataModel.new()
	var workspace = data_model.get_service("Workspace")
	_check(workspace != null, "Workspace exists")
	_check(data_model.get_service("Workspace") == workspace, "a service is created once")
	_check(data_model.get_service("NotARealService") == null, "an unknown service is refused")

	if _failures == 0:
		print("DataModel smoke test passed.")
		quit(0)
