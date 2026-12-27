extends SceneTree

const RobloxDataModel = preload("res://scripts/datamodel/roblox_data_model.gd")

func _initialize() -> void:
    if not ClassDB.class_exists("LuauRuntime"):
        push_error("LuauRuntime GDExtension class was not registered.")
        quit(1)
        return
    var runtime = ClassDB.instantiate("LuauRuntime")
    var data_model = RobloxDataModel.new()
    runtime.set_data_model(data_model)
    var result: Dictionary = runtime.execute("""
local workspace_service = game:GetService("Workspace")
assert(workspace_service == workspace)
local folder = Instance.new("Folder")
folder.Name = "LuauCreated"
folder.Parent = workspace
local part = Instance.new("Part")
part.Name = "BridgePart"
part.Parent = folder
assert(part.Parent == folder)
assert(part.Name == "BridgePart")
assert(part:IsA("BasePart"))
assert(#folder:GetChildren() == 1)
assert(folder:GetChildren()[1] == part)
print("bridge", folder:GetFullName(), part.ClassName)
""", "smoke_object_bridge")
    if not result.get("ok", false):
        push_error("Luau object bridge failed: " + str(result.get("error", "")))
        quit(1)
        return
    if not str(result.get("output", "")).contains("bridge"):
        push_error("Luau object bridge did not capture output.")
        quit(1)
        return
    var workspace = data_model.get_workspace()
    var folder = workspace.find_first_child("LuauCreated")
    if folder == null or folder.find_first_child("BridgePart") == null:
        push_error("Luau changes were not reflected in the Godot DataModel.")
        quit(1)
        return
    print("Luau Roblox object bridge smoke test passed.")
    quit(0)
