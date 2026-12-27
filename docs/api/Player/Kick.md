# Player:Kick()

## Quick example

```lua
player:Kick("Your session has ended.")
```

**Roblox signature:** `Player:Kick(message: string?)`

Disconnects the player from the current experience. The message is optional.

**Godot-side behavior:** The server-authoritative session/player service must close the authenticated peer connection, clean up player-owned state and notify the client with a compatible disconnect reason. Do not let a client call this to disconnect another player. Only expose the operation in the server context permitted by the Roblox API.

**Status:** Planned until server-side permission, cleanup and disconnect-reason tests pass.

[Official reference](https://create.roblox.com/docs/reference/engine/classes/Player#Kick)
