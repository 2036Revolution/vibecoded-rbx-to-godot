# RemoteFunction:InvokeClient()

## Quick guide

Requests a response from one client. The server yields until that client responds or the request fails/times out.

```lua
-- Server
local response = PromptClient:InvokeClient(player, promptData)
```

**Godot backend concept:** server-to-client request/response RPC with a suspended server Luau coroutine.

## Full guide

**Signature:** `InvokeClient(player: Player, arguments: ...any): ...any`

**Context:** Server only.

**Required behavior**
- Verify the Player belongs to the current session.
- Suspend the server coroutine, not the Godot main thread.
- Handle client disconnect, timeout, errors and malformed responses.
- Treat all client return values as untrusted input.
- Prevent a client response from claiming server authority.
- Resume only the matching live coroutine/request.

**Godot mapping:** targeted RPC plus request IDs, response validation, timeout handling and scheduler integration.

**Status:** Planned until timeout, disconnect, error and untrusted-response tests pass.

**Related:** OnClientInvoke, InvokeServer(), FireClient().

**Official reference:** https://create.roblox.com/docs/reference/engine/classes/RemoteFunction
