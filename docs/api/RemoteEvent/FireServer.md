# RemoteEvent:FireServer()

## Quick guide

Sends arguments from a client to the authoritative game server.

```lua
-- Client
PurchaseRequest:FireServer(itemId)
```

**Godot backend concept:** a client-to-server MultiplayerAPI/RPC transport wrapped by the Roblox RemoteEvent adapter. The server derives the sender identity from the authenticated transport connection.

## Full guide

**Signature:** `FireServer(arguments: ...any)`

**Context:** Client only. Calling from a server context should produce the documented compatibility error.

**Return:** No response value; this is a one-way event.

**Required behavior**
- Serialize only explicitly supported Roblox values and Instances.
- Enforce message size, rate and per-remote limits.
- Bind sender identity from the server's transport metadata. Never trust a Player argument supplied by the client.
- Validate all arguments server-side; clients are untrusted.
- Preserve argument order and supported nil/multiple-value behavior.
- Handle disconnects, invalid payloads and unavailable server states safely.
- Do not execute callbacks on the Godot main thread if they can block it.

**Godot mapping:** MultiplayerAPI.rpc/rpc_id may transport the message, but they do not supply Roblox semantics by themselves. Add authority checks, identity mapping, serialization, validation, rate limiting and RBXScriptSignal delivery.

**Status:** Planned until client/server integration and adversarial payload tests pass.

**Related:** OnServerEvent, FireClient(), FireAllClients(), RemoteFunction:InvokeServer().

**Official reference:** https://create.roblox.com/docs/reference/engine/classes/RemoteEvent
