# RemoteFunction:InvokeServer()

## Quick guide

Sends a request from a client to the server and yields until the server returns a response.

```lua
-- Client
local accepted, reason = Purchase:InvokeServer(itemId)
```

**Godot backend concept:** request/response RPC paired with a suspended Luau coroutine. A normal Godot RPC call alone does not provide yielding Luau semantics.

## Full guide

**Signature:** `InvokeServer(arguments: ...any): ...any`

**Context:** Client only.

**Required behavior**
- Suspend the calling Luau coroutine without blocking the Godot main thread.
- Resume it with the server's return values.
- Define timeout, disconnect, cancellation and remote-destruction behavior.
- Propagate server errors through a documented compatible error path.
- Validate all client arguments on the server.
- Associate each request with a unique session/request identifier.
- Prevent stale responses from resuming a destroyed VM or cancelled coroutine.

**Godot mapping:** MultiplayerAPI/RPC transport plus request IDs, response routing, timeout timers and scheduler integration.

**Status:** Planned until yielding, multiple returns, errors, timeout and disconnect tests pass.

**Related:** OnServerInvoke, FireServer(), RemoteFunction:InvokeClient().

**Official reference:** https://create.roblox.com/docs/reference/engine/classes/RemoteFunction
