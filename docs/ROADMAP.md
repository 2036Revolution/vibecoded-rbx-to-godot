# Implementation Roadmap

The project has **three implementation phases**, in this exact order. Work in a later phase must not be treated as complete merely because it is documented or scaffolded. Every behavior needs a working implementation and reproducible tests.

The compatibility target is original Roblox Luau scripts running with minimal or no modifications. Do not translate game scripts into GDScript.

## Phase 1 — Lua / Luau language runtime

**Goal:** Finish the language foundation before implementing Roblox engine behavior.

- [x] Select and embed the official Luau compiler and VM.
- [x] Build and load the native Luau GDExtension in macOS arm64 GitHub Actions.
- [x] Pass the initial single-chunk smoke test (execution, print capture, syntax errors, runtime errors).
- [ ] Pin and document the Luau version/commit used by the project.
- [ ] Implement persistent VM/session ownership; do not create a fresh VM for every script execution.
- [ ] Complete the Luau language feature and standard-library compatibility audit against the pinned upstream version; use [the function-to-Godot mapping](LUAU_FUNCTION_TO_GODOT_MAPPING.md) as the maintained inventory.
- [ ] Generate an exact function inventory from the pinned Luau VM exports (globals and every library member); compare it automatically with the documentation and runtime registration manifest.
- [ ] Generate a versioned Roblox API class/member inventory from the official API dump; document every selected method, property, event, enum and datatype member with its Godot adapter or explicit unsupported status.
- [ ] Add conformance tests for every exposed callable API, including Instance.new, RemoteEvent FireServer/FireClient/FireAllClients and RemoteFunction InvokeServer/InvokeClient.
- [ ] Test Luau syntax, expressions, functions, closures, tables, metatables, iteration, multiple returns, coroutines, and language-specific features.
- [ ] Support the Luau standard libraries and built-ins, including math, string, table, coroutine, utf8, bit32, buffer, and vector where applicable.
- [ ] Add type-checking/tooling integration and Roblox-compatible type definitions; distinguish static analysis from runtime behavior.
- [ ] Implement safe global environments, VM isolation, memory limits, instruction/time budgets, cancellation, and error/stack reporting.
- [ ] Establish reliable coroutine yield/resume primitives and the language-level execution foundation.
- [ ] Add automated conformance tests for every supported language feature and standard-library function.
- [ ] Publish a Phase 1 compatibility report showing implemented, partial, planned, and unsupported language features.

**Phase 1 exit gate:** The pinned Luau language/runtime feature set is implemented and tested independently of Roblox Instances, physics, and Roblox services. A basic `print()` proof of concept does not satisfy this gate.

## Phase 2 — Instances and physics

**Goal:** Build the Roblox object model and physical world that Luau scripts will later control.

- [ ] Implement the Roblox DataModel and Instance class/inheritance system.
- [ ] Implement Instance creation, parenting, cloning, destruction, lookup, traversal, attributes, tags, and property validation.
- [ ] Implement Roblox-compatible datatypes and operators: Vector2/3, CFrame, Color3, BrickColor, UDim/UDim2, Enum, sequences, ranges, rays, and related types.
- [ ] Implement the Roblox GUI Instance class hierarchy and identity (LayerCollector, GuiObject, ScreenGui, SurfaceGui, BillboardGui, Frame, labels, buttons, text boxes, images, scrolling frames, and layout/styling objects).
- [ ] Implement GUI properties, parenting, cloning, destruction, attributes, signals, and serialization as first-class DataModel behavior; preserve unknown legacy GUI classes/properties on import.
- [ ] Preserve Roblox object identity and references across the Luau/Godot boundary.
- [ ] Preserve and implement texture-bearing DataModel properties and Instances: Decal, Texture, SpecialMesh/FileMesh, MeshPart texture references, SurfaceAppearance, and material/terrain identity.
- [ ] Implement BasePart, Part, Model, Folder, Attachment, MeshPart, and other foundational world classes. For Attachment, preserve its local CFrame/Position/Orientation, orthogonal Axis/SecondaryAxis, world-space transform and axis properties, supported parent ancestry (BasePart/PVInstance, Bone, or Attachment), and lifecycle; keep deprecated compatibility members explicitly versioned.
- [ ] Add Attachment conformance tests for local/world transform round-trips, parent movement and reparenting, nested attachments, axis orthogonality, writable world-space setters, CFrame/Position/Orientation synchronization, serialization, cloning, destruction, and constraint/effect endpoint usage.
- [ ] Implement transform, coordinate-system conversion, collision, raycasts, overlap queries, and physical properties.
- [ ] Implement assemblies and solver-backed joints. Treat legacy Weld and WeldConstraint as separate classes: preserve Weld.Part0/Part1/C0/C1, and preserve the current relative transform for WeldConstraint endpoints. Build true rigid assemblies (not one-way transform following), including forces/impulses, assembly root/mass/center-of-mass/velocities, enabled/active state, endpoint lifecycle, and Roblox-style anchored assembly behavior. Keep Motor6D as a separate articulated/animated joint. See [Weld and WeldConstraint compatibility requirements](api/Weld/README.md).
- [ ] Add Weld/WeldConstraint conformance tests for preserved offsets, orientation, motion in both directions, forces on either member, C0/C1 edits, Enabled toggles, endpoint destruction, multiple-weld assemblies, and anchored-member behavior.
- [ ] Connect the DataModel to Godot's rendering and physics backend through adapters without replacing Roblox class identity.
- [ ] Add tests for properties, parenting, lifecycle, transforms, collision, joints, constraints, and physics behavior.

**Phase 2 exit gate:** Instances and their core physical behavior work independently and can be manipulated through a tested native/Godot bridge. Merely parsing or displaying model hierarchy does not satisfy this gate.

## Phase 3 — Roblox systems and tasks

**Goal:** Implement the Roblox execution environment and broader engine APIs on top of the completed language and Instance/physics foundations.

- [ ] Implement Roblox globals and environment objects such as `game`, `workspace`, `script`, `shared`, and supported legacy globals.
- [ ] Implement Script, LocalScript, and ModuleScript lifecycle, execution contexts, `require()` caching, and module error behavior.
- [ ] Implement signals, events, connections, callback lifetime, and property-change notifications.
- [ ] Implement the Roblox task library and scheduler: `task.spawn`, `task.defer`, `task.delay`, `task.wait`, and `task.cancel`.
- [ ] Integrate RunService frame events and coroutine scheduling without blocking the Godot main thread.
- [ ] Implement core services such as Workspace, Players, ReplicatedStorage, RunService, TweenService, UserInputService, CollectionService, Lighting, SoundService, and HttpService with explicit capability limits.
- [ ] Implement the legacy-first Roblox GUI runtime: ScreenGui/PlayerGui/StarterGui lifecycle, display order, ZIndex, insets, ResetOnSpawn, and multiple GUI layers.
- [ ] Implement classic GUI layout and rendering: UDim2/AnchorPoint resolution, absolute geometry, constraints, list/grid/page layouts, padding, clipping, scrolling, text measurement, legacy fonts, rich text, images, borders, gradients, strokes, and corners.
- [ ] Implement GUI input and focus semantics: mouse/touch/gamepad events, Activated and legacy click events, TextBox focus/editing, selection navigation, GuiService integration, and predictable event ordering.
- [ ] Implement world-space GUI and rendering features: SurfaceGui, BillboardGui, ViewportFrame/WorldModel, GUI tweens, CanvasGroup, and supported core-interface operations.
- [ ] Validate imported legacy RBXM/RBXMX GUI hierarchies and original Luau GUI scripts without requiring GDScript rewrites; test desktop/mobile and preserve a VR-ready input abstraction.
- [ ] Implement the full texture/material runtime: legacy Decal and repeating Texture behavior, UV-mapped meshes, SurfaceAppearance PBR maps, MaterialService/MaterialVariant, terrain materials, and texture-bearing effects/environment objects.
- [ ] Implement the shared asset resolver, authorized asset loading, caching, format decoding, color-space/alpha correctness, failure handling, and texture conformance tests.
- [ ] Keep downloaded Roblox assets in a client-only temporary cache (native OS cache directory / browser origin storage), with cache-size controls, automatic eviction, and a visible Clear Asset Cache action; never store them in the project by default.
- [ ] Implement GUI, input, tools, characters, animation, audio, visual effects, and other selected Roblox systems.
- [ ] Implement RemoteEvent, RemoteFunction, networking, replication, and server/client execution boundaries.
- [ ] Implement persistence/DataStore-like behavior and platform-neutral equivalents for Roblox-owned backend services where appropriate.
- [ ] Add compatibility tests using real-world Roblox Luau scripts and imported RBXM/RBXMX fixtures.
- [ ] Maintain an API coverage report; never label a service or member implemented without behavior tests.

**Phase 3 exit gate:** Common Roblox scripts can execute against the implemented systems with documented, tested compatibility and clearly reported gaps.

## Cross-cutting work (not a fourth implementation phase)

These tasks support the three phases but do not change their order:

- [x] Establish the Godot project and initial DataModel scaffold.
- [x] Add binary RBXM and XML RBXMX parsing/inspection foundations.
- [x] Add the browser-based model preview and basic primitive rendering.
- [ ] Preserve unknown model classes/properties and improve import fidelity.
- [ ] Improve MeshPart, wedge, union/CSG, material, texture, and asset rendering.
- [ ] Keep the browser preview, native Godot runtime, and import pipeline aligned on the same compatibility model.
- [ ] Validate macOS first, then add Windows/Linux support.
- [ ] Keep third-party licenses, security boundaries, and asset permissions documented.

## Current overall status

**Phase 1 is in progress, not complete.** The current native Luau integration is a single-chunk proof of concept. It does not yet provide persistent sessions or full Luau compatibility. Phase 2 has preliminary DataModel scaffolding, and the browser preview can inspect basic RBXM/RBXMX content, but those foundations do not mean Phase 2 is complete. Phase 3 has not begun as a full implementation phase.

See [the detailed Luau and Roblox compatibility specification](ROBLOX_LUAU_GODOT_COMPATIBILITY.md) and [the native Luau integration decision](LUAU_INTEGRATION.md).


- [ ] Audit the generated complete Roblox Engine API catalogue against runtime registrations; every script-accessible member must be implemented or explicitly marked unsupported/restricted.
- [ ] Audit all Roblox datatype constructors, methods and properties.
- [ ] Audit all Luau globals and standard-library functions against the pinned VM.
- [ ] Add per-member conformance tests, including event connections and callbacks.
