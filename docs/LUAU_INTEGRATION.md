# Luau Runtime Integration Decision

## Decision

Build a project-owned Godot GDExtension around the official `luau-lang/luau` VM and the official `godotengine/godot-cpp` bindings. Keep the Roblox DataModel and API implementation in this repository.

Do not adopt another Roblox-compatible engine as the runtime dependency.

## Why

- The official Luau project explicitly supports embedding: an application links `Luau.Compiler` and `Luau.VM`, compiles source to bytecode, and loads it into a Luau state.
- Luau is MIT-licensed and its upstream build supports macOS.
- Godot's official `godot-cpp` bindings provide GDExtension access without requiring a custom Godot engine fork.
- This keeps the runtime's DataModel architecture under this project's control instead of requiring us to reshape it around another engine's internal classes.

## Evaluated alternatives

### GodotLuau

[Upstream repository](https://github.com/Pimpoli/GodotLuau) — MIT.

It is the closest existing implementation and a valuable reference for Luau VM integration, Roblox-style services, script nodes, scheduling, and API behavior. Its README says macOS has no prebuilt binary and requires a source build. It is a complete independent engine/runtime project rather than a small VM library, and its architecture and import scope do not directly match this project's DataModel-first, RBXM/RBXMX-only initial direction.

**Decision:** reference implementation; do not copy or vendor wholesale. Re-evaluate individual components only after inspecting their source and preserving license notices.

### rblx-godot

[Upstream repository](https://github.com/rblx-godot/rblx-godot) — Apache-2.0.

It provides a Rust GDExtension and Luau VM/task-scheduler foundation, but its README marks important Instance, datatype, UI, rendering, physics, and networking functionality as unfinished.

**Decision:** research reference, not the main runtime dependency.

### Official Luau

[Upstream repository](https://github.com/luau-lang/luau) — MIT.

The upstream project documents CMake builds on macOS and embedding through `Luau.Compiler` and `Luau.VM`.

**Decision:** selected VM source dependency.

### Official godot-cpp

[Upstream repository](https://github.com/godotengine/godot-cpp) — MIT.

The official bindings build GDExtensions that load into standard Godot builds; this avoids requiring a custom Godot fork. The extension should target the oldest Godot 4.x API that meets the project's needs.

**Decision:** selected Godot binding layer.

## Runtime boundary

The native extension is responsible for:
- Creating and owning Luau VM states.
- Compiling Luau source and executing bytecode.
- Returning syntax/runtime errors to Godot.
- Exposing a narrow, testable bridge to the project's RobloxInstance/DataModel objects.
- Providing scheduler hooks and controlled yield/resume behavior in a later increment.

The GDScript DataModel remains the initial source of truth until profiling or interoperability tests justify moving specific pieces to native code. Roblox game scripts remain Luau; GDScript/C++ are runtime implementation code, not script-conversion targets.

## Security requirements

- Do not expose unrestricted filesystem, process, or network access to game scripts.
- Define memory and instruction/time budgets before running untrusted scripts.
- Keep script execution isolated from editor and host credentials.
- Add only explicitly implemented Roblox globals and libraries; do not expose host APIs by default.

## Build target

First prove a minimal extension on macOS Apple Silicon with the user's installed Godot version. The proof must:
1. Load as a GDExtension in an unmodified Godot editor/runtime.
2. Execute a simple Luau source string.
3. Return a Luau syntax error cleanly.
4. Return a runtime error cleanly.
5. Run a small automated smoke test.

Only after this proof should the project begin implementing Roblox globals, services, datatypes, or script lifecycle behavior.

## Status

This is an architecture decision, not an implemented integration. No native extension or working Luau execution is claimed yet.
