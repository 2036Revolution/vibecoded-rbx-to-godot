# Instance:Destroy()

**Class:** `Instance`  
**Member type:** Method  
**Signature:** `Instance:Destroy(): ()`  
**Parameters:** None  
**Returns:** Nothing (`() `)

## Quick guide

**Use it when:** You want to permanently remove an object and everything inside it.

**Roblox Luau:**
```lua
local part = workspace:FindFirstChild("TemporaryPart")
if part then
    part:Destroy()
end
```

**Godot 4:**
```gdscript
var part := get_node_or_null("TemporaryPart")
if part:
    part.queue_free()
```

**Remember:** `Destroy()` is permanent. Use `Parent = nil` if you want to keep the object and reuse it. Godot's `queue_free()` is only a basic native equivalent; the compatibility runtime needs additional Roblox-specific behavior.

## Full guide

## What it does

`Destroy()` permanently disposes of an Instance. Roblox documents that it:

- Sets the Instance's `Parent` to `nil`.
- Locks the Instance's `Parent` property so it cannot be parented again.
- Disconnects connections associated with the Instance.
- Calls `Destroy()` on all children, recursively destroying the hierarchy.

Use this for objects that are no longer needed. It is not the same as temporarily removing an object from the hierarchy.

## Basic example

```lua
local part = Instance.new("Part")
part.Name = "TemporaryPart"
part.Parent = workspace

part:Destroy()
```

After the call, the part is destroyed and its Parent is nil.

## Destroying a model hierarchy

```lua
local model = workspace:FindFirstChild("OldBuilding")

if model then
    model:Destroy()
end
```

Destroying the model also destroys its children and their descendants.

## Destroy versus temporarily unparenting

Use `Parent = nil` when you intend to put the same object back later:

```lua
local part = workspace:FindFirstChild("ReusablePart")

if part then
    part.Parent = nil
    task.wait(2)
    part.Parent = workspace
end
```

Do not use this pattern after calling `Destroy()`. A destroyed Instance cannot be reused by setting its Parent.

## Important notes

- A variable that references a destroyed Instance may still hold that reference. Roblox recommends clearing references that are no longer needed (including references to descendants) to avoid accidentally using the destroyed object.
- A destroyed Instance is not a reusable object. Create or clone a new Instance when a replacement is needed.
- For destruction after a delay without yielding the current thread, Roblox provides `Debris:AddItem(instance, lifetime)`.
- Roblox's `Destroying` event fires immediately before destruction or is deferred according to signal behavior. Event timing must be considered when reproducing it.

## Roblox Luau vs. Godot GDScript

**Roblox Luau:**

```lua
local part = workspace:FindFirstChild("TemporaryPart")
if part then
    part:Destroy()
end
```

**Godot 4 GDScript (native Node example):**

```gdscript
var part := get_node_or_null("TemporaryPart")
if part:
    part.queue_free()
```

| Roblox | Godot | Compatibility note |
|---|---|---|
| `Instance:Destroy()` | `Node.queue_free()` | Queued deletion is not identical to Roblox destruction. |
| Recursive Instance destruction | Node subtree deletion | The Godot scene subtree is freed with its parent. |
| Destroyed Instance cannot be reparented | Freed Node is no longer usable | The Luau wrapper must safely track destroyed state. |

The GDScript snippet is only the closest native Node-level illustration. The actual Roblox-compatible API should call the project's Instance/DataModel destruction layer, which must handle Parent locking, connections, notifications, stale Luau references, and correct deletion timing.

## Godot compatibility requirements

The Godot runtime should reproduce the observable Roblox semantics rather than merely call `queue_free()` on a corresponding Node.

A compatible implementation should:

1. Mark the Instance as destroyed and make the operation safe to call only according to the chosen Roblox-compatible repeated-call behavior (verify this against the target engine version).
2. Remove it from its parent and the DataModel hierarchy.
3. Recursively destroy all descendants.
4. Prevent reparenting a destroyed Instance; attempts to set `Parent` should produce a compatible error.
5. Disconnect the Instance's event connections and release runtime-owned signal/callback resources.
6. Fire the compatible `Destroying`/removal notifications with the correct ordering and deferred/immediate semantics.
7. Keep Luau references from becoming unsafe native pointers. A stale Luau reference must not crash Godot; it should behave as a destroyed Instance according to the API contract.
8. Ensure destruction updates the engine-independent Instance tree and the Godot scene representation consistently.

**Do not assume Godot node deletion alone implements all of these rules.** Godot's object lifetime, queued deletion, signal connections, and Roblox Instance lifetime are different systems.

## Related APIs

- [Instance.Parent](Parent.md)
- [Instance:Clone()](Clone.md)
- `Instance:ClearAllChildren()`
- `Instance.Destroying`
- `Debris:AddItem()`

## Official references

- [Roblox Creator Hub — Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)
- [Roblox Luau methods guide](https://create.roblox.com/docs/luau/functions)
- [Roblox Creator Hub — Debris](https://create.roblox.com/docs/reference/engine/classes/Debris)

This page summarizes Roblox's documented API. It is not a claim that this project's Godot implementation is complete.
