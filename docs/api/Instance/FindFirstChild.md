# Instance:FindFirstChild()

**Class:** `Instance`  
**Member type:** Method  
**Signature:** `Instance:FindFirstChild(name: string, recursive: boolean = false): Instance?`

## Quick guide

**Use it when:** You need to find a child by name without causing an error if it is missing.

**Roblox Luau — direct child:**
```lua
local part = workspace:FindFirstChild("PartName")
if part then
    print(part.Name)
end
```

**Roblox Luau — search descendants too:**
```lua
local part = workspace:FindFirstChild("PartName", true)
```

**Godot 4 — direct child:**
```gdscript
var part := get_node_or_null("PartName")
```

**Remember:** The second Roblox argument, `true`, enables recursive searching. If nothing is found, Roblox returns `nil`.

## Full guide

## Parameters

| Parameter | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | Required | The `Name` to search for. |
| `recursive` | `boolean` | `false` | If true, search descendants, not only direct children. |

**Returns:** The first matching Instance, or `nil` if none is found.

## What it does

Searches the Instance's children for the first child whose `Name` matches the supplied string. By default, only direct children are searched. Passing `true` as the second argument searches descendants recursively.

When multiple children have the same name, do not assume which matching child will be returned. Give objects unique names when a specific child must be identified.

## Direct-child example

```lua
local folder = workspace:FindFirstChild("Buildings")

if folder then
    local house = folder:FindFirstChild("House")

    if house then
        print("Found:", house:GetFullName())
    end
end
```

## Recursive example

```lua
local target = workspace:FindFirstChild("Door", true)

if target then
    print("Found a Door somewhere under Workspace")
end
```

## Why not always use dot indexing?

This can error if the child does not exist:

```lua
local part = workspace.MissingPart
```

Use `FindFirstChild()` when the child may be absent:

```lua
local part = workspace:FindFirstChild("MissingPart")

if part then
    part.Transparency = 0.5
end
```

It also avoids ambiguity when a child has the same name as a property. Property access takes precedence over child-name indexing; `FindFirstChild()` explicitly searches children.

## Performance notes

Roblox documents that `FindFirstChild()` is slower than direct indexing and much slower than using a reference already stored in a variable. Avoid repeatedly searching in tight per-frame loops when a reference can be cached safely. Remember to handle the possibility that a cached Instance is later destroyed or removed.

## Roblox Luau vs. Godot GDScript

**Roblox Luau — direct child:**

```lua
local folder = workspace:FindFirstChild("Buildings")
local house = folder and folder:FindFirstChild("House")
```

**Godot 4 GDScript — direct child:**

```gdscript
var folder := get_node_or_null("Buildings")
var house: Node = null
if folder:
    house = folder.get_node_or_null("House")
```

**Roblox Luau — recursive search:**

```lua
local door = workspace:FindFirstChild("Door", true)
```

**Godot 4 GDScript — recursive exact-name search:**

```gdscript
func find_descendant_by_name(root: Node, target_name: String) -> Node:
    for child in root.get_children():
        if child.name == target_name:
            return child
        var found := find_descendant_by_name(child, target_name)
        if found:
            return found
    return null

var door := find_descendant_by_name(self, "Door")
```

| Roblox | Godot | Compatibility note |
|---|---|---|
| `FindFirstChild(name)` | `get_node_or_null(name)` for a known direct path | Godot uses NodePaths; Roblox searches child names. |
| `FindFirstChild(name, true)` | Recursive traversal helper | Use exact-name comparison to avoid wildcard differences. |
| Returns Luau `nil` if absent | Returns `null` if absent | Convert the result to Luau `nil` at the API boundary. |

These are native Godot examples. The Roblox-facing method should search the Instance hierarchy and return an Instance wrapper, not expose a raw Godot Node.

## Godot compatibility requirements

The compatibility layer should:

1. Search only direct children when `recursive` is omitted or false.
2. Search descendants when `recursive` is true.
3. Match the Roblox `Name` property using the target engine's string comparison behavior.
4. Return the first match according to a documented, deterministic child traversal order.
5. Return Luau `nil` when no match exists.
6. Return the Roblox Instance wrapper, not a raw Godot Node.
7. Keep this method distinct from class-based searches such as `FindFirstChildOfClass()` and inheritance-aware searches such as `FindFirstChildWhichIsA()`.

## Related APIs

- `Instance:WaitForChild()`
- `Instance:FindFirstChildOfClass()`
- `Instance:FindFirstChildWhichIsA()`
- `Instance:GetChildren()`
- `Instance:GetDescendants()`

## Official references

- [Roblox Creator Hub — Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)
- [Roblox Creator Hub — Luau methods](https://create.roblox.com/docs/luau/functions)

This page documents the compatibility target, not a claim of completed implementation.
