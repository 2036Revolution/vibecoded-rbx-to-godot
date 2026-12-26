# Instance.Parent

**Class:** `Instance`  
**Member type:** Property  
**Type:** `Instance?`  
**Default:** `nil` for newly created Instances.

## Quick guide

**Use it when:** You want to put an object inside another object, move it, or temporarily remove it.

**Roblox Luau — add to Workspace:**
```lua
part.Parent = workspace
```

**Roblox Luau — temporarily remove:**
```lua
part.Parent = nil
```

**Godot 4 — add or remove a Node:**
```gdscript
get_tree().current_scene.add_child(part)
part.get_parent().remove_child(part)
```

**Remember:** Setting `Parent = nil` does not destroy the Roblox Instance. You can parent it again later. Godot scene-tree operations are only the native equivalent; the compatibility runtime must maintain Roblox hierarchy behavior.

## Full guide

## What it does

`Parent` identifies the Instance that contains an object in the DataModel hierarchy. Setting Parent changes the object's place in that hierarchy.

An Instance is a **child** of its immediate Parent. Its **descendants** include its children and all deeper nested objects. Its **ancestors** are the objects above it in the hierarchy.

New Instances created with `Instance.new()` initially have no Parent. They generally do not appear in the live experience until parented to an object in the DataModel.

## Parenting an Instance

```lua
local folder = Instance.new("Folder")
folder.Name = "RuntimeObjects"
folder.Parent = workspace

local part = Instance.new("Part")
part.Name = "ExamplePart"
part.Parent = folder
```

## Temporarily removing an Instance

Setting Parent to nil removes an object from the hierarchy without destroying it. It can be parented again later:

```lua
local part = workspace:FindFirstChild("ReusablePart")

if part then
    part.Parent = nil
    task.wait(1)
    part.Parent = workspace
end
```

This is different from calling `Destroy()`, which locks Parent and recursively destroys descendants.

## Replication note

Roblox documents that a server-created object does not replicate to clients until it is parented to a replicated object. When creating an object and setting several properties, Roblox recommends setting Parent last so clients do not observe a partially configured object.

## Roblox Luau vs. Godot GDScript

**Roblox Luau — parent an object:**

```lua
local part = Instance.new("Part")
part.Name = "ExamplePart"
part.Parent = workspace
```

**Godot 4 GDScript — add a Node to the scene tree:**

```gdscript
var part := Node3D.new()
part.name = "ExamplePart"
get_tree().current_scene.add_child(part)
```

**Roblox Luau — temporarily unparent:**

```lua
part.Parent = nil
```

**Godot 4 GDScript — remove without freeing:**

```gdscript
var old_parent := part.get_parent()
if old_parent:
    old_parent.remove_child(part)
```

| Roblox | Godot | Compatibility note |
|---|---|---|
| Set `Instance.Parent` | `Node.add_child()` / `Node.reparent()` | Godot scene-tree operations are not a complete DataModel implementation. |
| Set `Parent = nil` | `Node.remove_child()` | Removes the Node without freeing it. |
| Instance hierarchy | Scene tree | The project should maintain an authoritative Roblox-style Instance hierarchy and synchronize the scene tree through an adapter. |

The GDScript snippets illustrate native scene-tree operations. Scripts running in the Roblox compatibility environment should assign the Instance `Parent` property; the runtime should validate cycles and destroyed objects, update hierarchy signals, and keep networking/replication rules separate from local scene-tree parenting.

## Godot compatibility requirements

The Godot DataModel should treat Parent as a first-class hierarchy relationship, not merely expose the Godot Node's parent directly.

A compatible implementation should:

1. Maintain one authoritative Instance tree.
2. Keep Parent, child lists, descendant queries, and ancestor queries consistent after every reparent.
3. Reject invalid parenting operations, including cycles and parenting a destroyed Instance.
4. Emit the appropriate child/descendant and ancestry signals with Roblox-compatible ordering.
5. Keep the Godot scene tree synchronized through an adapter.
6. Preserve the distinction between an unparented live Instance and a destroyed Instance.
7. Keep replication/network authority separate from local scene-tree parenting.

## Related APIs

- [Instance:Destroy()](Destroy.md)
- [Instance:Clone()](Clone.md)
- `Instance:GetChildren()`
- `Instance:GetDescendants()`
- `Instance.ChildAdded`, `Instance.ChildRemoved`
- `Instance.DescendantAdded`, `Instance.DescendantRemoving`
- `Instance.AncestryChanged`

## Official reference

- [Roblox Creator Hub — Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)

This page describes the target behavior; implementation and signal parity still require tests.
