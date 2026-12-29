extends SceneTree

const RobloxInstance = preload("res://scripts/datamodel/roblox_instance.gd")
const RobloxDataModel = preload("res://scripts/datamodel/roblox_data_model.gd")
const RobloxAttachment = preload("res://scripts/datamodel/roblox_attachment.gd")
const RobloxWeld = preload("res://scripts/datamodel/roblox_weld.gd")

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
	assert(part.is_a("BasePart") and part.is_a("Instance"))
	assert(not root.set_parent(nested))
	part.set_property("Transparency", 0.5)
	part.set_attribute("ImportedFromRBXM", true)
	assert(is_equal_approx(part.get_property("Transparency"), 0.5))
	assert(part.get_attribute("ImportedFromRBXM") == true)

	var data_model := RobloxDataModel.new()
	var workspace = data_model.get_service("Workspace")
	assert(workspace != null and data_model.get_service("Workspace") == workspace)
	assert(data_model.get_service("NotARealService") == null)

	var moving_part = data_model.create_instance("Part", "MovingPart")
	var attachment := data_model.create_instance("Attachment", "Socket") as RobloxAttachment
	assert(attachment != null and attachment.is_a("Attachment"))
	assert(workspace.add_child_instance(moving_part))
	assert(moving_part.add_child_instance(attachment))
	assert(attachment.set_property("CFrame", Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))))
	assert(attachment.get_property("Position") == Vector3(1, 2, 3))
	assert(attachment.get_property("WorldPosition") == Vector3(1, 2, 3))
	moving_part.set_property("CFrame", Transform3D(Basis.IDENTITY, Vector3(10, 0, 0)))
	assert(attachment.get_property("WorldPosition") == Vector3(11, 2, 3))
	assert(attachment.set_property("WorldPosition", Vector3(15, 2, 3)))
	assert(attachment.get_property("Position") == Vector3(5, 2, 3))

	var nested_attachment := data_model.create_instance("Attachment", "NestedSocket") as RobloxAttachment
	assert(attachment.add_child_instance(nested_attachment))
	nested_attachment.set_property("Position", Vector3(0, 0, 2))
	assert(nested_attachment.get_property("WorldPosition") == Vector3(15, 2, 5))
	attachment.set_property("Axis", Vector3(0, 1, 0))
	var axis: Vector3 = attachment.get_property("Axis")
	var secondary_axis: Vector3 = attachment.get_property("SecondaryAxis")
	assert(is_equal_approx(axis.length(), 1.0))
	assert(is_equal_approx(secondary_axis.length(), 1.0))
	assert(is_zero_approx(axis.dot(secondary_axis)))

	var weld := data_model.create_instance("Weld", "Joint") as RobloxWeld
	assert(weld != null and weld.is_a("JointInstance"))
	assert(weld.set_property("Part0", moving_part) and weld.set_property("Part1", part))
	assert(weld.set_property("C0", Transform3D.IDENTITY))
	assert(weld.set_property("C1", Transform3D(Basis.IDENTITY, Vector3(0, 2, 0))))
	assert(weld.is_ready_for_physics())
	assert(not weld.get_property("Active"))
	assert(not weld.set_property("Active", true))

	var bone := data_model.create_instance("Bone", "RigBone") as RobloxAttachment
	assert(bone != null and bone.roblox_class_name == "Bone" and bone.is_a("Attachment"))
	var weld_constraint := data_model.create_instance("WeldConstraint", "FixedJoint") as RobloxWeld
	assert(weld_constraint != null and weld_constraint.is_a("Constraint"))
	assert(weld_constraint.set_property("Part0", moving_part))
	assert(weld_constraint.set_property("Part1", part))
	assert(weld_constraint.get_property("Enabled") == true)
	assert(not weld_constraint.get_property("Active"))
	assert(not weld_constraint.set_property("C0", Transform3D.IDENTITY))
	assert(weld_constraint.set_property("Enabled", false))
	assert(not weld_constraint.is_ready_for_physics())

	print("DataModel smoke test passed.")
	quit()
