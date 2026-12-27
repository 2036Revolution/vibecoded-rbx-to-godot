# Luau Function → Godot Script Compatibility Reference

> This is a target specification, not proof of implementation. Original Luau scripts remain Luau; Godot is the backend. Do not silently translate Roblox scripts into GDScript or expose Godot APIs as replacements for Roblox APIs.

## 1. What is being mapped?

There are three distinct layers:

1. **Luau language functions** such as math/string/table/coroutine functions. Keep their Luau names and semantics in the official Luau VM. Godot may back an operation only after behavior is tested.
2. **Roblox engine functions** such as Instance.new, GetService, FireServer and FireClient. Implement these in the Roblox compatibility layer, then adapt them to Godot nodes, resources, signals, physics and multiplayer.
3. **Godot backend functions** such as Node.add_child, Signal.connect and MultiplayerAPI.rpc. These are implementation details and must not require users to rewrite Luau scripts.

A mapping is not automatically equivalent because two functions have similar names.

## 2. Compatibility labels

| Label | Meaning |
|---|---|
| Native Luau | Supplied by the pinned official Luau VM; preserve its behavior. |
| Godot-backed | Implemented behind the Luau API using a Godot operation, after parity tests. |
| Adapter required | Needs Roblox-specific state, scheduling, security, identity or conversion. |
| No direct equivalent | Must be implemented by the compatibility layer or explicitly unsupported. |
| Restricted | Requires explicit capabilities, validation and resource limits. |

Everything is **Planned** or **Unverified** unless linked to a passing test. A matching function name is not proof of compatibility.

## 3. Luau globals and built-ins

| Luau function | Godot-side target / requirements |
|---|---|
| assert | Native Luau; preserve truthiness and error behavior. |
| error | Native Luau plus runtime error bridge and source-aware stack trace. |
| getmetatable, setmetatable | Native Luau; preserve table identity and metamethod behavior. |
| ipairs, pairs, next | Native Luau; preserve iteration semantics. |
| select | Native Luau; include select("#", ...). |
| tonumber, tostring, type | Native Luau; do not substitute Godot Variant type names. |
| typeof | Roblox-aware dispatcher for Instances and Roblox datatypes, not only Godot Variant types. |
| unpack | Native Luau; preserve multiple returns. |
| pcall, xpcall | Native Luau plus error isolation; script errors must not crash Godot. |
| rawequal, rawget, rawset, rawlen | Native Luau; preserve raw table semantics. |
| print, warn | Structured runtime logger with script/context/severity metadata. |
| require | ModuleScript loader; cache by module identity and execution environment, handle cycles and errors. Never treat it as unrestricted filesystem require. |
| getfenv, setfenv | Only as supported by pinned Luau; cannot bypass sandbox/capability boundaries. |
| gcinfo | Runtime diagnostic for VM-managed memory only. |
| tick, time, elapsedTime | Clock adapter; preserve each API's documented epoch/monotonic meaning. |
| wait, spawn, delay | Legacy scheduler aliases; route through task scheduler and document differences. |
| settings, UserSettings | Explicit compatibility objects or unsupported; never expose host preferences. |
| shared, _G | Scoped Luau environment; no accidental sharing across clients, servers or games. |
| version | Return Luau/runtime version, not Godot version. |
| collectgarbage, newproxy | Verify availability and semantics in the pinned Luau release; never emulate with unsafe host objects. |

## 4. Luau standard libraries

### math

Audit every exported member in the pinned VM. Required audit set:

- abs, acos, asin, atan, atan2, ceil, cos, cosh, deg, exp, floor, fmod, frexp, ldexp, log, log10, max, min, modf, pow, rad, sin, sinh, sqrt, tan, tanh.
- clamp, sign, round, noise, random, randomseed, lerp.
- pi, huge.

**Godot target:** Keep the Luau math API. Godot @GlobalScope/math functions may back individual operations only after tests for precision, rounding ties, radians/degrees, overflow, signed zero and edge cases. Do not assume Godot FastNoiseLite matches Roblox math.noise. Random state must be isolated per VM and deterministic when seeded.

### string

Audit and test:

- byte, char, find, format, gmatch, gsub, len, lower, match, rep, reverse, sub, upper.
- split and any Luau-specific extensions in the pinned release.
- pack, unpack, packsize where supported.

**Godot target:** Native Luau string implementation is authoritative. Godot String is Unicode-oriented and is not a drop-in replacement for Luau byte strings. Do not replace Lua patterns with PCRE/RegEx. Test non-ASCII input, byte offsets, malformed UTF-8 and binary packing.

### table

Audit and test:

- clear, clone, create, find, freeze, isfrozen.
- insert, remove, concat, sort.
- pack, unpack, move.
- maxn, foreach, foreachi, getn only if present in the pinned release.

**Godot target:** Native Luau tables. Preserve table identity, one-based indexing, nil-removal behavior, shallow clone semantics, frozen state, comparator callbacks, overlapping move behavior and multiple return values. Do not convert tables to Godot Arrays/Dictionaries on every access.

### coroutine

Audit and test:

- create, resume, running, status, yield, wrap, isyieldable, close (where supported).

**Godot target:** Native Luau cooperative coroutines integrated with a central scheduler. A Luau coroutine is not a Godot Thread. Yield/resume must not block the main thread; cancellation must disconnect pending callbacks/timers safely.

### utf8

Audit and test:

- char, codepoint, codes, len, offset.
- nfcnormalize and nfdnormalize only if present in the pinned release.

**Godot target:** Native Luau UTF-8 behavior. If normalization is exposed, use a versioned Unicode normalization implementation and test exact semantics.

### bit32

Audit and test:

- band, bnot, bor, bxor, btest, extract, replace.
- lrotate, lshift, rrotate, rshift.
- countlz and countrz only if present in the pinned release.

**Godot target:** Native Luau semantics or fixed-width integer adapter. Test unsigned 32-bit behavior, masking, shift counts, signed conversion and zero input.

### buffer

Audit and test:

- create, fromstring, tostring, len, copy, fill.
- readi8, readu8, readi16, readu16, readi32, readu32, readf32, readf64.
- writei8, writeu8, writei16, writeu16, writei32, writeu32, writef32, writef64.
- readstring, writestring, readbits, writebits.

**Godot target:** Bounds-checked PackedByteArray-backed userdata may be used behind the API. Preserve byte order, bit ordering, overflow rules, exact bounds behavior and binary strings. Verify the actual exported inventory against the pinned Luau version.

### vector

Audit all functions/constants exported by the pinned native vector library, including create/zero/one where available, component access, arithmetic, comparisons and vector math.

**Godot target:** Dedicated Luau vector value adapter. Do not conflate Luau's native vector type with Roblox Vector2/Vector3 or Godot Vector2/Vector3.

## 5. Roblox globals and libraries

| Roblox API | Godot-side implementation |
|---|---|
| task.spawn, task.defer, task.delay, task.wait, task.cancel | Cooperative scheduler integrated with Luau coroutine yield/resume and Godot frame/time sources. |
| Instance.new | Class registry + DataModel factory; create Roblox identity first, then attach optional Godot backend. |
| game:GetService | Stable singleton service registry. |
| workspace / game.Workspace | Workspace DataModel service, not the Godot SceneTree root. |
| script | Current Script/LocalScript/ModuleScript Instance in the execution context. |
| Random.new | Independent Roblox-compatible PRNG object, not Godot global random state. |
| DateTime constructors/methods | Dedicated Roblox DateTime value with timezone and precision semantics. |
| debug functions | Restricted VM diagnostics only; no host memory/process introspection. |
| settings, UserSettings, shared, _G | Explicit scoped compatibility objects or unavailable. |

## 6. Instance constructors and methods

These are Roblox engine APIs, not standard Luau functions. Implement them through class-aware DataModel dispatch.

| Roblox API | Godot backend target | Required semantics |
|---|---|---|
| Instance.new(className, parent?) | DataModel factory + Node/Resource adapter | Class validation, inheritance, defaults, identity, parent lifecycle. |
| Destroy() | DataModel destruction + queue_free/resource cleanup | Descendants, connections, references and script cancellation. |
| Clone() | DataModel deep clone | Properties, children, attributes, references and Archivable behavior. |
| IsA() | Class registry | Roblox inheritance, not Godot 'is'. |
| GetChildren(), GetDescendants() | DataModel traversal | Roblox ordering and Instance identity. |
| FindFirstChild(), FindFirstChildOfClass(), FindFirstChildWhichIsA() | DataModel queries | Recursive flag and inheritance-aware matching. |
| WaitForChild() | Scheduler + hierarchy signal | Yield without blocking; timeout behavior. |
| GetFullName() | DataModel path formatter | Roblox naming rules. |
| GetAttribute(), SetAttribute(), GetAttributes() | Attribute store | Supported value types and change signals. |
| GetPropertyChangedSignal() | RBXScriptSignal adapter | Fire on compatible property changes. |
| ClearAllChildren() | DataModel lifecycle operation | Destroy children using Roblox semantics. |
| FindFirstAncestor*() | DataModel traversal | Correct self/parent inclusion. |
| GetPivot(), PivotTo() | Transform adapter + Node3D | Model/BasePart pivot and Roblox CFrame conventions. |

## 7. Events, signals and networking

| Roblox API | Godot backend target | Required behavior |
|---|---|---|
| RBXScriptSignal:Connect(callback) | Godot Signal behind wrapper | Return RBXScriptConnection-compatible object. |
| Once(callback) | One-shot connection wrapper | Correct re-entrancy and disconnect behavior. |
| Wait() | Suspend current Luau coroutine | Never block a Godot thread. |
| Disconnect() | Godot disconnect + wrapper state | Idempotent; expose Connected correctly. |
| BindableEvent:Fire(...) | In-process signal dispatch | Preserve varargs and callback scheduling. |
| BindableFunction:Invoke(...) | Yield-aware callback invocation | Preserve returns and errors. |
| RemoteEvent:FireServer(...) | Client-to-server RPC/message adapter | Sender identity comes from transport; validate every payload. |
| RemoteEvent:FireClient(player, ...) | Server-to-selected-client transport | Validate target and serialize payload. |
| RemoteEvent:FireAllClients(...) | Server broadcast | Server authority only. |
| RemoteFunction:InvokeServer(...) | Request/response RPC + coroutine suspension | Timeout, disconnect, error and return policy. |
| RemoteFunction:InvokeClient(player, ...) | Server-to-client request/response | Treat response as untrusted; timeout required. |
| UnreliableRemoteEvent | Unreliable transport where available | Do not promise ordering/reliability. |

## 8. Godot backend primitives

These are implementation details; Luau scripts should continue to call Roblox APIs.

| Godot API family | Backend use |
|---|---|
| Object.get/set/get_property_list/has_method/call | Validated property and method bridge. |
| Node.add_child/remove_child/get_children/get_parent/queue_free | Scene representation only; DataModel remains source of truth. |
| Signal.connect/emit/is_connected | Underlying event transport behind RBXScriptSignal. |
| Vector2, Vector3, Transform2D, Transform3D, Basis, Quaternion | Math backend with centralized coordinate conversion. |
| Time.get_ticks_msec/get_ticks_usec | Monotonic scheduler clock, not Unix time. |
| SceneTree.create_timer, Timer | Timed scheduler wakeups; coroutine integration still required. |
| PhysicsDirectSpaceState3D and query parameters | Raycast/overlap adapter with Roblox filters/results. |
| Tween and interpolation APIs | TweenService adapter preserving TweenInfo/playback lifecycle. |
| InputEvent, InputMap, Input | UserInputService/ContextActionService adapter; abstract desktop/mobile/VR. |
| MultiplayerAPI, rpc, rpc_id, MultiplayerPeer | Remote adapter with authority, identity, serialization and rate limits. |
| FileAccess, DirAccess, HTTPRequest | Restricted capabilities only; never expose arbitrary host filesystem/network access. |

## 9. Required Roblox API catalogue

Maintain a generated, versioned inventory of every selected Roblox class member. At minimum cover:

- **Core services:** DataModel, Workspace, RunService, Players, ReplicatedStorage, ServerStorage, ServerScriptService, StarterGui, StarterPlayer, StarterPack, Lighting, SoundService, TweenService, UserInputService, ContextActionService, GuiService, CollectionService, HttpService, DataStoreService, MessagingService, MemoryStoreService, PathfindingService, PhysicsService, TextService, TextChatService, LocalizationService, Teams, Debris, ProximityPromptService.
- **World and physics:** Instance, PVInstance, BasePart, Part, MeshPart, Model, Folder, Attachment, Bone, Terrain, Camera, SpawnLocation, Seat, VehicleSeat, Tool, Backpack, Humanoid, Animator, AnimationController, Motor6D, Weld, WeldConstraint, constraints, raycast and overlap types.
- **GUI:** LayerCollector, GuiBase2d, GuiObject, ScreenGui, SurfaceGui, BillboardGui, Frame, ScrollingFrame, ViewportFrame, WorldModel, TextLabel, TextButton, TextBox, ImageLabel, ImageButton, UIListLayout, UIGridLayout, UIPadding, UIScale, UIAspectRatioConstraint, UITextSizeConstraint, UICorner, UIStroke, UIGradient, CanvasGroup.
- **Audio/effects:** Sound, SoundGroup, SoundEffect subclasses, ParticleEmitter, Beam, Trail, Highlight, Atmosphere, Sky, BloomEffect, BlurEffect, ColorCorrectionEffect, DepthOfFieldEffect, SunRaysEffect, Fire, Smoke, Sparkles.
- **Execution/networking:** Script, LocalScript, ModuleScript, RBXScriptSignal, RBXScriptConnection, RemoteEvent, RemoteFunction, UnreliableRemoteEvent, BindableEvent, BindableFunction, Actor and supported parallel Luau APIs.
- **Persistence/platform:** DataStore, OrderedDataStore, GlobalDataStore, MessagingService, MemoryStore, TeleportService, MarketplaceService, BadgeService, PolicyService, AnalyticsService and other platform-owned services.

For **every** member record exact Roblox signature, parameter types/defaults, return values, yielding behavior, script/thread context, authority/security rules, side effects, errors, deprecation/version, Godot implementation target, compatibility label, official source URL and automated test ID.

Do not invent a Godot equivalent where none exists. Use an adapter or mark the API unsupported/platform-specific.

## 10. Automated completeness process

1. Pin the exact Luau VM/compiler commit and Godot API baseline.
2. Fetch and version the official Roblox API dump.
3. Generate inventories of all exported Luau library functions and selected Roblox classes, properties, methods, events, enums and datatypes.
4. Compare inventories against documentation and the runtime's registered API manifest.
5. Require a compatibility label, implementation owner, source reference and test for every entry.
6. Fail CI when an exported function/member is undocumented or its signature changes without review.
7. Publish machine-readable implemented/partial/planned/unavailable/unverified reports.
8. Re-run the audit whenever Luau, Godot or the Roblox API dump changes.

Suggested record:

```json
{
  "name": "RemoteEvent:FireServer",
  "kind": "RobloxInstanceMethod",
  "roblox_signature": "FireServer(arguments: ...any)",
  "godot_backend": ["MultiplayerAPI", "rpc_id"],
  "mapping": "adapter-required",
  "status": "planned",
  "security": "client-to-server; validate all arguments",
  "yielding": false,
  "source": "https://create.roblox.com/docs/reference/engine/classes/RemoteEvent",
  "tests": []
}
```

## 11. Semantic mismatches requiring tests

- Luau tables are not Godot Arrays/Dictionaries: identity, metatables, nil, one-based indexing and multiple returns matter.
- Luau strings and Godot Strings have different byte/Unicode semantics.
- Luau coroutines are cooperative; Godot Threads are not equivalent.
- Roblox signals and Godot signals have different connection/yield behavior.
- Roblox Instances are not Godot Nodes; preserve DataModel identity.
- Roblox CFrame and Godot transforms use different conventions.
- Roblox task scheduling is not identical to Godot timers/deferred calls.
- Roblox remotes require authority and payload validation; Godot RPC alone is insufficient.
- Luau vector, Roblox Vector2/Vector3 and Godot vector types are distinct.
- Service singletons and script contexts must never leak across clients, servers or game sessions.

## 12. Sources

- [Luau language reference](https://luau.org/)
- [Luau standard library](https://luau.org/library/)
- [Luau source and releases](https://github.com/luau-lang/luau)
- [Luau C API](https://luau.org/api/)
- [Roblox Creator Hub — Luau](https://create.roblox.com/docs/luau)
- [Roblox Engine API reference](https://create.roblox.com/docs/reference/engine)
- [Roblox Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)
- [Roblox RemoteEvent](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent)
- [Godot GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/index.html)
- [Godot Object](https://docs.godotengine.org/en/stable/classes/class_object.html)
- [Godot Node](https://docs.godotengine.org/en/stable/classes/class_node.html)
- [Godot MultiplayerAPI](https://docs.godotengine.org/en/stable/classes/class_multiplayerapi.html)

## Change log

| Date | Change |
|---|---|
| 2026-12-27 | Added Luau function inventory, Godot backend mappings, Roblox globals/Instance/signal/network mappings, API catalogue requirements and automated completeness process. |


## Exhaustive API inventories

Use the generated catalogues as the complete member lists for the pinned API snapshot:
- [All Roblox classes and members](GENERATED_ROBLOX_API_CATALOG.md)
- [All Roblox datatype constructors/methods/properties](GENERATED_ROBLOX_DATATYPE_CATALOG.md)
- [All Luau globals and standard libraries](GENERATED_LUAU_GLOBALS_AND_LIBRARIES.md)
- [API-specific examples and mappings](api/README.md)
