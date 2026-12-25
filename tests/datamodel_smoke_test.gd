extends SceneTree

const RobloxInstance = preload("res://scripts/datamodel/roblox_instance.gd")
const RobloxDataModel = preload("res://scripts/datamodel/roblox_data_model.gd")


func _initialize() -> void:
	var root := RobloxInstance.new("Folder", "Root")
	var part := RobloxInstance.new("Part", "Block")
	var nested := RobloxInstance.new("Folder", "Nested")

	assert(root.add_child_instance(part))
	assert(root.add_child_instance(nested))
	assert(nested.add_child_instance(RobloxInstance.new("Part", "NestedBlock")))
	assert(part.get_parent_instance() == root)
	assert(root.find_first_child("Block") == part)
	assert(root.find_first_child("NestedBlock", true) != null)
	assert(root.get_descendants().size() == 3)
	assert(part.is_a("BasePart"))
	assert(part.is_a("Instance"))
	assert(not root.set_parent(nested), "Parenting an ancestor below its descendant must fail")

	part.set_property("Transparency", 0.5)
	part.set_attribute("ImportedFromRBXM", true)
	assert(is_equal_approx(part.get_property("Transparency"), 0.5))
	assert(part.get_attribute("ImportedFromRBXM") == true)

	var data_model := RobloxDataModel.new()
	var workspace = data_model.get_service("Workspace")
	assert(workspace != null)
	assert(data_model.get_service("Workspace") == workspace)
	assert(data_model.get_service("NotARealService") == null)

	print("DataModel smoke test passed.")
	quit()
