# Instance:FindFirstDescendant()

## Quick example

```lua
local target = workspace:FindFirstDescendant("TargetPart")
if target then
    print(target:GetFullName())
end
```

**Roblox signature:** `Instance:FindFirstDescendant(name: string) -> Instance?`

Searches descendants at any depth for the first descendant with the given name. Unlike FindFirstChild, it does not search only direct children and does not take a recursive boolean argument.

**Godot-side behavior:** Search the Roblox DataModel hierarchy, not the Godot scene tree directly. Preserve Instance identity and Roblox traversal semantics.

**Status:** Planned until nested hierarchy, missing result and duplicate-name tests pass.

[Official reference](https://create.roblox.com/docs/reference/engine/classes/Instance#FindFirstDescendant)
