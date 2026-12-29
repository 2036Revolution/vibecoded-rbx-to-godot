# Roblox Luau Compatibility Specification for Godot

> **Purpose:** A practical language, API, and runtime compatibility specification for this repository. It explains what Roblox Luau scripts mean, what the Godot runtime must provide, how to map Roblox behavior onto the project's DataModel, and how to report compatibility honestly.
>
> **Status:** Living implementation document. It is not a claim that the features listed here already work.
>
> **Last reviewed:** 2026-12-25  
> **Target repository:** [2036Revolution/vibecoded-rbx-to-godot](https://github.com/2036Revolution/vibecoded-rbx-to-godot)  
> **Primary language reference:** [Roblox Creator Hub — Luau](https://create.roblox.com/docs/luau)

---

## 1. Compatibility goals and non-goals

The goal is to run **original Roblox Luau source** in this project with a Roblox-like object model and API. Do not translate users' scripts into GDScript or silently rewrite them into a different language.

The implementation has three distinct layers:

1. **Luau language runtime:** parses, type-checks where enabled, compiles, and executes Luau.
2. **Roblox compatibility layer:** provides Roblox globals, datatypes, Instances, services, events, script lifecycle, and behavior.
3. **Godot backend:** renders and simulates the compatibility layer using Godot nodes, resources, physics, audio, input, and networking.

Roblox-style objects must retain their Roblox class identity and properties even when their visible or physical representation is a Godot object. A Godot node is an implementation detail, not a replacement for the Roblox Instance.

### Non-goals

- Full compatibility with every Roblox engine API from day one.
- Translating Luau source into GDScript.
- Claiming that a method is compatible merely because a method with the same name exists.
- Connecting to Roblox game servers or bypassing Roblox permissions.
- Downloading private, restricted, moderated, or otherwise inaccessible assets.
- Exposing unrestricted host filesystem, process, or network access to scripts.

## 2. Compatibility labels

Use these labels in documentation, tests, editor tooltips, and release notes.

| Label | Meaning |
|---|---|
| **Implemented** | Behavior is implemented in this repository and covered by an automated test. |
| **Partial** | The common path works, but documented behavior, edge cases, or semantics are missing. |
| **Planned** | A design exists, but there is no working implementation. |
| **Unavailable** | Deliberately unsupported or blocked by a dependency/platform constraint. |
| **Unverified** | No adequate test or source inspection establishes the behavior. |

Do not mark an API as Implemented until its behavior—not only its name—has tests. Tests should compare observable behavior with Roblox documentation and should state any intentional differences.

## 3. Language compatibility: Luau itself

Luau is Roblox's gradually typed, embeddable language derived from Lua 5.1. It is not identical to stock Lua 5.1. The project must use the official Luau compiler and VM, not a generic Lua interpreter, if it wants modern Luau syntax and semantics.

The language layer should preserve the following features.

### 3.1 Core values and expressions

| Feature | Roblox behavior | Godot implementation requirement |
|---|---|---|
| `nil` | Represents absence; reading a missing table field returns nil. | Preserve nil distinctly from false, zero, and an invalid Godot object. Define conversion rules at every bridge boundary. |
| Boolean | `true` or `false`. | Preserve exact boolean values. |
| Number | Double-precision numeric value. | Preserve numeric precision and Luau arithmetic semantics. |
| String | Byte-oriented string values with Luau string library behavior. | Preserve UTF-8 data and byte/string conversion rules; test non-ASCII strings. |
| Table | Dynamic array/dictionary-like structure; array indices conventionally start at 1. | Keep Luau table identity, key semantics, iteration behavior, and nil-removal behavior. Do not blindly map every table to a Godot Array. |
| Function | First-class callable value and closure. | Keep closures alive safely while referenced by scripts, events, or modules. |
| Userdata / host values | VM values supplied by native integrations. | Expose only explicitly registered safe Roblox-compatible userdata types. |
| Enum | Roblox engine enum values, not a primitive Luau keyword. | Implement as stable enum items with names, values, and expected comparison/string behavior. |

### 3.2 Syntax and operators

The official Luau parser/compiler must handle all supported syntax. Important syntax includes:

- `local` declarations and local functions.
- Global variables, subject to a controlled environment.
- `if / elseif / else / end`, `while`, `repeat / until`, numeric `for`, and generalized `for`.
- Multiple return values and multiple assignment.
- Closures, varargs (`...`), and method-call syntax (`object:Method()`).
- Table constructors, computed keys, and table field access.
- String concatenation with `..`.
- Length operator `#`.
- Compound assignments such as `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `^=`, and concatenation assignment.
- Type casts with `::`, optional types, function types, unions, intersections, generics, and type aliases.
- String interpolation and generalized table iteration.
- Luau-specific standard library additions and syntax documented by the official Luau project.

**Important:** The native VM/compiler provides language syntax. The Roblox compatibility layer does not need to reimplement the parser. The bridge does need to preserve the values and semantics those scripts expect.

### 3.3 Tables, iteration, and metatables

Roblox scripts commonly use tables for arrays, dictionaries, records, queues, stacks, and object-like structures.

Required behavior:

- One-based array conventions in scripts.
- `pairs()`, `ipairs()`, and Luau generalized iteration.
- `next()`, `table.insert()`, `table.remove()`, `table.sort()`, `table.concat()`, and the supported table library.
- Metamethods such as `__index`, `__newindex`, `__call`, `__tostring`, `__eq`, arithmetic metamethods, and `__iter` where supported by Luau.
- Correct distinction between absent keys and keys whose values are false.
- Stable behavior when tables are passed between Luau and Godot.

Do not convert tables to Godot dictionaries/arrays and back on every property access. Use wrappers or identity-preserving references where necessary. Conversion should happen deliberately at API boundaries.

### 3.4 Types and type checking

Roblox uses Luau's gradual type system. Type annotations are primarily static-analysis metadata; they should not cause the runtime to reject valid dynamically typed code unless the project explicitly implements an optional runtime assertion.

Support and test:

- `--!strict`, `--!nonstrict`, and `--!nocheck` directives.
- Inferred types and explicit annotations.
- Optional types (`T?`), unions, intersections, literal types, and type aliases.
- Function types and multiple return types.
- Generic functions and generic type aliases.
- Table types, indexer types, and structural table shapes.
- Roblox class and datatype definitions supplied by the compatibility layer.
- Useful diagnostics with source file, line, and column.

The project should eventually ship its own Roblox-compatible type definition package (for editor completion and static analysis). Definitions must describe only APIs that exist in this runtime, with explicit markers for partial or planned APIs. Never present a stubbed type definition as proof of runtime support.

### 3.5 Standard libraries and globals

Use the official Luau standard libraries and expose them intentionally. Audit the environment rather than opening every host library by default.

Language-level libraries to test include:

- Base functions: `assert`, `error`, `getmetatable`, `ipairs`, `pairs`, `pcall`, `select`, `setmetatable`, `tonumber`, `tostring`, `type`, `typeof`, `unpack`, `xpcall`, and supported equivalents.
- `math`, `string`, `table`, `coroutine`, `utf8`, `bit32`, and `buffer`.
- Luau's `vector` library and native vector support, where applicable.
- Roblox-provided globals such as `print`, `warn`, `tick`, `time`, `elapsedTime`, `wait`, `spawn`, `delay`, `typeof`, `settings`, `UserSettings`, `shared`, and `_G` only when their behavior is deliberately implemented.

Some legacy Roblox globals are deprecated. Implement documented modern alternatives first; add legacy compatibility only when it is useful and safe.

**Security:** Do not expose `io`, unrestricted `os`, unrestricted `debug`, native process execution, arbitrary filesystem access, or unrestricted networking to user scripts. Luau sandboxing alone is not a complete resource-control system. Add instruction/time budgets, memory limits, cancellation, and capability checks before executing untrusted scripts.

## 4. Roblox script execution model

A Luau VM that can run `print("hello")` is only the language foundation. Roblox scripts also depend on where they run, when they run, and what they can access.

### 4.1 Script classes

| Roblox script type | Expected behavior | Project requirement |
|---|---|---|
| `Script` | Server-side script with lifecycle controlled by its location and enabled state. | Implement server execution context and valid container rules. |
| `LocalScript` | Client-side script with player/client-specific execution rules. | Implement client context, LocalPlayer, and valid container rules. |
| `ModuleScript` | Returns a value through `require()`; module result is cached according to runtime/module identity rules. | Implement shared module cache per intended execution environment, circular-require handling, and error propagation. |
| `Script` disabled / `Enabled = false` | Does not execute while disabled. | Support enable/disable and deterministic stop/restart behavior. |

The runtime must define script discovery, initialization order, execution context, parent changes, destruction, error reporting, and shutdown. A script should not continue running after its owning Instance is destroyed unless Roblox semantics explicitly require otherwise.

### 4.2 VM and thread ownership

Do not assume one independent VM per script is equivalent to Roblox. Roblox scripts interact through shared DataModel objects and ModuleScript results within their execution environment.

Define:

- VM ownership and lifetime.
- Whether scripts share a VM or use isolated threads/states.
- How globals are scoped.
- How a ModuleScript cache is shared.
- How callbacks are prevented from running after their VM or Instance is destroyed.
- How script errors are isolated so one failing script does not crash the whole game.
- How yield/resume and event callbacks interact with the engine frame loop.

Prefer a scheduler that owns resumable Luau threads. Do not block Godot's main thread with `task.wait()`, event waits, or long-running scripts.

### 4.3 Scheduler and task library

Implement Roblox-like scheduling rather than mapping every task call to an immediate Godot call.

| API | Required semantic target |
|---|---|
| `task.spawn()` | Schedule/resume a function or thread promptly under the runtime scheduler. |
| `task.defer()` | Queue work for a later scheduler resumption, not execute inline. |
| `task.delay()` | Resume after the requested duration, subject to scheduler/frame timing. |
| `task.wait()` | Yield the current coroutine and resume after the requested duration; return elapsed time. |
| `task.cancel()` | Cancel a scheduled thread/task safely. |
| `coroutine.create/resume/yield/status` | Preserve Luau coroutine semantics and integrate safely with the scheduler. |
| `RunService.Heartbeat` | Fire once per simulation frame with delta time. |
| `RunService.Stepped` | Provide the documented pre-physics timing and arguments. |
| `RunService.RenderStepped` / `PreRender` | Client/render timing only; do not fire as a server event. |

Use a central scheduler with explicit queues and a monotonic clock. Specify ordering and test it. Do not claim exact Roblox frame ordering until verified.

## 5. Roblox DataModel and Instance API

The DataModel is the source of truth. Every Roblox Instance should have:

- Class name and inheritance information.
- Name, Parent, child order, and ancestry.
- Properties with Roblox-compatible values.
- Attributes and tags.
- References to other Instances.
- Signals/events and active connections.
- Archival metadata for properties/classes that the current runtime does not understand.
- A safe destroyed/invalid state.

### 5.1 Core Instance behavior

Implement in testable increments:

- `Instance.new(className, parent?)`
- `instance:Destroy()`
- `instance:Clone()`
- `instance:FindFirstChild(name, recursive?)`
- `instance:FindFirstChildOfClass(className)`
- `instance:FindFirstChildWhichIsA(className, recursive?)`
- `instance:WaitForChild(name, timeout?)`
- `instance:GetChildren()`
- `instance:GetDescendants()`
- `instance:IsA(className)`
- `instance:GetFullName()`
- `instance:GetAttribute()`, `SetAttribute()`, and `GetAttributes()`
- `instance:GetPropertyChangedSignal(property)`
- `instance:GetDebugId()` only if a safe compatible behavior is defined.
- `instance:ClearAllChildren()`
- `instance:FindFirstAncestor()`, `FindFirstAncestorOfClass()`, and `FindFirstAncestorWhichIsA()`
- `AncestryChanged`, `ChildAdded`, `ChildRemoved`, and `DescendantAdded/Removing`.

The bridge must implement inheritance-aware property validation and method dispatch. Invalid property writes should produce useful errors rather than silently creating arbitrary properties, unless the property is an explicitly supported custom attribute.

### 5.2 Properties and signals

Property reads/writes must pass through the DataModel. The backend should subscribe to changes and update its Godot representation. Godot-side physics/input changes should update the DataModel through defined adapters.

Signal requirements:

- `:Connect(callback)`, `:Once(callback)` where supported, `:Wait()`, and connection `:Disconnect()`.
- Correct connection lifetime and destroyed-instance cleanup.
- Deterministic callback scheduling.
- Safe handling of callbacks that destroy their source or disconnect themselves.
- Error isolation and useful stack traces.

### 5.3 Roblox datatypes

These are Roblox datatypes, not simply aliases for Godot types. Implement compatible constructors, properties, operators, methods, equality, and string behavior.

| Roblox datatype | Godot-side strategy |
|---|---|
| `Vector2`, `Vector3` | Wrapper or carefully validated native vector representation; preserve Roblox coordinate conventions and methods. |
| `Vector2int16`, `Vector3int16` | Integer vector types with correct range/conversion semantics. |
| `CFrame` | Dedicated transform type with position + rotation, multiplication, inverse, object/world-space conversion, interpolation, and Roblox axis conventions. |
| `Color3` | Dedicated linear/color-space-aware value; test constructors and conversions. |
| `BrickColor` | Roblox palette/name/number behavior; do not substitute arbitrary Godot colors. |
| `UDim`, `UDim2` | Scale + offset values; layout resolution belongs in the GUI adapter. |
| `Rect`, `Region3`, `Region3int16` | Compatible geometric values and operations. |
| `Ray`, `RaycastParams`, `RaycastResult`, `OverlapParams` | Adapt to Godot physics queries while preserving Roblox filters and result fields. |
| `Enum` | Generated/maintained enum catalog with stable names and values. |
| `NumberRange`, `NumberSequence`, `ColorSequence` | Value types with interpolation/keypoint semantics. |
| `DateTime`, `TweenInfo`, `PhysicalProperties`, `Faces`, `Axes` | Dedicated compatible types. |
| `Font`, `PathWaypoint`, `DockWidgetPluginGuiInfo`, other specialized types | Implement only when the corresponding engine/API surface is supported. |

**Coordinate-system warning:** Roblox and Godot use different 3D conventions in important places. Centralize conversion in one tested math adapter. Never scatter axis flips or unit conversions through individual classes.

## 6. Services and API surface

Services should be returned through `game:GetService(name)` and be reachable through the expected DataModel hierarchy where appropriate. A service name must not be exposed as supported until its core behavior is implemented.

### 6.1 Core services: recommended priority

| Service | Core compatibility target | Initial status in this repository |
|---|---|---|
| `Workspace` | World root, parts, raycasts, gravity, streaming-related behavior where supported. | **Planned / scaffold only** |
| `RunService` | Frame events, client/server context flags, bind/unbind render steps. | **Planned** |
| `Players` | Player lifecycle, LocalPlayer on clients, PlayerAdded/Removing, Character lifecycle. | **Planned** |
| `ReplicatedStorage` | Shared replicated object container. | **Planned** |
| `ServerStorage` | Server-only storage container. | **Planned** |
| `ServerScriptService` | Server script container. | **Planned** |
| `StarterPlayer` | Player script/character starter containers and settings. | **Planned** |
| `StarterGui` | Player GUI templates and cloning behavior. | **Planned** |
| `StarterPack` | Starter tools/backpack behavior. | **Planned** |
| `Lighting` | Environment, time, fog, exposure, effects. | **Planned** |
| `SoundService` | Audio configuration and sound groups. | **Planned** |
| `TweenService` | Tween creation, playback, cancellation, easing. | **Planned** |
| `UserInputService` | Input events and device/platform information. | **Planned** |
| `CollectionService` | Tags, tag-added/removed signals, tagged-instance queries. | **Planned** |
| `HttpService` | JSON encode/decode and explicitly permissioned HTTP requests. | **Planned; network capability must be restricted** |
| `DataStoreService` | Persistent key-value data with async semantics, budgets, and error handling. | **Planned; local/cloud backend decision required** |
| `ContextActionService` | Bind/unbind input actions and priority behavior. | **Planned** |
| `TextService` | Text measurement/filtering only to the extent legally and technically supported. | **Planned** |
| `TextChatService` | Chat channels, message lifecycle, and filtering policy. | **Planned** |
| `MarketplaceService` | Do not simulate purchases or Roblox commerce; provide explicit unsupported behavior or a separate platform-neutral store API. | **Unavailable as Roblox commerce** |
| `TeleportService` | Map to this platform's own server/session system, not Roblox teleport endpoints. | **Planned; semantics differ** |

### 6.2 API areas beyond core services

Track these as separate compatibility groups:

- **3D world:** `BasePart`, `Part`, `MeshPart`, `Model`, `Attachment`, `Terrain`, constraints, joints, collision groups, raycasts, overlap queries, and physics properties.
- **Characters:** `Humanoid`, `Animator`, `AnimationController`, `Tool`, `Backpack`, `SpawnLocation`, `Seat`, and `VehicleSeat`.
- **GUI:** `ScreenGui`, `SurfaceGui`, `BillboardGui`, `Frame`, `TextLabel`, `TextButton`, `TextBox`, `ImageLabel`, `ImageButton`, scrolling/list/grid layouts, constraints, strokes, gradients, and corner styling.
- **Audio:** `Sound`, `SoundGroup`, effects, emitters, and spatial audio.
- **Visual effects:** `ParticleEmitter`, `Beam`, `Trail`, `Highlight`, `Atmosphere`, `Sky`, and post-processing effects.
- **Animation:** animation assets, tracks, priorities, blending, markers, and rig compatibility.
- **Networking:** `RemoteEvent`, `RemoteFunction`, `UnreliableRemoteEvent` where supported, `BindableEvent`, `BindableFunction`, authority, serialization, validation, and replication.
- **Utility:** `PathfindingService`, `PhysicsService`, `Debris`, `ProximityPromptService`, `LocalizationService`, and other APIs as required by real projects.

Do not create fake implementations for security-sensitive Roblox services. For example, Roblox moderation, identity, commerce, and platform account services must not be represented as if the Godot runtime can access Roblox's backend.

## 7. Networking and execution authority

Roblox client/server behavior is a major part of script compatibility. A local Godot-only implementation is not equivalent to Roblox multiplayer.

The runtime needs explicit server and client execution contexts, with a clear authority model:

- Server owns authoritative game state.
- Clients receive only replicated state intended for them.
- Client-to-server messages are untrusted input and must be validated.
- Server-to-client messages are routed to the intended player/client.
- Remote payloads use a documented serialization format and reject unsupported/cyclic values safely.
- RemoteFunctions have request/response behavior, timeouts, and error propagation.
- RemoteEvents must not permit clients to mutate server state by directly changing local objects.
- Replication rules must define which properties/Instances replicate and when.
- A standalone local session should still use the same API shape where practical, but must not pretend to provide network security.

Never trust a client-provided user ID, ownership flag, role, price, or permission. The server must derive identity and authority from its own authenticated session.

## 8. Mapping Roblox behavior to Godot

Use adapters; avoid one-to-one assumptions.

| Roblox concept | Godot implementation direction | Compatibility concern |
|---|---|---|
| Instance hierarchy | Project-owned DataModel graph; optional Node/resource mirrors. | Roblox identity and parenting semantics must remain authoritative. |
| `BasePart` / `Part` | Physics/render backend nodes. | Roblox size, pivot, collision, mass, anchoring, and material semantics. |
| `CFrame` | Dedicated math type converted to Godot transforms at backend boundary. | Axis conventions, multiplication order, rotations, pivots. |
| `Vector3` | Compatible Luau value backed by a native vector if safe. | Roblox vector methods/operators and coordinate conventions. |
| `Touched` | Physics contact adapter producing Roblox-style signals. | Debouncing, contact pairs, filtering, event ordering. |
| `RunService` | Central scheduler integrated with Godot process/physics/render callbacks. | Timing and client/server distinctions. |
| `task` | Cooperative Luau scheduler. | Yielding must not block the main thread. |
| `TweenService` | Tween adapter using Godot interpolation/tween facilities. | Roblox easing styles, repeat/reverse, cancellation, completion signals. |
| Roblox GUI | Custom controls/layout adapter built on Godot UI. | UDim2, anchors, scale/offset, ZIndex, clipping, automatic sizing. |
| `Sound` | Godot audio nodes/resources. | Asset resolution, rolloff, playback state, replication. |
| `DataStoreService` | Abstract storage interface with local and server-controlled providers. | Async behavior, budgets, retries, atomic updates, persistence. |
| `RemoteEvent` | Authenticated network message bus. | Authority, serialization, ordering, rate limits. |

### 8.1 Coordinate and physics rules

Create a single documented coordinate conversion module. Test:

- Roblox positive/negative axes against Godot axes.
- Position and size conversion.
- Rotation order and handedness.
- `CFrame * CFrame`, `CFrame * Vector3`, `ToObjectSpace`, and `ToWorldSpace`.
- Ray direction/length and raycast result normals.
- Anchored/static vs unanchored/dynamic behavior.
- Mass, friction, elasticity, collision filtering, and network ownership.

Do not assume the same numeric values produce the same physical result in both engines.

### 8.2 GUI layout rules

Roblox GUI sizing combines scale and pixel offset. Implement `UDim`/`UDim2` as values first, then resolve them against the parent rectangle in the UI adapter.

Test:

- `Size`, `Position`, `AnchorPoint`, `AbsoluteSize`, `AbsolutePosition`.
- `AutomaticSize`, `UIScale`, `UIAspectRatioConstraint`, `UISizeConstraint`.
- `ZIndex`, `DisplayOrder`, `ClipsDescendants`, and visibility.
- Text measurement, wrapping, rich text, font fallback, and text scaling.
- Layout order, padding, list/grid layouts, and scrolling.

## 9. Current repository implementation audit

This section reflects inspection of the repository source and documentation on 2026-12-25. Recheck it after implementation changes.

### 9.1 What is actually present

The repository contains:

- A native GDExtension class named `LuauRuntime`.
- An `execute(source, chunk_name)` method.
- Official Luau compile/load/execute calls in the native implementation.
- Captured `print()` output and a returned dictionary containing `ok`, `output`, and `error`.
- A restricted set of opened Luau libraries in the current native proof of concept.
- Build and smoke-test workflow references in the root README.

The current native implementation creates a new Luau state inside each `execute()` call, executes one chunk, and closes the state. It is therefore a **single-chunk VM proof of concept**, not yet a persistent Roblox script runtime.

### 9.2 What is not yet established by the inspected implementation

The current `native/luau_runtime.cpp` does not establish working support for:

- `game`, `workspace`, `script`, or Roblox globals.
- Roblox Instances or DataModel property access from Luau.
- Roblox datatypes such as `CFrame`, `Color3`, or `UDim2`.
- Services, script classes, ModuleScript caching, or `require()`.
- Roblox signals, connections, or property-change notifications.
- A resumable scheduler or Roblox `task` behavior.
- Players, characters, physics, GUI, audio, animation, or networking.
- Runtime instruction/memory quotas suitable for untrusted scripts.

These are implementation gaps, not failures of the Luau language itself.

### 9.3 Third-party research findings

The following projects are research references, not automatically adopted dependencies:

1. **[GodotLuau](https://github.com/Pimpoli/GodotLuau)** — a substantial Godot 4 + Luau implementation. Its README describes Roblox-like services, script types, datatypes, task scheduling, signals, GUI, character systems, and networking. It is useful for API behavior and architecture research. Its stated limitations include one VM per script/module-state behavior, local-JSON DataStore behavior, missing asset-ID downloads, and no RBXMX/XML place loading. Inspect the exact source and license before reusing any code.
2. **[Luau GDExtension](https://github.com/fernforestgames/luau-gdextension)** — a more focused Godot 4.5+ Luau binding. Its README documents `LuaState`, compilation/execution, value conversion, callables, coroutines, sandboxing, and macOS ARM64 build presets. It does not itself implement Roblox's DataModel or Roblox services.
3. **[Official Luau](https://github.com/luau-lang/luau)** — authoritative compiler, VM, libraries, language behavior, and license.
4. **[Official Creator Docs source](https://github.com/Roblox/creator-docs)** — source for the modern Creator Hub documentation. Link to pages instead of copying large sections of Roblox documentation.

The repository's current integration decision is to retain its own small GDExtension around official Luau and keep the DataModel/API implementation project-owned. Re-evaluate that choice with a reproducible macOS build and API test before switching dependencies. Do not vendor an entire alternative engine merely to obtain a few useful APIs.

## 10. Recommended implementation roadmap

Work in small, testable milestones. Do not start with hundreds of Roblox APIs at once.

### Phase A — Make the language runtime persistent

- Introduce a persistent VM/session object instead of creating and destroying a VM for every chunk.
- Define script/session ownership and shutdown.
- Add structured compile/runtime errors with chunk name and source locations.
- Add tests for Luau syntax, strict-mode source, tables, metatables, coroutines, buffer, vector, and standard libraries.
- Add instruction/time and memory limits before running untrusted content.

**Exit criteria:** Multiple chunks can execute in the same intended environment, values survive between calls, errors are isolated, and tests run in CI.

### Phase B — Bridge values safely

- Implement identity-safe wrappers for Roblox Instances and datatypes.
- Define Luau-to-Godot and Godot-to-Luau conversion rules.
- Prevent stale object references and use-after-free.
- Add property/method dispatch and useful error messages.

**Exit criteria:** Luau can read/write a small test DataModel without bypassing the DataModel source of truth.

### Phase C — Core DataModel and events

- Implement Instance inheritance, parenting, lookup, clone/destroy, attributes, and tags.
- Implement signals and connection lifetime.
- Add `game`, `workspace`, `script`, and `Instance`.
- Add tests for ancestry and event ordering.

**Exit criteria:** Common scripts that create, find, parent, and destroy basic Instances work without GDScript translation.

### Phase D — Scheduler and script lifecycle

- Implement Script, LocalScript, and ModuleScript lifecycle.
- Add shared ModuleScript cache per execution environment.
- Add cooperative coroutine scheduling and `task`.
- Connect RunService events to the scheduler.

**Exit criteria:** Scripts can yield, wait for events, require modules, and stop safely when their owner is destroyed.

### Phase E — Roblox datatypes and common services

Recommended order:

1. Vector2, Vector3, CFrame, Color3, BrickColor, Enum.
2. BasePart, Part, Model, Folder, Attachment.
3. Workspace, RunService, Players, ReplicatedStorage.
4. Signals, raycasts, physics properties, constraints.
5. TweenService, UserInputService, Lighting, SoundService.
6. GUI and text components.
7. Character/Humanoid/Animator and tools.

**Exit criteria:** Each feature group has tests and a compatibility note before being exposed as supported.

### Phase F — Multiplayer and persistence

- Separate server and client runtimes.
- Implement RemoteEvent/RemoteFunction with serialization, authentication, validation, and rate limits.
- Implement replication and server authority.
- Add storage provider abstraction and persistent server-side DataStore-like behavior.
- Test reconnects, server shutdown, malformed payloads, and untrusted clients.

**Exit criteria:** A client cannot authoritatively modify server state by changing local objects or sending unvalidated remote data.

### Phase G — Compatibility hardening

- Add a growing suite of real-world Luau samples.
- Test common open-source Roblox modules only where licensing permits.
- Add API coverage reports generated from tests.
- Track deprecated APIs and intentional differences.
- Test macOS, Windows, and Linux builds.
- Keep documentation and type definitions synchronized with actual behavior.

## 11. Required test suite

At minimum, create automated tests for:

### Language tests

- Variables, functions, closures, loops, varargs, and multiple returns.
- Tables, one-based arrays, generalized iteration, and metatables.
- String interpolation, compound assignments, and Luau-specific syntax.
- Strict/nonstrict/nocheck parsing and type diagnostics.
- Standard libraries and error handling.
- Coroutine yield/resume and cancellation.

### Instance tests

- Create, parent, rename, find, clone, and destroy.
- Parent changes and ancestry events.
- Class inheritance and `IsA()`.
- Attribute set/get/remove.
- Property validation and property-changed signals.
- Destroyed references safely becoming invalid.

### Scheduler tests

- Spawn/defer/delay/wait ordering.
- Delta time and elapsed-time results.
- Event wait and cancellation.
- Script disable/destroy behavior.
- No main-thread blocking.

### Runtime/security tests

- VM shutdown while callbacks are queued.
- Memory/instruction limit exhaustion.
- Infinite loops and cancellation.
- Attempts to access host filesystem/process/network APIs.
- Invalid remote payloads and spoofed client authority.
- Stack traces and error isolation.

### Regression fixtures

Keep small, redistributable Luau sample scripts in the repository. Each fixture should state which Roblox APIs it requires and which compatibility behaviors it verifies. Do not commit proprietary Roblox projects or assets.

## 12. Documentation and source references

The following official pages should be treated as the living language/API references. The compatibility specification should summarize behavior in original wording and link to the canonical page; do not copy Roblox's documentation wholesale.

### Luau language

- [Luau overview](https://create.roblox.com/docs/luau)
- [Variables](https://create.roblox.com/docs/luau/variables)
- [Control structures](https://create.roblox.com/docs/luau/control-structures)
- [Functions](https://create.roblox.com/docs/luau/functions)
- [Tables](https://create.roblox.com/docs/luau/tables)
- [Strings](https://create.roblox.com/docs/luau/strings)
- [Numbers](https://create.roblox.com/docs/luau/numbers)
- [Operators](https://create.roblox.com/docs/luau/operators)
- [Type checking](https://create.roblox.com/docs/luau/type-checking)
- [Type coercion](https://create.roblox.com/docs/luau/type-coercion)
- [Metatables](https://create.roblox.com/docs/luau/metatables)
- [Coroutines](https://create.roblox.com/docs/luau/coroutines)
- [Luau language reference](https://luau.org/)

### Roblox engine APIs

- [Creator Hub scripting](https://create.roblox.com/docs/scripting)
- [Roblox Engine API reference](https://create.roblox.com/docs/reference/engine)
- [Data types](https://create.roblox.com/docs/reference/engine/datatypes)
- [Classes and services](https://create.roblox.com/docs/reference/engine/classes)
- [Task library](https://create.roblox.com/docs/reference/engine/libraries/task)
- [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService)
- [Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)
- [DataModel](https://create.roblox.com/docs/reference/engine/classes/DataModel)

### Godot and implementation references

- [Godot GDExtension documentation](https://docs.godotengine.org/en/stable/tutorials/scripting/gdextension/index.html)
- [godot-cpp](https://github.com/godotengine/godot-cpp)
- [Official Luau source](https://github.com/luau-lang/luau)
- [GodotLuau research project](https://github.com/Pimpoli/GodotLuau)
- [Luau GDExtension research project](https://github.com/fernforestgames/luau-gdextension)

---

## 13. Change log

| Date | Change |
|---|---|
| 2026-12-25 | Initial compatibility specification. Audited the current repository's native Luau proof of concept and documented language, runtime, DataModel, API, security, and implementation requirements. |

**Maintenance rule:** Update the implementation audit and compatibility labels whenever code changes. A documentation change alone does not make a feature implemented.


# 14. Deep language and runtime reference

This section expands the initial specification with details that are easy to miss when porting Luau into another engine. The official language and VM documentation is authoritative for the language; Roblox Creator Hub is authoritative for Roblox engine APIs; DevForum material is used as implementation research and evidence of real-world edge cases, not as a substitute for API contracts.

## 14.1 Luau is not "Lua syntax inside GDScript"

The compatibility target is the Luau language and its VM semantics. A GDScript parser, Lua 5.1 interpreter, or source-to-source converter is not a substitute.

The runtime should pin or record the Luau compiler/VM revision it builds against. A project update must record:
- Luau upstream commit or release.
- Compiler flags and optimization level.
- VM configuration and enabled libraries.
- Native extension ABI and Godot version.
- Whether bytecode is generated at runtime or loaded from a trusted build artifact.
- Whether the optional JIT is enabled; do not assume it is available on every platform.

Use the public Luau C API declared in the upstream VM headers. Avoid depending on internal VM implementation details unless there is a documented reason and a pinned revision. The public C API is the compatibility boundary for state creation, stack operations, loading, protected calls, coroutine operations, and host values.

## 14.2 Luau language feature checklist

The language test suite must explicitly cover all of these groups. A parser accepting a sample is not enough; execution behavior must also be tested.

### Lexical and expression behavior
- Case-sensitive identifiers and reserved keywords.
- Line comments and long-bracket comments/strings with matching equals delimiters.
- Escaped strings, multiline strings, string concatenation, and string interpolation.
- Operator precedence and associativity.
- Short-circuit `and` and `or`, which return operands rather than necessarily returning booleans.
- Truthiness: only `false` and `nil` are false; numeric zero and empty strings are true.
- Numeric literals, exponent notation, integer division, modulo, exponentiation, and compound assignment.
- Equality and ordering behavior for supported primitive and host values.
- Multiple assignment, multiple return values, varargs, and expression-list adjustment rules.
- `continue` and all Luau-specific syntax supported by the pinned compiler.

### Functions and scope
- Lexical closures and captured upvalues.
- Local functions and recursive local functions.
- Varargs and `select()`.
- Method-call sugar (`object:Method(args)`) and the implicit self argument.
- First-class functions stored in tables and passed as callbacks.
- Tail calls where applicable.
- Error propagation, `pcall`, and `xpcall`.
- Yielding across supported C/Luau boundaries; the bridge must not accidentally make a non-yieldable native callback yield.
- Function identity and equality behavior.

### Tables and iteration
- Array portion and hash portion behavior.
- One-based array indexing; index zero is a valid table key but is not the first array element.
- Nil assignment removes a key.
- `#table` is not a safe general-purpose count for tables with holes; do not implement it as Godot array size without matching Luau semantics.
- `pairs`, `ipairs`, `next`, and generalized iteration.
- Generalized iteration over a table and custom `__iter` implementations.
- Iteration mutation edge cases.
- Table identity, aliasing, shallow copies, and nested references.
- Metamethod lookup and invocation.
- Table library functions, including the Luau-specific helpers available in the pinned version.
- `table.freeze`, `table.isfrozen`, `table.clone`, `table.clear`, `table.find`, `table.create`, and `table.move` where present in the selected Luau standard library.

### Type-system and tooling features
- Type annotations must be parsed by the Luau compiler/analyzer, not stripped with regex.
- Inference, refinements, narrowing, optional types, unions, intersections, singleton types, function types, generic types, type packs, variadics, table indexers, and exported types.
- Strictness directives and their file-level behavior.
- Type functions and type-level operations supported by the chosen Luau version.
- Analyzer diagnostics, lint diagnostics, and runtime errors are separate channels.
- Type checking is not a runtime security boundary. A script that passes static analysis is still untrusted code.

### Standard library and Luau-specific built-ins
Maintain a generated inventory from the exact upstream revision. At minimum audit:
- Base library and global functions.
- `math`, `string`, `table`, `coroutine`, `utf8`, and `bit32`.
- `buffer` creation, reading/writing, copying, filling, and byte-order semantics.
- Native `vector` values and vector library functions if enabled by the selected runtime.
- `typeof` behavior for native and Roblox-compatibility userdata.
- `require` is not a generic Luau language primitive equivalent to filesystem module loading; Roblox supplies its ModuleScript-aware behavior. The project must define its own module resolver.
- Legacy environment functions and Roblox globals must be audited separately from the official language standard library.

## 14.3 Host values and userdata design

Roblox APIs expose values that are not ordinary Lua tables. The Godot bridge should expose typed host values with:
- A stable type identity returned by `typeof()`.
- Validated property access and assignment.
- Explicit method dispatch.
- Correct equality and arithmetic operators.
- Correct string conversion.
- Garbage-collection ownership rules.
- A clear policy for references to destroyed Instances.
- No direct pointer exposure to arbitrary Godot objects.

A userdata wrapper should not simply contain a raw `Object*` and assume it remains valid. Godot objects can be freed; use Godot's object-lifetime mechanisms and invalidate Luau references deterministically. Ensure VM shutdown invalidates all wrappers and disconnects callbacks before native objects are released.

## 14.4 Luau VM embedding checklist

The extension should be designed around persistent sessions, not one state per source execution.

A session needs:
1. A Luau state and allocator/accounting context.
2. A controlled global environment.
3. A registry mapping host Instances and datatypes to Luau wrappers.
4. A script/module cache.
5. A scheduler and a collection of resumable Luau threads.
6. A callback registry with deterministic disconnect/cleanup.
7. Compile and runtime diagnostic channels.
8. Cancellation and shutdown handling.
9. Memory and instruction/time budgeting.
10. A clear ownership boundary between the Godot main thread and any worker execution.

Use protected calls at the host boundary. Never allow a Luau error to unwind through C++ into Godot. Never hold a Godot object pointer across an arbitrary yield without a lifetime strategy. Do not call scene-tree APIs from arbitrary worker threads.

The extension should expose narrow operations to Godot, such as create session, register API type, compile chunk, execute/resume thread, cancel thread, inspect diagnostics, and destroy session. It should not expose raw VM stack manipulation as a general GDScript API.

## 14.5 ModuleScript and require semantics

A correct `require()` needs more than evaluating a file.

Define and test:
- ModuleScript identity, not merely module source text.
- A module cache scoped to the intended VM/execution environment.
- A module that returns any Luau value, including false or nil if the engine's semantics permit it.
- Repeated requires returning the same cached module result.
- A module that errors during initial evaluation.
- Recursive/circular require behavior.
- A module that yields during initialization, if supported.
- Module source changes and cache invalidation in editor/play sessions.
- Server/client isolation: a client must not require a server-only module.
- ModuleScript ancestry and destruction behavior.
- Correct `script` value while a module executes.

Do not use arbitrary `require(assetId)` or remote code fetching as a default fallback. Modules should resolve from the imported project's DataModel and explicit package/dependency configuration.

## 14.6 Script lifecycle and execution environments

Roblox script execution depends on script class, parent, runtime side, and engine lifecycle. Build a lifecycle state machine rather than a single `execute()` call.

Suggested states:
- Discovered
- WaitingForParent/Context
- Compiling
- Scheduled
- Running
- Yielded
- Disabled
- Errored
- Destroying
- Stopped

The engine must define exactly when scripts start after project load, when reparenting changes execution, what happens when Enabled changes, and how shutdown cancels threads. Define whether a runtime error stops only the current thread, the Script, or the entire session; match Roblox behavior where documented.

Global environments must be controlled and scoped. Avoid using `getfenv`/ `setfenv` as the primary mechanism for isolation. Roblox has deprecated these patterns and has restricted them in Creator Store sandboxing. Prefer explicit capabilities and per-script environments.

## 14.7 Scheduler: semantics and test matrix

The Task Library announcement on DevForum describes the intended distinctions:
- `task.spawn` resumes promptly through the engine scheduler.
- `task.defer` queues work for a later resumption cycle, not inline.
- `task.delay` resumes after the requested duration on a later Heartbeat step.
- `task.wait` yields and resumes after a duration, returning elapsed time.
- `task.cancel` cancels a scheduled thread.

The Godot implementation should preserve these observable distinctions even if the exact frame schedule differs. Publish any unavoidable differences.

Tests must verify:
- Inline code before/after spawn.
- Defer does not execute inline.
- Delay never resumes before its deadline.
- Resume happens on the documented scheduler phase.
- Wait returns measured elapsed time.
- Cancellation before and during scheduling.
- Errors in scheduled callbacks are reported and do not crash the host.
- Destroyed script owners cancel owned tasks.
- Reentrant callbacks and nested scheduling.
- Frame stalls and large delta times.
- Client-only render callbacks are not fired on server sessions.

Do not describe `task.spawn` as an operating-system thread. Normal Luau execution is cooperative; parallel Luau is a separate capability and requires an explicit concurrency design.

## 14.8 Parallel Luau and Actor-like execution

Do not silently map `task.desynchronize()` to a background thread. Roblox parallel execution has engine-defined safety rules and synchronization points. If the project does not implement Actor semantics, parallel Luau APIs should be unavailable or produce a clear compatibility error.

If implemented later:
- Define which API calls are thread-safe.
- Define which Instance reads/writes are allowed in parallel.
- Define synchronization barriers.
- Define deterministic behavior where possible.
- Prevent concurrent access to Godot's scene tree from worker threads.
- Use message passing or command queues to marshal safe mutations to the main thread.
- Test races, cancellation, and session teardown.

## 14.9 Sandbox and capabilities model

The Luau VM is designed to be embeddable and sandboxable, but embedding does not automatically make the host application safe. Security is determined by the APIs and capabilities the host exposes.

Implement a deny-by-default capability model:
- DataModel read access.
- DataModel mutation access.
- Instance creation/destruction.
- Asset loading.
- HTTP/network access.
- Persistent storage.
- File import/export.
- Audio/video capture or device access, if ever added.
- Server administration and account/session privileges.
- Native extension access (never available to ordinary game scripts).

Each script/session should receive only the capabilities allowed by its execution context and project permissions. A client script must not gain server capabilities by changing a variable or forging a remote payload.

For untrusted user-authored code:
- Use a memory-accounting allocator.
- Enforce instruction/time budgets and cooperative cancellation.
- Restrict expensive operations and event creation.
- Rate-limit remotes, HTTP, storage, and asset loads.
- Validate serialized data and cap payload sizes.
- Prevent filesystem, process, environment-variable, and arbitrary socket access.
- Avoid host secrets in the script process/environment.
- Ensure a script cannot starve the editor or other sessions.
- Treat denial-of-service and resource exhaustion as security issues, not just bugs.

Do not promise perfect isolation solely because Luau is memory-safe or sandboxed. The host binding surface is the security boundary.

# 15. Roblox engine compatibility catalogue

This catalogue is intentionally broader than the first implementation milestone. It is a tracking map for the API reference and future tests. Exact classes, members, defaults, and security tags must be checked against the current Engine API reference before implementing each item.

## 15.1 DataModel, Instances, and object lifetime

The compatibility layer should cover:
- `game`, `DataModel`, `workspace`, `Workspace`, and service lookup.
- Instance inheritance, class descriptors, property descriptors, methods, events, tags, attributes, and child order.
- `Parent`, `Name`, `Archivable`, `ClassName`, `IsA`, `GetChildren`, `GetDescendants`.
- Child/descendant/ancestry events.
- Find/wait/ancestor methods and timeouts.
- Clone, Destroy, ClearAllChildren, and property-change signals.
- Instance references in tables, attributes, remotes, and serialization.
- Property defaults and class-specific validation.
- Deprecated members and compatibility aliases.

A key architectural rule: maintain a project-owned Roblox object graph. Godot Nodes can mirror/render/simulate objects, but must not become the only source of truth. This is especially important for imported RBXM/RBXMX models, where unknown properties and class identity must survive round trips.

## 15.2 3D parts, models, and physics

Prioritize:
- BasePart and Part properties: CFrame, Position, Orientation, Size, PivotOffset, Anchored, CanCollide, CanTouch, CanQuery, Transparency, LocalTransparencyModifier, Color, Material, Reflectance, Massless, CustomPhysicalProperties, CollisionGroup, AssemblyMass, AssemblyCenterOfMass, AssemblyLinearVelocity, AssemblyAngularVelocity.
- Model pivot behavior, PrimaryPart, GetPivot, PivotTo, ScaleTo, GetScale, bounding boxes, and descendant handling.
- Attachments and world/local transforms.
- Welds, WeldConstraints, Motor6D, hinges, springs, ropes, align constraints, and other common constraints.

### Weld and WeldConstraint compatibility requirements

Treat these as two distinct Roblox Instance classes with different setup and offset semantics. Neither is implemented merely by parenting one part under another or copying transforms every frame.

**Weld (legacy JointInstance)**
- Preserve its Roblox class identity, inherited Part0/Part1, C0/C1, Enabled, Active, and lifecycle behavior.
- Maintain the joint relationship using the two part-local offsets. The target relationship is Part0.CFrame * C0 = Part1.CFrame * C1 (within physics-solver tolerance).
- Changing either offset or connected part must update the joint without silently resetting the other offset.
- Preserve imported legacy Weld instances and their offsets even when the current runtime cannot activate them.

**WeldConstraint**
- Preserve its separate class identity and Part0, Part1, Enabled, and read-only Active behavior.
- Connect two BasePart instances at their existing relative position and orientation when the constraint becomes active; thereafter keep that relative transform fixed while allowing the connected assembly to move and rotate as one rigid body.
- Respect disabled/inactive state, missing endpoints, endpoint destruction/reparenting, and anchored-part rules. Do not weld two independently anchored assemblies into one active assembly.
- Keep the constraint Instance in the DataModel even when its Godot physics representation is temporarily unavailable.

**Assembly behavior shared by rigid welds**
- Build a real rigid assembly/physics island, not a one-way “part B follows part A” transform script. Forces and impulses applied to any connected part must affect the shared assembly; expose consistent assembly root, mass, center of mass, and linear/angular velocity behavior.
- An anchored member anchors the connected assembly according to Roblox behavior. Multiple independently anchored members must split/deactivate the relevant connection as Roblox does.
- Preserve collision filtering and per-part identity; do not merge the parts into one visible mesh or discard their individual properties.
- Keep Motor6D separate: it is an articulated/animated joint, not a rigid Weld substitute.

**Godot backend guidance**
- Use a solver-backed fixed 3D joint (for example, a correctly configured six-degree-of-freedom joint with all six axes locked) or an equivalent native assembly implementation. A PinJoint3D, scene-tree parenting, or per-frame transform copying is not sufficient.
- The Roblox DataModel remains authoritative. Rebuild/synchronize backend constraints when endpoints, offsets, enabled state, ancestry, or destruction changes.
- Document solver differences; do not claim bit-identical Roblox physics.

**Required conformance tests**
- Two parts welded while separated retain their original offset and orientation.
- Moving/rotating either connected part moves the other as one rigid assembly.
- Forces/impulses applied to either part affect the same assembly.
- Weld C0/C1 edits and WeldConstraint.Enabled changes take effect correctly.
- Missing/destroyed endpoints and disabled constraints become inactive safely.
- Anchoring one member anchors the assembly; conflicting anchored members split/deactivate the connection.
- Multiple welds form and break assemblies correctly without losing part identity or collision settings.
- Collision groups and filtering.
- Touched/TouchEnded and contact pair semantics.
- RaycastParams, RaycastResult, OverlapParams, shapecasts, blockcasts, and spherecasts as supported by the target Roblox API version.
- Gravity, custom physical properties, assemblies, and network ownership behavior.
- Terrain and materials, with explicit fidelity limits.
- MeshPart, SpecialMesh, unions, and imported geometry limitations.

Godot physics is not Roblox physics. Document differences in solver behavior, collision tolerances, contact event timing, mass/inertia, and network ownership. Aim for script-level compatibility, not bit-identical simulation.

## 15.3 Characters, humanoids, and tools

Track:
- Player and Character lifecycle.
- Humanoid health, state machine, movement, jump, hip height, floor material, seat state, death, and events.
- R6/R15 rig structure, Motor6D joints, attachments, and scaling.
- Animator, AnimationController, AnimationTrack, animation priorities, blending, speed, weight, markers, and stop/fade behavior.
- Tools, Handle, grip, Equipped/Unequipped/Activated/Deactivated, Backpack, StarterPack, and character parenting.
- SpawnLocation, respawn, character loading, and player lifecycle.
- Seats and vehicle seats.
- Camera subject and camera modes.

Do not fake a Humanoid by exposing a handful of similarly named Godot CharacterBody properties. Scripts rely on the state machine and events, not just the visible character.

## 15.4 Roblox GUI compatibility — legacy-first, full-system target

The target is **broad compatibility with older Roblox GUI systems and scripts**, while keeping the architecture capable of supporting newer Roblox UI features. This is not merely a visual imitation and it is not a requirement to replace Roblox GUI code with GDScript. Existing Luau GUI scripts should continue to create, find, parent, configure, animate, and listen to GUI Instances using Roblox-style APIs.

Treat the Roblox GUI DataModel as the source of truth. Godot Controls, SubViewports, Viewports, CanvasItems, and input events are backend implementation details. Preserve Roblox class identity, property values, parenting, event behavior, and script-visible semantics even when a GUI object is rendered by a different Godot node.

### 15.4.1 Compatibility goals

- Prioritize the classic/legacy Roblox GUI patterns commonly found in older places, free models, admin systems, roleplay games, tycoons, obbies, and custom menus.
- Preserve the original hierarchy and appearance as closely as practical: dimensions, offsets, alignment, colors, borders, fonts, images, transparency, layering, clipping, and input behavior.
- Run original LocalScripts and ModuleScripts that use supported Roblox GUI APIs without requiring a rewrite into GDScript or a new project-specific UI framework.
- Support dynamically created GUIs as well as GUIs loaded from RBXM/RBXMX or other imported DataModel content.
- Make UI responsive to window resizing, aspect-ratio changes, DPI scaling, safe areas, and desktop/mobile input.
- Design the input and rendering abstraction so VR interaction can be added without changing the Roblox-facing GUI API.
- Keep old and deprecated APIs where they are needed by real legacy scripts, but mark them as deprecated/compatibility-only and test their exact supported behavior.
- Do not claim full Roblox UI parity until the relevant classes, properties, events, rendering behavior, and interaction semantics pass tests.

### 15.4.2 Roblox GUI object model and class identity

Implement the inheritance and parent/child model rather than treating every visible object as a generic Godot Control.

Core hierarchy and containers to support:

- `GuiBase`, `GuiBase2d`, `LayerCollector`, and `GuiObject` behavior where exposed by the Roblox API.
- `ScreenGui` as a screen-space layer under `PlayerGui`.
- `SurfaceGui` as a GUI rendered on a 3D surface, including `Adornee`, `Face`, sizing, clipping, and input targeting.
- `BillboardGui` as a camera-facing world-space GUI, including `Adornee`, `StudsOffset`, `StudsOffsetWorldSpace`, `Size`, `ExtentsOffset`, and distance/visibility behavior where supported.
- `PlayerGui`, `StarterGui`, and the supported parts of `CoreGui`/core interface integration.
- `Folder` and other non-visual Instances used to organize GUI trees.

Common visual classes:

- `Frame`, `CanvasGroup`, and `ScrollingFrame`.
- `TextLabel`, `TextButton`, and `TextBox`.
- `ImageLabel` and `ImageButton`.
- `ViewportFrame` and `WorldModel` where applicable.
- `VideoFrame` only when a safe and supported media pipeline exists.

Common layout and appearance classes:

- `UIListLayout`, `UIGridLayout`, `UITableLayout`, and `UIPageLayout`.
- `UIPadding`, `UIScale`, `UIAspectRatioConstraint`, `UISizeConstraint`, and `UITextSizeConstraint`.
- `UICorner`, `UIStroke`, and `UIGradient`.

The runtime must preserve unknown GUI classes and properties during import/serialization even before they can be rendered. An unsupported class must not silently become a different class or be discarded.

### 15.4.3 ScreenGui and layer behavior

Implement and test the important `ScreenGui` behaviors:

- `Enabled`, `DisplayOrder`, and `ZIndexBehavior`.
- `IgnoreGuiInset` and the relationship between screen coordinates, top-bar/safe-area insets, and the usable viewport.
- `ResetOnSpawn` and GUI persistence across character respawns.
- `ScreenInsets` and related inset behavior where supported by the targeted Roblox API version.
- Multiple ScreenGuis, deterministic display ordering, and correct ordering when display orders match.
- Correct interaction between `DisplayOrder`, each object's `ZIndex`, and `ZIndexBehavior`.
- Visibility and enabled-state propagation through the hierarchy.
- Correct clipping and hit testing when parents are hidden, disabled, transparent, or clipping descendants.

Do not collapse all GUI objects into one flat draw list without retaining their hierarchy. The hierarchy is observable to scripts and affects layout, clipping, input, and layering.

### 15.4.4 Legacy properties and layout semantics

Support the classic properties used by older Roblox GUI scripts, including (where valid for a given class):

- `Position`, `Size`, `AnchorPoint`, `AbsolutePosition`, and `AbsoluteSize`.
- `Visible`, `Active`, `Selectable`, `SelectionGroup`, `LayoutOrder`, `ZIndex`, and `ClipsDescendants`.
- `BackgroundColor3`, `BackgroundTransparency`, `BorderColor3`, and `BorderSizePixel`.
- `Rotation`, `AutomaticSize`, and `AutomaticCanvasSize`.
- `CanvasPosition`, `CanvasSize`, `ScrollBarThickness`, `ScrollBarImageColor3`, `ScrollBarImageTransparency, `ScrollingDirection`, and supported scrolling behavior.
- Image properties such as `Image`, `ImageColor3`, `ImageTransparency`, `ImageRectOffset`, `ImageRectSize`, `ScaleType`, `SliceCenter`, `SliceScale`, and `TileSize`.
- Text properties such as `Text`, `TextColor3`, `TextTransparency`, `TextSize`, `TextScaled`, `TextWrapped`, `TextXAlignment`, `TextYAlignment`, `TextTruncate`, `TextStrokeColor3`, `TextStrokeTransparency`, `LineHeight`, `RichText`, and `MaxVisibleGraphemes`.
- Font properties and legacy font enum values, including the old `Font` property where scripts depend on it, as well as `FontFace` when supported.
- Button properties such as `AutoButtonColor`, `Modal`, and `Selected`, with deprecated behavior clearly identified.
- TextBox properties including `ClearTextOnFocus`, `MultiLine`, `PlaceholderText`, `PlaceholderColor3`, `TextEditable`, and `CursorPosition` where supported.

The property catalogue must be checked against the selected Roblox API dump before implementation. Some properties are class-specific, deprecated, renamed, or have changed semantics. Do not expose every listed property on every GUI class.

**UDim/UDim2 is foundational.** Resolve each axis using the Roblox scale-plus-offset model against the correct parent or viewport dimension. Apply AnchorPoint after resolving the object's size and position. Recompute layout when the parent, viewport, safe area, or relevant constraints change. Never bake scale values into fixed pixels during import.

The following must be observable and testable:

- `AbsolutePosition` and `AbsoluteSize` update after layout.
- Nested scale and offset values compose against the correct parent.
- Anchor points change the position origin as in Roblox.
- Rotation uses the expected pivot.
- Constraints and automatic sizing participate in layout rather than being cosmetic decorations.
- Layout order and padding produce stable results after resize.
- Text measurement feeds text bounds, automatic sizing, wrapping, and truncation.

### 15.4.5 Layout engines and scrolling

Implement the Roblox layout rules for:

- `UIListLayout`: fill direction, horizontal/vertical alignment, sorting order, padding, and layout updates.
- `UIGridLayout`: cell size, cell padding, fill direction, start corner, alignment, and sorting.
- `UITableLayout`: row/column sizing and cell layout where supported.
- `UIPageLayout`: page ordering, animated transitions, and navigation methods where supported.
- `UIPadding`, `UIScale`, `UIAspectRatioConstraint`, `UISizeConstraint`, and `UITextSizeConstraint`.

For `ScrollingFrame`, support canvas sizing, canvas position, automatic canvas sizing, scroll direction, scroll-bar visibility/appearance, wheel scrolling, touch scrolling, drag behavior, and script-driven scrolling. Preserve the distinction between the visible frame and its scrollable canvas. Nested scrolling must not accidentally consume input intended for a child control.

### 15.4.6 Text, fonts, and rich text

Legacy GUI compatibility depends heavily on text looking and behaving correctly.

- Preserve Roblox text alignment, wrapping, clipping, truncation, stroke, transparency, and scaling behavior.
- Support the legacy Roblox font enum values used by older places, mapping them to bundled or resolved font assets with documented fallback behavior.
- Support `FontFace` and font weight/style where available without breaking scripts using the older `Font` property.
- Implement `RichText` using the supported Roblox tag subset and Roblox-compatible escaping/formatting behavior. Unsupported tags must fail predictably or render as documented; do not silently interpret arbitrary HTML.
- Match text measurement closely enough for `TextBounds`, `TextFits`, automatic sizing, wrapping, and text truncation to be useful.
- Support localization-aware text sizing and right-to-left layout where the platform supports it.
- Keep missing font assets explicit and deterministic; do not silently substitute a visually unrelated font without reporting the fallback.

### 15.4.7 Input, focus, and interaction events

GUI input is part of the Roblox API, not merely a Godot button callback. Support the event/property surface required by common legacy scripts, subject to class applicability:

- `InputBegan`, `InputChanged`, and `InputEnded`.
- `MouseEnter`, `MouseLeave`, `MouseMoved`, and legacy mouse button events where they exist.
- `Activated`, `MouseButton1Click`, `MouseButton1Down`, `MouseButton1Up`, and corresponding supported button events.
- `Focused` and `FocusLost` for TextBox.
- `SelectionGained` and `SelectionLost`.
- `GuiObject:CaptureFocus()`, `ReleaseFocus()`, and cursor/focus properties where supported.
- `GuiButton.Activated` across mouse, touch, and gamepad activation.
- `GuiService` selection behavior, selected object, navigation, and selection-image behavior.
- Input propagation, modal behavior, active objects, and event ordering.

Provide consistent input adapters for keyboard/mouse, touch, gamepad, and future VR pointers/rays. A button should not fire twice because both a platform-native event and a compatibility event were emitted. Define and test event ordering, cancellation, focus transfer, and behavior when a callback destroys or reparents the target.

TextBox editing must include focus, caret/cursor movement, selection, clipboard policy, keyboard input, mobile on-screen keyboard behavior, multiline editing, and submit/focus-lost semantics to the extent supported by the platform.

### 15.4.8 Legacy API and compatibility behavior

Older Roblox experiences often depend on APIs that are now deprecated or restricted. Maintain a versioned compatibility table for APIs such as:

- Legacy GUI mouse events and old button click/down/up events.
- Older font properties and enum values.
- Deprecated GUI properties such as `Draggable` or other historical behavior that appears in real scripts.
- `StarterGui:SetCoreGuiEnabled()`, `GetCoreGuiEnabled()`, `SetCore()`, and `GetCore()` for the specific core-interface operations intentionally provided by this platform.
- Older GUI selection and navigation patterns.
- Legacy global or service access patterns that commonly appear in GUI LocalScripts.

Compatibility does not mean reproducing Roblox internals that are unavailable or unsafe. For each API, document: source Roblox version or deprecation state, supported signature, observable behavior, platform-native equivalent (if any), and explicit gaps.

Do not expose unrestricted access to a fake Roblox `CoreGui`. The platform owns its system UI. Provide a controlled set of documented core-interface operations and a clearly separated user-GUI layer. Unsupported core operations must return a predictable error or result rather than pretending to control the host operating system.

### 15.4.9 SurfaceGui, BillboardGui, and ViewportFrame

World-space GUI must be treated as a separate rendering mode from ScreenGui:

- `SurfaceGui` must render on the requested face of an Adornee/part, respect sizing and pixel density settings, and route pointer/touch input to the correct GUI object.
- `BillboardGui` must face the active camera and respect world offsets, size, visibility, and distance behavior where supported.
- Both must update when their Adornee moves, rotates, changes size, becomes unavailable, or is destroyed.
- `ViewportFrame` must render its own 3D scene and camera without leaking scene state into the main world. Support `WorldModel`, camera assignment, object parenting, lighting controls, and cleanup as appropriate.
- Document rendering limitations and performance costs for many simultaneous world-space GUIs or ViewportFrames.

### 15.4.10 Animation and visual effects

Support GUI animation through the same Roblox-facing APIs used by scripts:

- `TweenService:Create()` on supported GUI properties, with `TweenInfo`, easing direction/style, repeat count, reverses, delay, playback state, cancellation, and completion signals.
- Rotation, size, position, transparency, color, canvas position, and other tweenable GUI properties.
- `UIGradient` color/transparency sequences, rotation, and offset.
- `UIStroke` color, thickness, transparency, and supported line behavior.
- `UICorner` corner radius behavior.
- `CanvasGroup` group transparency and supported descendant rendering behavior.
- `UIScale` and constraints during animation.

Tweening must update the Roblox DataModel properties and then render through the backend. Do not animate only the Godot Control while leaving Luau property reads stale.

### 15.4.11 GUI lifecycle, replication, and serialization

- Implement `StarterGui` cloning into each player's `PlayerGui` at the correct lifecycle point.
- Respect `ResetOnSpawn`, GUI persistence, script execution context, and player respawn behavior.
- Define which GUI Instances are client-local, server-created/replicated, or platform-owned. Do not assume every GUI mutation replicates in both directions.
- Support parenting, cloning, destruction, ancestry changes, property-change signals, and child-added/removed signals for GUI Instances.
- Preserve GUI class names, property values, child order, attributes, tags, script source, references, and unsupported fields in RBXM/RBXMX import/export.
- Ensure a LocalScript can find expected descendants and connect to their events after import.
- Keep UI asset references separate from resolved image/font/video bytes. Apply the project's asset permission, caching, and missing-asset rules.
- Avoid executing imported scripts automatically outside the project's explicit sandbox and user-controlled execution policy.

### 15.4.12 Desktop, mobile, and VR requirements

The GUI compatibility layer must not assume a single screen size or input method.

- Desktop: keyboard/mouse hover, click, wheel, focus, text entry, and window resizing.
- Mobile: touch activation, drag/scroll gestures, safe areas, orientation changes, virtual keyboard, and touch target behavior.
- Gamepad: focus navigation, selection, activation, and navigation order.
- VR: retain a platform-neutral pointer/focus abstraction that can later accept controller rays, gaze, and world-space panels. Do not make VR a separate game mode or fork the GUI API.
- All modes share the same Roblox-facing Instances, properties, and signals; only the input/rendering adapter changes.

### 15.4.13 Implementation phases

Keep the project's established three-phase order:

**Phase 1 — Luau runtime foundations**
- Support the Luau language features used by GUI scripts, including closures, coroutines, modules, errors, and scheduling primitives.
- Provide safe callback lifetime management and the VM-to-host value bridge needed by GUI objects.
- Do not implement the GUI engine itself in Phase 1.

**Phase 2 — DataModel and GUI Instance foundations**
- Implement GUI class identity, inheritance, parenting, properties, attributes, references, signals, cloning, destruction, and serialization.
- Implement Roblox datatypes required by GUI, especially `UDim`, `UDim2`, `Vector2`, `Color3`, `Rect`, `Font`, `Enum`, and relevant sequences.
- Make GUI Instances discoverable through the same DataModel APIs as other Instances.
- Establish the layout/property model without changing the project's phase order.

**Phase 3 — Roblox GUI systems and runtime behavior**
- Implement ScreenGui/PlayerGui/StarterGui lifecycle, screen rendering, layout, text, images, input, focus, scrolling, world-space GUIs, ViewportFrame, TweenService integration, and supported core-interface operations.
- Integrate with UserInputService, ContextActionService, GuiService, Players, RunService, and the client/server execution model.
- Validate real legacy GUI scripts and imported experiences.

### 15.4.14 Required compatibility test suite

Create automated tests and reference fixtures for at least these cases:

1. Create a ScreenGui under PlayerGui and create nested Frames, Labels, Buttons, TextBoxes, and ImageLabels from Luau.
2. Verify class identity, `IsA()`, parenting, child lookup, cloning, destruction, ancestry, and property-change signals.
3. Verify `UDim2`, AnchorPoint, AbsolutePosition, and AbsoluteSize at multiple parent sizes and aspect ratios.
4. Verify nested layouts, padding, constraints, AutomaticSize, clipping, and LayoutOrder.
5. Verify ZIndex, ZIndexBehavior, DisplayOrder, multiple ScreenGuis, and IgnoreGuiInset.
6. Verify legacy font values, FontFace fallback, text wrapping, TextBounds, RichText, truncation, and TextBox focus.
7. Verify button activation and event ordering using mouse, touch, and gamepad.
8. Verify scrolling, canvas sizing, touch gestures, wheel input, and nested ScrollingFrames.
9. Verify UIStroke, UICorner, UIGradient, CanvasGroup, image scaling/slicing, and GUI tweens.
10. Verify SurfaceGui and BillboardGui positioning, orientation, input targeting, and Adornee lifecycle.
11. Verify ViewportFrame isolation, camera assignment, WorldModel content, and cleanup.
12. Verify StarterGui cloning, ResetOnSpawn, persistent GUI behavior, and LocalScript lifecycle.
13. Import a legacy RBXM/RBXMX GUI hierarchy and run its scripts without converting them to GDScript.
14. Verify that unsupported properties/classes survive round trips and produce clear diagnostics.
15. Run the same fixture at desktop, mobile portrait/landscape, gamepad, and a future VR-input adapter level.

A feature is **Implemented** only when its observable behavior is covered by tests. Use the document's compatibility labels for every class/property/API; keep untested behavior Partial, Planned, or Unverified.


## 15.5.1 Complete Roblox texture and material compatibility

**Goal:** Reproduce Roblox texture, image, decal, mesh-surface, terrain, and material behavior in Godot, including older systems and deprecated properties that real legacy places still use. This is a compatibility specification, not a promise that every Roblox-hosted asset is publicly downloadable.

Treat Roblox Instances, properties, enums, asset references, and material semantics as the source of truth. Godot textures, materials, shaders, UVs, and render nodes are implementation details. Preserve the original Roblox-facing API and observable results.

### A. Asset reference and content pipeline

Implement a unified asset/content resolver for every texture-bearing Roblox property and class.

- Accept and preserve the asset-reference forms used by Roblox content, including supported `rbxassetid://` references, legacy content URLs, imported local asset references, and references embedded in RBXM/RBXMX.
- Preserve the original string/reference exactly in the DataModel even when the asset cannot be resolved.
- Separate asset identity from downloaded bytes, decoded images, GPU resources, and generated Godot resources.
- Resolve only content the user is authorized to access. Respect private, moderated, deleted, region-restricted, experience-restricted, and otherwise unavailable assets. Never assume an ID grants permission to download.
- Support local project assets and user-supplied texture files independently of Roblox-hosted asset fetching.
- Add configurable caching with stable asset keys, content hashes, metadata, disk cache limits, eviction, retry/backoff, cancellation, and cache invalidation.
- **Client-only temporary cache is the default:** downloaded Roblox asset bytes and decoded derivatives belong on the player's own device, never in the game's source tree, shared repository, or a central project-owned asset bucket by default.
- On native Godot clients, use the operating system's application cache location (a dedicated app subdirectory), not the project folder and not a committed `res://` path. On browser clients, use origin-scoped browser storage such as Cache Storage and/or IndexedDB, subject to browser quota and eviction.
- A website may host the client application and its code, but it must not silently become a permanent shared asset mirror. Prefer direct client retrieval when Roblox permits it; use a server relay only if a documented access/CORS limitation requires it, and then stream through without retaining the asset by default.
- Provide a visible **Clear downloaded asset cache** control in client settings. It must clear this application's temporary disk/browser cache and in-memory decoded/GPU copies, release resources safely, and reload assets on demand. It must not delete source model files, original asset IDs, user-imported files, or unrelated browser/application data.
- Provide cache size visibility and a configurable size limit, least-recently-used eviction, duplicate suppression, and an option to disable persistent caching (memory-only session cache).
- Cache only successfully retrieved, permitted assets. Store enough metadata to expire/revalidate entries and avoid treating a stale URL or expired delivery token as the asset's permanent identity.
- Browser storage may be cleared by the browser/OS at any time; cache misses must transparently trigger a fresh authorized retrieval attempt.
- Deduplicate repeated references and avoid downloading the same image for every Instance.
- Handle missing, invalid, unsupported, moderated, and failed assets with deterministic placeholders and useful diagnostics. Never silently replace an asset reference with an unrelated image.
- Preserve original file bytes when possible; decode/convert only for rendering. Record source format, dimensions, color space, alpha mode, mipmap state, and conversion details.
- Support texture formats actually encountered in allowed Roblox assets and imported models. Make format support explicit and tested; do not infer that every Roblox asset format is PNG or JPEG.
- Define limits for image dimensions, decoded memory, decompression bombs, malformed files, GPU allocation, and untrusted asset content.
- Support asynchronous loading without blocking the main thread, with predictable initial placeholder and completion behavior.
- Define asset permissions and caching policy separately from any Roblox API emulation. Roblox account authentication or private-asset access must not be assumed.

### B. Legacy Part textures and surface decorations

Support the older part-surface systems used by classic places and free models.

**`Decal`**
- Support parenting to a BasePart and rendering on the selected `Face`.
- Implement `Texture`, `Color3`, `Transparency`, and `ZIndex` according to the targeted API version.
- Preserve face selection, image aspect behavior, tint, alpha, and stacking/order where observable.
- Update correctly when the parent part changes size, transform, material, or is destroyed.
- Support script creation, cloning, parenting, property changes, and removal.

**`Texture`**
- Support the legacy repeating/tiled surface image behavior, not merely a stretched Decal.
- Implement `Face`, `Texture`, `Color3`, `Transparency`, `StudsPerTileU`, `StudsPerTileV`, `OffsetStudsU`, and `OffsetStudsV` where supported by the API version.
- Reproduce tile scale in world/part units, per-axis tiling, offsets, face orientation, and correct repetition when the part is resized.
- Ensure the tile pattern remains stable under movement and rotation and does not unexpectedly stretch to fit the part.
- Support multiple textures on different faces and document overlap/ordering behavior for multiple surface adornments on one face.

**Legacy part surface appearance**
- Preserve and implement relevant `TopSurface`, `BottomSurface`, `LeftSurface`, `RightSurface`, `FrontSurface`, and `BackSurface` values, including historical Studs/Inlet/Weld/Glue/Smooth/Universal surface types where they are present in old content.
- Distinguish physical joint/surface behavior from visual surface decoration. Do not treat a legacy surface enum as a bitmap texture.
- Reproduce visible studs/inlets and other legacy surface patterns where feasible, including correct scale, orientation, face placement, and material interaction.
- Preserve deprecated surface properties on import even when a particular visual effect is unsupported.

### C. Mesh textures and UV mapping

Support texture application on imported and runtime-created mesh geometry.

**`SpecialMesh` and legacy FileMesh patterns**
- Support `MeshType`, `MeshId`, `TextureId`, `Offset`, `Scale`, and `VertexColor`, with class-specific validation.
- Cover built-in mesh types and file-based mesh references to the extent permitted by the asset pipeline.
- Preserve UV coordinates and apply the referenced texture using the source mesh UVs.
- Keep mesh scale/offset, texture mapping, vertex color, and parent Part transform separate and script-visible.
- Preserve historical mesh and texture references even when an asset cannot be fetched.

**`MeshPart`**
- Support `MeshId`, legacy `TextureID`/texture reference behavior where present, and `RenderFidelity`, `CollisionFidelity`, and `DoubleSided` according to the selected Roblox API version.
- Preserve imported UV channels, normals, tangents, vertex colors, material assignments, and mesh subparts when available.
- Do not regenerate UVs unless explicitly required; generated UVs must not overwrite source UVs.
- Keep visual mesh geometry separate from collision geometry and respect collision/render fidelity settings.
- Handle missing textures without losing the mesh or changing its geometry.

**UV requirements**
- Preserve UV coordinates from RBXM/RBXMX and supported source mesh formats.
- Reproduce texture coordinate orientation, per-face orientation, tiling, offsets, repeat/clamp behavior, and any required V-axis conversion between Roblox asset conventions and Godot.
- Test seams, mirrored UVs, overlapping UV islands, non-square textures, multiple material surfaces, and UVs outside the 0–1 range.
- Preserve normal/tangent orientation so normal maps remain correct after coordinate-system conversion.
- Never assume every mesh uses one material or one UV island.

### D. SurfaceAppearance and PBR texture maps

Implement `SurfaceAppearance` as a first-class Roblox Instance attached to supported geometry, with properties validated against the selected API dump:

- `ColorMap`: base/albedo color information.
- `MetalnessMap`: metallic channel.
- `NormalMap`: tangent-space normal data.
- `RoughnessMap`: roughness channel.
- `AlphaMode`: alpha interpretation and supported rendering mode.

Required behavior:

- Apply all maps together to the correct mesh surface using the source UV coordinates.
- Preserve color-map alpha and the declared alpha mode; support the documented opaque, transparency, and/or transparency-cutout behaviors that exist in the target Roblox API version.
- Correctly interpret channel data for metalness and roughness; do not apply sRGB color conversion to linear data maps.
- Correctly decode normal maps, including channel orientation and tangent basis conversion.
- Support map omission/default behavior, missing-map behavior, and partial PBR sets.
- Preserve the `SurfaceAppearance` object and its property references even if the renderer falls back to a simpler material.
- Update materials when properties change at runtime.
- Define deterministic precedence between legacy mesh texture properties, part material/color, SurfaceAppearance, and MaterialVariant. Validate precedence against Roblox behavior rather than inventing a universal ordering.

### E. Roblox materials and MaterialService

Support the Roblox material system as a semantic layer, not as a list of approximate Godot material names.

- Implement the Roblox `Material` enum values used by the target API version, including legacy materials and newer material families.
- Preserve `BasePart.Material`, `BasePart.MaterialVariant`, `BasePart.Color`, `BasePart.Reflectance`, and `BasePart.Transparency` semantics where applicable.
- Support `MaterialService` and `MaterialVariant` where available, including variant lookup, assignment, base-material association, and map properties supported by the selected API version.
- Support material maps for color, metalness, normal, and roughness where provided by MaterialVariant.
- Preserve material identity even if a visual approximation is required in Godot.
- Document the difference between a true Roblox material implementation and a Godot approximation.
- Implement legacy material appearance as well as current material appearance. Older experiences may rely on the classic visual look.
- Ensure part color tint, reflectance, transparency, and material variant interact consistently.
- Do not globally change the appearance of existing materials when adding a new material variant.
- Provide explicit fallbacks for materials or properties unsupported by the active renderer.

### F. Terrain textures and voxel materials

Terrain is not just a mesh with one texture. Support the Roblox terrain material system separately.

- Preserve terrain voxel/material data, region dimensions, occupancy, and material identity through import and runtime editing.
- Support the terrain material set exposed by the targeted Roblox API version, including historical terrain materials used by older places.
- Reproduce material-specific texture appearance, tiling scale, blending, and transitions between neighboring terrain materials.
- Support terrain color/material overrides where available.
- Support terrain decoration/detail behavior when exposed by the targeted API version.
- Preserve water appearance and relevant water properties separately from ordinary terrain surface textures.
- Do not flatten terrain to a single diffuse texture if doing so destroys editable voxel/material data.
- Define an explicit fallback when exact terrain material assets are unavailable.
- Test terrain transitions, caves/overhangs, vertical faces, slopes, small features, and material blending at different scales.

### G. Texture-bearing visual effects and environment objects

Include texture references on non-part systems, not just BaseParts:

- `ParticleEmitter.Texture`, including particle sprites, transparency/color/size sequences, flipbook animation properties where supported, orientation, emission, and lifetime behavior.
- `Beam.Texture`, including texture mode, length/repeat behavior, speed, offset, and texture animation where supported.
- `Trail.Texture` and related texture mode, lifetime, color/transparency/width sequences, and face-camera behavior.
- `Sky` celestial and skybox image references, including the six skybox faces and sun/moon textures where supported.
- `Clouds` and terrain/environment detail textures where exposed.
- `ImageLabel`, `ImageButton`, `Decal`, and `Texture` must use the shared asset pipeline while retaining class-specific rendering semantics.
- `ViewportFrame` must resolve and render textures/materials in its isolated scene consistently with the main world.
- Other texture-bearing properties discovered in the selected Roblox API dump must be added to the asset/property catalogue rather than omitted.

For particle flipbooks and animated texture effects, support frame layout, frame selection, playback rate, loop mode, and timing as defined by the source API. Do not confuse sprite-sheet animation with video playback.

### H. Texture filtering, sampling, and color correctness

Define and test renderer behavior for:

- Nearest/point and linear filtering where the source API exposes or implies the behavior.
- Mipmap generation, minification, magnification, anisotropic filtering, and texture LOD.
- Repeat, mirrored repeat, clamp, and decal-specific sampling behavior.
- UV offsets, tiling, atlas regions, image rects, sprite sheets, and nine-slice/tile modes.
- Alpha modes: opaque, straight alpha, premultiplied alpha, alpha test/cutout, and blending as required by the source feature.
- Correct sRGB versus linear handling for color maps and data maps.
- Texture compression, GPU formats, memory use, and platform-dependent fallback.
- Transparency sorting, depth writing, double-sided rendering, and z-fighting behavior.
- Normal-map tangent space and coordinate conversion.
- Resolution scaling and mip bias on desktop/mobile and lower-power hardware.

Do not apply one sampling or color-space rule to every texture. The meaning depends on the property and map type.

### I. Import, serialization, and runtime mutation

- Parse and preserve all texture-bearing Instances, properties, references, attributes, tags, and hierarchy from supported RBXM/RBXMX files.
- Preserve texture references even when bytes are unavailable.
- Preserve imported source images and mesh assets in the project's asset manifest without silently rewriting the original reference.
- Support runtime creation and mutation of Decal, Texture, SurfaceAppearance, MaterialVariant, SpecialMesh, MeshPart, ParticleEmitter, Beam, Trail, Sky, and GUI image properties as applicable.
- Ensure property changes update the rendered resource without replacing the Roblox Instance or invalidating script references.
- Support clone/destroy/reparent lifecycle and clean up GPU resources when no longer referenced.
- Round-trip supported asset references and properties through serialization.
- Unknown texture-bearing classes/properties must be retained and reported, not silently discarded.

### J. Required conformance tests

Build test fixtures for each of these; use reference captures from Roblox only when the user has legitimate access to the source experience/assets.

1. A classic Part with a Decal on each of its six faces.
2. A repeating Texture with different tile sizes and offsets on all six faces.
3. Legacy Studs/Inlet and smooth surface combinations.
4. A SpecialMesh/FileMesh with a non-square texture, UV seams, offset, scale, and vertex color.
5. A MeshPart with source UVs, multiple material surfaces, and a missing texture.
6. SurfaceAppearance with all four maps, then each map omitted individually.
7. SurfaceAppearance alpha modes, cutout edges, translucent regions, and sorting.
8. Material and MaterialVariant assignments, including part color and transparency interactions.
9. Terrain with several neighboring materials, transitions, slopes, vertical surfaces, and water.
10. ParticleEmitter with static texture and flipbook animation.
11. Beam and Trail with repeating/stretching textures, offsets, and animation.
12. Skybox with six distinct faces and celestial textures.
13. GUI images with ImageRectOffset/Size, ScaleType, SliceCenter, TileSize, and transparency.
14. The same imported asset rendered in the main world and in ViewportFrame.
15. Asset missing, inaccessible, deleted, malformed, unsupported-format, oversized, and cache-retry cases.
16. Texture changes at runtime, cloning, destruction, serialization, and re-import.
17. Desktop and mobile rendering checks at multiple resolutions and DPI scales.

A texture feature is **Implemented** only when its property semantics, asset resolution/failure behavior, rendering output, runtime mutation, and relevant import/serialization behavior are tested. Keep partial or unverified support labelled honestly.

### K. API/version verification requirement

Roblox APIs and asset formats change. Before implementing any class or property, verify its exact name, type, enum values, availability, deprecation status, and class applicability against a pinned Roblox API dump and relevant official format documentation. Maintain a versioned property table. In particular, verify legacy property spellings/casing (for example `TextureID` versus `TextureId`) instead of normalizing names based on guesswork. Record behavior differences across API versions. This section is the compatibility target; it must not be treated as proof that every listed property exists on every class or in every Roblox release.

## 15.5 Rendering, lighting, audio, and effects

Track:
- Lighting properties, Technology differences, Atmosphere, Sky, Clouds, Bloom, Blur, ColorCorrection, DepthOfField, SunRays.
- Materials, SurfaceAppearance, textures, decals, meshes, special meshes, and material variants.
- ParticleEmitter, Beam, Trail, Highlight, Fire, Smoke, Sparkles.
- Sound, SoundGroup, SoundEffect subclasses, rolloff, emitter size, playback state, and spatialization.
- VideoFrame and other media APIs only if supported by a safe, legal asset pipeline.
- ViewportFrame and camera rendering.

Asset identifiers are not themselves downloadable files. The runtime needs an explicit asset resolver, caching policy, permission handling, and format conversion. Do not claim every Roblox asset can be fetched or rendered.

## 15.6 Animation, pathfinding, and gameplay services

Track:
- TweenService and TweenInfo.
- PathfindingService, Path, PathWaypoint, blocked/reached events, and agent parameters.
- CollectionService tags.
- Debris cleanup timing.
- ProximityPrompt and ProximityPromptService.
- PhysicsService collision groups.
- TextService measurement and filtering limitations.
- LocalizationService and locale behavior.
- Teams and Team-related behavior.
- BadgeService, MarketplaceService, TeleportService, PolicyService, and platform-owned services as unsupported or platform-specific unless there is a legitimate replacement.

## 15.7 Persistence, HTTP, and platform APIs

Track:
- HttpService JSON encode/decode, GUID generation, URL encoding, and explicitly permitted HTTP requests.
- DataStoreService, DataStore, OrderedDataStore, key/value serialization, UpdateAsync transform semantics, retries, budgets, and failure handling.
- MemoryStore-like ephemeral storage only if a server-side service is available.
- MessagingService-like pub/sub only if the project's server infrastructure supports it.
- Analytics, monetization, badges, purchases, voice, moderation, identity, and platform-specific APIs as separate platform services.

A Godot platform should not impersonate Roblox's purchase, identity, moderation, or account APIs. Provide a clearly named platform-native API instead, or return an explicit unsupported error.

# 16. Serialization and asset compatibility

Roblox projects contain more than script text. A useful compatibility runtime needs a stable data format for Instances, properties, attributes, tags, references, scripts, and assets.

## 16.1 DataModel serialization
- Preserve class names and unknown classes.
- Preserve property values with typed encoding.
- Preserve object references without relying on unstable names.
- Preserve child order where meaningful.
- Preserve attributes, tags, and script source.
- Preserve disabled/enabled state and script class.
- Preserve referential integrity when cloning/importing.
- Support versioned schemas and migrations.
- Avoid lossy round trips: unknown fields should be retained where possible.

## 16.2 Asset pipeline
- Separate asset ID resolution from asset decoding.
- Record source URI/ID, content hash, media type, license/permission status, and conversion metadata.
- Cache downloaded files by immutable content hash.
- Never assume a Roblox asset ID is a direct image URL.
- Provide explicit missing/forbidden/private/unsupported states.
- Keep imported assets separate from original source metadata.
- Do not execute scripts embedded in third-party models without user approval and sandbox policy.

# 17. DevForum research notes and engineering implications

DevForum threads are valuable because they expose real script patterns, engine timing expectations, and failure cases. They are community material: verify any disputed claim against official docs or a reproducible Roblox test before treating it as a contract.

### 17.1 Task Library announcement

The official Task Library announcement explains why `task.spawn`, `task.defer`, and `task.delay` are not interchangeable. In particular, defer is not inline execution; delay resumes after the requested duration on a later Heartbeat step. This supports a scheduler with distinct immediate, deferred, and timed queues rather than a single timer wrapper.

Reference: [Task Library - Now Available!](https://devforum.roblox.com/t/task-library-now-available/1387845)

### 17.2 Generalized iteration

The Luau team recap describes generalized iteration and the `__iter` customization point. This matters for userdata and custom compatibility objects: a Godot bridge should be able to expose iteration behavior without converting an Instance collection into an ordinary table first.

Reference: [Luau Recap: May 2022](https://devforum.roblox.com/t/luau-recap-may-2022/1818869)

### 17.3 Remote security and server authority

Community security tutorials repeatedly emphasize that clients can invoke remotes with arbitrary arguments. The Godot runtime must validate remote payloads on the server, rate-limit calls, and never accept client-supplied authority claims. The DevForum tutorial is useful as a practical threat-model checklist, but official networking docs and tests remain authoritative.

Reference: [Keeping your Game Secure: Part 1, Protecting Remotes](https://devforum.roblox.com/t/keeping-your-game-secure-part-1-protecting-remotes/2788472)

### 17.4 CFrame composition

Community explanations of CFrame multiplication illustrate the central compatibility point: transforms compose in order, and multiplication is not commutative. Implement a dedicated CFrame type and unit tests for composition, inverse, object-space/world-space conversion, and vector transforms. Do not represent CFrame as position-only.

References:
- [CFrames Explained](https://devforum.roblox.com/t/cframes-explained-a-visual-crash-course-from-basics-to-motor6ds/4608637)
- [Multiplying CFrames Is Surprisingly Simple](https://devforum.roblox.com/t/multiplying-cframes-is-surprisingly-simple-just-relative-movement-and-rotation/4031202)
- [Article on CFrames](https://devforum.roblox.com/t/article-on-cframes/998905)

### 17.5 UDim2 and AnchorPoint

The DevForum UI guide is a useful reminder that Scale is relative to the parent size, Offset is pixel-based, and AnchorPoint changes the origin around which the GUI object's position is applied. A converter that copies only Position and Size values but ignores parent size and anchor point will render incorrectly after resizing.

Reference: [UDim2? AnchorPoint? Making sense of positioning UI on Roblox](https://devforum.roblox.com/t/udim2-anchorpoint-making-sense-of-positioning-ui-on-roblox-hint-youre-using-scale-wrong/2999646)

### 17.6 Environment functions and asset safety

DevForum discussions explain why `getfenv` and `setfenv` are commonly used for environment manipulation and why they can make code harder to audit. Roblox Creator Store security announcements describe restrictions on environment functions and remote asset loading in shared assets. The Godot runtime should use explicit script capabilities rather than relying on environment mutation for security.

References:
- [What is getfenv and how to use it](https://devforum.roblox.com/t/what-is-getfenv-and-how-to-use-it/1926232)
- [Creator Marketplace: Improving Model Safety](https://devforum.roblox.com/t/creator-marketplace-improving-model-safety/1795854)
- [Protect Your Games with Script Capabilities Sandboxing](https://devforum.roblox.com/t/protect-your-games-with-script-capabilities-sandboxing/4634642)

### 17.7 Research quality rules

When adding a DevForum-derived behavior:
1. Record the thread URL and date.
2. Identify whether the author is Roblox staff, an experienced developer, or an individual community member.
3. Find the corresponding official API/language documentation or Luau RFC.
4. Reproduce the behavior in a Roblox test place if practical.
5. Add a regression test in this project.
6. Mark the claim as community observation until verified.
7. Revisit old threads when APIs have changed.

Do not turn forum anecdotes into universal engine guarantees.

# 18. Source hierarchy and maintained bibliography

Use this order when sources disagree:

1. Current official Roblox Creator Hub API/language documentation.
2. Current official Luau documentation, public C API, RFCs, and source.
3. Official Roblox engineering announcements and DevForum posts from Roblox staff.
4. Reproducible tests against current Roblox Studio/runtime.
5. Well-maintained open-source implementations and their tests.
6. DevForum community explanations and tutorials.
7. Personal blogs, videos, and unverified snippets.

## 18.1 Primary language and VM sources
- [Roblox Creator Hub — Luau](https://create.roblox.com/docs/luau)
- [Luau — Getting Started](https://luau.org/getting-started/)
- [Luau language reference](https://luau.org/)
- [Luau C API](https://luau.org/api/)
- [Luau GitHub repository](https://github.com/luau-lang/luau)
- [Luau RFCs](https://github.com/luau-lang/rfcs)
- [Roblox Creator Docs source repository](https://github.com/Roblox/creator-docs)

## 18.2 Roblox language documentation
- [Variables](https://create.roblox.com/docs/luau/variables)
- [Control structures](https://create.roblox.com/docs/luau/control-structures)
- [Functions](https://create.roblox.com/docs/luau/functions)
- [Tables](https://create.roblox.com/docs/luau/tables)
- [Strings](https://create.roblox.com/docs/luau/strings)
- [Numbers](https://create.roblox.com/docs/luau/numbers)
- [Operators](https://create.roblox.com/docs/luau/operators)
- [Type checking](https://create.roblox.com/docs/luau/type-checking)
- [Metatables](https://create.roblox.com/docs/luau/metatables)
- [Coroutines](https://create.roblox.com/docs/luau/coroutines)
- [Scripting](https://create.roblox.com/docs/scripting)

## 18.3 Roblox engine API references
- [Engine API reference](https://create.roblox.com/docs/reference/engine)
- [Data types](https://create.roblox.com/docs/reference/engine/datatypes)
- [Classes](https://create.roblox.com/docs/reference/engine/classes)
- [Task library](https://create.roblox.com/docs/reference/engine/libraries/task)
- [Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)
- [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService)
- [DataModel](https://create.roblox.com/docs/reference/engine/classes/DataModel)

## 18.4 DevForum engineering research
- [Task Library - Now Available!](https://devforum.roblox.com/t/task-library-now-available/1387845)
- [Luau Recap: May 2022](https://devforum.roblox.com/t/luau-recap-may-2022/1818869)
- [Keeping your Game Secure: Protecting Remotes](https://devforum.roblox.com/t/keeping-your-game-secure-part-1-protecting-remotes/2788472)
- [CFrames Explained](https://devforum.roblox.com/t/cframes-explained-a-visual-crash-course-from-basics-to-motor6ds/4608637)
- [Multiplying CFrames](https://devforum.roblox.com/t/multiplying-cframes-is-surprisingly-simple-just-relative-movement-and-rotation/4031202)
- [UDim2 and AnchorPoint](https://devforum.roblox.com/t/udim2-anchorpoint-making-sense-of-positioning-ui-on-roblox-hint-youre-using-scale-wrong/2999646)
- [Creator Marketplace: Improving Model Safety](https://devforum.roblox.com/t/creator-marketplace-improving-model-safety/1795854)
- [Script Capabilities Sandboxing](https://devforum.roblox.com/t/protect-your-games-with-script-capabilities-sandboxing/4634642)

## 18.5 Godot and reference implementations
- [Godot GDExtension documentation](https://docs.godotengine.org/en/stable/tutorials/scripting/gdextension/index.html)
- [godot-cpp](https://github.com/godotengine/godot-cpp)
- [GodotLuau](https://github.com/Pimpoli/GodotLuau)
- [Luau GDExtension](https://github.com/fernforestgames/luau-gdextension)
- [rblx-godot](https://github.com/rblx-godot/rblx-godot)

# 19. Completion criteria: what "complete" means

This specification is not a claim of full Roblox engine parity. Full parity would require implementing and validating a very large, evolving engine API surface, platform services, physics, rendering, networking, and tooling.

For this project, use these measurable completion gates:

### Language-complete
- All syntax and runtime behavior in the pinned Luau release is supported.
- The relevant standard libraries and built-ins are inventoried and tested.
- Type analysis and linting are available or explicitly documented as external tools.
- The public VM API integration is stable and tested on supported platforms.

### Core Roblox scripting-compatible
- Persistent VM sessions and script lifecycle work.
- DataModel, Instance, core datatypes, signals, ModuleScripts, and scheduler semantics work.
- Core services used by common scripts are implemented and tested.
- Roblox-style error messages and stack traces are useful.
- Compatibility tests pass on macOS, Windows, and Linux targets.

### Common-experience compatible
- Common world, GUI, character, animation, input, audio, tween, physics, and networking APIs are implemented.
- RBXM/RBXMX import preserves enough DataModel semantics for scripts to find expected Instances.
- Real-world open-source sample scripts pass, subject to licensing and explicitly documented API gaps.

### Broad API coverage
- A machine-generated API coverage report tracks every selected class/member against the current Roblox API dump.
- Unsupported classes/members are visible in the editor and logs.
- Deprecated APIs are tracked.
- Regression tests prevent accidental compatibility regressions.

### Full Roblox parity
This is a separate, aspirational goal, not a reasonable promise for a single document or initial release. Platform-owned services, proprietary backend behavior, anti-cheat, moderation, commerce, and Roblox infrastructure cannot simply be recreated by implementing Luau.

---

## 20. Additional change log

| Date | Change |
|---|---|
| 2026-12-25 | Expanded with Luau language/runtime checklist, host-value design, persistent VM requirements, ModuleScript semantics, script lifecycle, scheduling, parallel execution, sandbox capabilities, engine API catalogue, serialization, DevForum research notes, source hierarchy, and measurable completion gates. |
| 2026-12-26 | Expanded GUI compatibility into a legacy-first, full-system specification covering the GUI Instance model, classic properties/layout, text/fonts, input/focus, scrolling, world-space GUIs, ViewportFrame, tweening, lifecycle/serialization, desktop/mobile/VR, and required conformance tests. |


# 21. Project implementation phases

The implementation order is fixed as three phases. The detailed feature catalog above is a target specification, not evidence that the listed behavior exists.

## Phase 1 — Lua / Luau language runtime

Complete the language and VM independently of Roblox engine APIs: pin the Luau version; implement persistent VM sessions; validate language syntax and semantics; cover standard libraries and built-ins; add type-analysis/tooling support; implement safe environments, memory and instruction/time limits, cancellation, diagnostics, and coroutine yield/resume; and maintain automated conformance tests. The current single-chunk VM proof of concept is only the starting point. Phase 1 is not complete until its exit gate in `docs/ROADMAP.md` is met.

## Phase 2 — Instances and physics

Implement the Roblox DataModel and Instance hierarchy, properties, lifecycle, references, Roblox datatypes, Parts/Models/Attachments, transforms, collision, raycasts, assemblies, joints, welds, and constraints. Establish GUI class identity and inheritance, GUI Instance properties/signals/parenting, and foundational GUI datatypes such as UDim/UDim2 as part of the DataModel layer. Bridge these objects to Godot while preserving Roblox class identity. This phase must be completed before the broader Roblox system layer is built.

## Phase 3 — Roblox systems and tasks

Implement Roblox globals, script classes and lifecycle, ModuleScript/`require()` behavior, signals, events, task scheduling, RunService, services, the full legacy-first Roblox GUI runtime and rendering/input integration, tools/characters, networking/remotes, persistence, audio, and other selected Roblox APIs on top of Phases 1 and 2.

## Cross-cutting rule

RBXM/RBXMX import, browser preview, rendering fidelity, asset loading, platform builds, security, and documentation support the three phases. They are not substitutes for completing any phase and do not create a fourth implementation phase. See the [implementation roadmap](ROADMAP.md) for checklists and exit gates.


## 22. Function-by-function Luau and Godot mapping

The companion [Luau Function → Godot Script Compatibility Reference](LUAU_FUNCTION_TO_GODOT_MAPPING.md) inventories Luau globals and standard-library functions, Roblox-provided globals, Instance methods, signals, remotes, and the Godot backend primitives that may implement them.

Use the companion reference together with this specification. It distinguishes language-runtime functions from Roblox engine APIs and Godot backend methods. Original Luau remains the execution language; Godot functions are implementation details behind compatibility adapters.

The inventory is an audit baseline, not a guarantee that every function exists in every Luau version. The pinned Luau build and versioned Roblox API dump are authoritative. CI should detect missing or changed exported members and require a compatibility label, official source, and conformance test for every entry.


## Exhaustive API member inventories

The class/member, datatype, and Luau global/library inventories are maintained in [the generated Roblox Engine API Catalogue](GENERATED_ROBLOX_API_CATALOG.md), [the generated Roblox Datatype Catalogue](GENERATED_ROBLOX_DATATYPE_CATALOG.md), and [the generated Luau Globals and Libraries inventory](GENERATED_LUAU_GLOBALS_AND_LIBRARIES.md). These cover the full exported API snapshot, not only the common APIs described in this specification. See the [API reference index](api/README.md) for detailed examples.
