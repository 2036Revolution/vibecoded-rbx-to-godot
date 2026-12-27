# BasePart.Touched

**Member type:** Event  
**Signature:** `BasePart.Touched: RBXScriptSignal`  
**Callback arguments:** `otherPart: BasePart`

## Roblox Luau

```lua
part.Touched:Connect(function(otherPart)
    print("Touched by", otherPart.Name)
end)
```

Fires when a BasePart comes into physical contact with another BasePart, subject to Roblox touch settings and physics behavior. It is an event signal, not a method.

## Godot backend

Use Godot physics contact/overlap notifications only as the low-level source. The compatibility layer must translate contact pairs to Roblox Instance references and preserve CanTouch, collision filtering, event timing, and other Roblox-specific conditions. A generic Area3D overlap is not automatically equivalent to Touched.

## Compatibility tests

- Contact between two eligible parts.
- CanTouch disabled on either part.
- Collision groups and filtering.
- Repeated contact and separation.
- Destroying either part during contact.
- Callback disconnect and callback ordering.

**Status:** Planned until these tests pass.

[Roblox Creator Hub — BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart)
