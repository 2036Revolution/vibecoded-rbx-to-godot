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

## Common Roblox event connection patterns

```lua
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

Players.PlayerAdded:Connect(function(player)
    print(player.Name, "joined")
end)

RunService.Heartbeat:Connect(function(deltaTime)
    -- Per-frame server/client work for this execution context.
end)

part.Touched:Connect(function(otherPart)
    print("Touched:", otherPart.Name)
end)

button.MouseButton1Click:Connect(function()
    print("Mouse click")
end)

remote.OnServerEvent:Connect(function(player, ...)
    -- The Player is supplied by Roblox as the authenticated sender.
end)

remote.OnClientEvent:Connect(function(...)
    -- Client-side event handler.
end)
```

**Important naming distinction:** A BasePart event is named `Touched`, not `OnTouched`. `OnServerEvent` and `OnClientEvent` are RemoteEvent signals. Names beginning with `On` are not universally signals: for example, `RemoteFunction.OnServerInvoke` is a callback property assigned with a function, not connected with `:Connect()`.
