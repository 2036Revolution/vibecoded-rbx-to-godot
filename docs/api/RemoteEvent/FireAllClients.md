# RemoteEvent:FireAllClients()

## Quick guide

Broadcasts an event from the server to all connected clients.

```lua
-- Server
RoundStarted:FireAllClients(roundNumber)
```

**Godot backend concept:** server-authoritative broadcast through the multiplayer transport, wrapped by RemoteEvent.

## Full guide

**Signature:** `FireAllClients(arguments: ...any)`

**Context:** Server only.

**Return:** No response value; this is a one-way event.

**Required behavior**
- Broadcast only from the authoritative server.
- Serialize and validate supported payload types.
- Apply message-size and rate limits.
- Define behavior for clients joining/leaving during dispatch.
- Deliver to connected clients without exposing server-only state or references.

**Godot mapping:** MultiplayerAPI broadcast RPC may transport the event. The adapter must enforce authority and Roblox-compatible argument handling.

**Status:** Planned until multi-client delivery and security tests pass.

**Related:** FireClient(), FireServer(), OnClientEvent.

**Official reference:** https://create.roblox.com/docs/reference/engine/classes/RemoteEvent
