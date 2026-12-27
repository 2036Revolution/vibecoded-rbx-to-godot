# RBXScriptSignal:Connect()

**Signature:** `RBXScriptSignal:Connect(callback: function) -> RBXScriptConnection`

## Roblox Luau

```lua
local connection = part.Touched:Connect(function(otherPart)
    print(otherPart.Name)
end)

connection:Disconnect()
```

Connects a callback to a Roblox event signal and returns an RBXScriptConnection.

## Godot backend

Wrap Godot Signal connections in a Roblox-compatible RBXScriptSignal/RBXScriptConnection implementation. Preserve callback arguments, connection identity, Connected state, Disconnect behavior, scheduling, and connection cleanup when the source Instance is destroyed. Do not expose Godot Signal directly to Luau.

## Related members

- RBXScriptSignal:Once()
- RBXScriptSignal:Wait()
- RBXScriptConnection:Disconnect()
- RBXScriptConnection.Connected

**Status:** Planned until event argument, yield, disconnection, destruction and re-entrancy tests pass.

[Roblox Creator Hub — RBXScriptSignal](https://create.roblox.com/docs/reference/engine/datatypes/RBXScriptSignal)
