# RemoteEvent:FireClient()

## Quick guide

Sends an event from the server to one selected connected player.

```lua
-- Server
Notification:FireClient(player, "Welcome")
```

**Godot backend concept:** server-authoritative targeted RPC/message transport, wrapped by the Roblox RemoteEvent adapter.

## Full guide

**Signature:** `FireClient(player: Player, arguments: ...any)`

**Context:** Server only.

**Return:** No response value; this is a one-way event.

**Required behavior**
- Validate that the target Player belongs to the current server/session.
- Resolve the Player to a transport peer using server-owned identity mapping.
- Serialize only supported Roblox values.
- Preserve argument order and event delivery semantics supported by the platform.
- Handle target disconnects and invalid players without corrupting the server.
- Apply rate/message-size limits.
- Never let a client select another client's peer identity.

**Godot mapping:** MultiplayerAPI.rpc_id can target a peer, but the compatibility layer must map Player to a verified peer ID and enforce server authority.

**Status:** Planned until targeted delivery, disconnect handling and authorization tests pass.

**Related:** FireServer(), FireAllClients(), OnClientEvent.

**Official reference:** https://create.roblox.com/docs/reference/engine/classes/RemoteEvent
