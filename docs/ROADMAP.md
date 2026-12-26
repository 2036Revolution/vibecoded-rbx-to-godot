# Roadmap

The roadmap is intentionally incremental. A feature is not complete until it has a reproducible test.

## Phase 0 — Repository foundation
- [x] Establish project direction and non-goals.
- [x] Add a minimal Godot project scaffold.
- [x] Document the DataModel-first architecture.
- [ ] Verify the project opens and runs on macOS.
- [x] Evaluate existing Luau runtime projects and choose an integration (see [Luau integration decision](LUAU_INTEGRATION.md)).

## Phase 1 — Luau proof of concept
- [x] Add native GDExtension source for an embedded Luau VM.
- [x] Add a macOS build script and CMake dependency setup.
- [x] Add a smoke test for execution, print capture, syntax errors, and runtime errors.
- [ ] Build the native extension on macOS Apple Silicon.
- [ ] Run the Luau smoke test in Godot and fix any build/runtime issues.
- [ ] Define script lifecycle, scheduling, memory limits, and instruction/time budgets.
- [ ] Add a safe yielding/resume scheduler.

## Phase 2 — Roblox DataModel
- [x] Add an initial engine-independent Instance/DataModel skeleton.
- [x] Add a smoke test for hierarchy, lookup, properties, attributes, and basic services.
- [ ] Run the DataModel smoke test in Godot and fix any engine/parser errors.
- [ ] Expand class inheritance and Roblox-compatible property behavior.
- [ ] Implement core Instance lookup and traversal methods to Roblox behavior.
- [ ] Implement Roblox-compatible signals and connections.
- [ ] Add tests for parent changes, destruction, and references.
- [ ] Bridge Luau values and RobloxInstance/DataModel objects.

## Phase 3 — RBXM/RBXMX model loading
- [x] Evaluate and integrate licensed parsers for binary RBXM and XML RBXMX.
- [x] Load RBXM and RBXMX through the self-hosted web preview service.
- [ ] Preserve unknown classes and properties where possible.
- [x] Add fixture-based binary and XML parser tests.
- [ ] Add public asset-ID retrieval where permitted, without personal API keys.
- [ ] Add dependency resolution, cache controls, and download limits.

## Phase 4 — Roblox APIs and backend
- [ ] Implement core datatypes and enums.
- [ ] Implement selected services and events.
- [ ] Add Part and basic geometry behavior through Godot adapters.
- [ ] Add MeshPart and SpecialMesh support.
- [ ] Add decals, textures, and surface appearance support.
- [ ] Add physics and constraints incrementally.

## Phase 5 — Classic Roblox appearance
- [ ] Document pre-2022 material behavior.
- [ ] Implement classic material mapping and texture behavior.
- [ ] Validate tiling, scale, color tinting, and surface response.
- [ ] Add visual regression fixtures.
- [ ] Keep proprietary source assets out of the repository unless redistribution is authorized.

## Phase 6 — Broader compatibility
- [ ] GUI and input APIs.
- [ ] Animation and audio.
- [ ] Additional Roblox services.
- [ ] Performance profiling for large models.
- [ ] Windows and Linux builds.

## Phase 7 — Browser-based model preview
- [x] Decide on a thin browser client backed by the same compatibility core.
- [x] Document a self-hostable preview-service architecture and resource/safety policy.
- [x] Build the browser upload and import-progress interface for binary RBXM.
- [x] Implement a self-hostable Node.js runtime import service.
- [x] Connect binary RBXM parsing to the preview service.
- [x] Add RBXMX/XML parsing.
- [x] Display the Roblox-style Instance hierarchy and stored properties in the browser.
- [x] Render basic Part boxes in an interactive browser 3D viewport.
- [ ] Render accurate MeshPart, wedge, and CSG geometry.
- [ ] Add preview-session cleanup and configurable resource budgets.
- [x] Add end-to-end tests for upload, parsing, and inspection; browser WebGL rendering remains a manual visual check.

## Out of scope initially
- Full-place RBXL / RBXLX loading.
- Automatic Luau-to-GDScript translation.
- Complete Roblox engine parity.
