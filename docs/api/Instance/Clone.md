# Instance:Clone()

**Class:** `Instance`  
**Member type:** Method  
**Signature:** `Instance:Clone(): Instance?`  
**Parameters:** None  
**Returns:** A copy of the Instance, or `nil` if the root Instance is not Archivable.

## What it does

`Clone()` creates a copy of an Instance and its descendants. Instances whose `Archivable` property is false are excluded from the copy. The returned root copy has `Parent = nil`; it is not automatically inserted into Workspace or another container.

If the root Instance itself has `Archivable = false`, `Clone()` returns `nil`.

## Basic example

```lua
local original = workspace:FindFirstChild("Tree")

if original then
    local copy = original:Clone()

    if copy then
        copy.Parent = workspace
        copy:PivotTo(original:GetPivot() + Vector3.new(10, 0, 0))
    end
end
```

## Archivable behavior

```lua
local model = workspace:FindFirstChild("Template")

if model then
    model.Archivable = false

    local copy = model:Clone()
    print(copy) -- nil
end
```

A non-Archivable descendant is omitted from a clone even when its ancestor is cloned.

## Reference properties

Roblox documents special handling for reference properties in cloned objects:

- If a reference points to another Instance that is also cloned, the cloned reference points to the corresponding clone.
- If the referenced Instance is not cloned, the reference remains pointed at the original Instance.

This matters for properties such as `ObjectValue.Value` and must not be replaced with a blanket rule that all references point to originals or all point to copies.

## Godot compatibility requirements

A compatible clone operation should:

1. Copy the Instance's class, supported properties, attributes, tags and eligible descendants.
2. Respect `Archivable` at the root and descendant levels.
3. Return a detached root copy (`Parent = nil`).
4. Preserve the internal hierarchy of the cloned subtree.
5. Remap references to objects that were cloned, while retaining references to objects outside the cloned subtree.
6. Avoid copying runtime-only state that Roblox does not clone, such as live event connections, unless official behavior explicitly requires it.
7. Preserve asset/internal identifiers only according to this project's own identity policy; do not accidentally duplicate unique runtime IDs.

A Godot scene duplicate is not automatically equivalent. The DataModel clone semantics, reference remapping, and property rules need dedicated tests.

## Suggested tests

- Clone a Part with no children.
- Clone a Model with nested descendants.
- Root `Archivable = false` returns nil.
- A non-Archivable child is omitted while eligible siblings remain.
- Returned root has no Parent.
- An ObjectValue-like reference to a cloned descendant points to the clone.
- A reference to an external Instance still points to the original.

## Related APIs

- [Instance:Destroy()](Destroy.md)
- [Instance.Parent](Parent.md)
- `Instance.Archivable`

## Official reference

- [Roblox Creator Hub — Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)

This page describes the Roblox compatibility target; it does not claim the Godot implementation is complete.
