# Instance.new()

## Quick guide

Creates a Roblox Instance by class name. The compatibility runtime must create a Roblox DataModel object, not simply return a Godot Node.

```lua
local part = Instance.new("Part")
part.Name = "Example"
part.Parent = workspace
```

**Godot backend concept:** call the runtime's DataModel class factory, initialize Roblox defaults and class identity, then attach a Node3D/Node/resource adapter when the class needs a scene representation. This is not a direct GDScript translation.

## Full guide

**Signature:** `Instance.new(className: string, parent: Instance?): Instance`

**Parameters**
- `className`: exact Roblox class name. Validate against the compatibility class registry.
- `parent`: optional Roblox Instance parent. Parenting must follow DataModel lifecycle rules.

**Return:** A new Roblox-compatible Instance.

**Required behavior**
- Preserve class name, inheritance, default properties, identity and reference stability.
- Reject unknown/non-creatable classes with useful Roblox-like errors.
- Apply parent changes through the DataModel, not by exposing Godot Node ownership.
- Create backend nodes/resources only where needed.
- Ensure destruction, cloning, signals and script references operate on the DataModel object.
- Do not run scripts or load external assets merely because an Instance was created.

**Godot backend APIs:** Object/Node construction and Node.add_child may be used internally, but neither is equivalent to Instance.new.

**Status:** Planned until class creation, defaults, parenting, identity and destruction tests pass.

**Related:** Instance:Destroy(), Instance:Clone(), Instance.Parent, Instance:IsA().

**Official reference:** https://create.roblox.com/docs/reference/engine/classes/Instance
