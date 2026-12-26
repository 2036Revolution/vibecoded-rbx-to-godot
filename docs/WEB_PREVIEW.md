# Web Preview Architecture

## Goal

Provide a browser-based testing surface for this project's Roblox-compatible runtime. A user uploads an RBXM or RBXMX model and can inspect its Roblox-style Instance hierarchy and, as support is implemented, view and interact with it in a 3D preview.

This is a preview/testing interface for this project, not a second independent Roblox converter.

## Architecture decision

Use a thin browser client backed by the same project-owned compatibility core.

- **Browser client:** upload controls, import progress, Instance tree, property/diagnostic panels, and a 3D viewport.
- **Runtime service:** a self-hostable service that receives an uploaded model, validates it, invokes the project's importer/runtime, and returns structured preview data or a preview session.
- **Compatibility core:** remains in this repository. Import rules, Roblox class/property handling, Luau behavior, and Godot adapters must not be reimplemented independently in JavaScript.
- **Deployment:** keep the service self-hostable. A hosted public instance can be added later, but the project must not depend on one provider.

The current native Luau GDExtension is a desktop/server native library. It cannot simply be loaded by an ordinary browser page. Do not ship the macOS dylib to the browser or pretend it is a WebAssembly build. If a browser-native runtime is evaluated later, it must be built deliberately for WebAssembly and share the same tested source and semantics where practical.

## Implemented first milestone (RBXM/RBXMX inspection)

The `web-preview/` directory now contains a self-hostable Node.js service, a browser upload page with progress, an Instance tree, a stored-property inspector, a lazy-loaded Explorer, a Three.js instanced viewport for Block, Ball, Cylinder, and WedgePart geometry, and an adapter around the MIT-licensed `rbxm-parser@1.1.4` package. The service accepts binary `.rbxm` and XML `.rbxmx` uploads. It does not execute scripts. Automated tests cover model serialization and a generated RBXM parser round-trip; the GitHub Actions workflow is responsible for validating the dependency and tests.

The service currently parses in its own Node.js process and has configurable upload and Instance-count limits. The browser expands Explorer branches on demand, paginates large child lists, and batches preview boxes with instanced rendering to reduce DOM and draw-call overhead. It is intended for local/trusted self-hosting, not direct public exposure. Add process isolation, authentication, rate limiting, parser hardening, and a TLS reverse proxy before exposing it to untrusted users.

## First usable milestone

1. Accept RBXM and RBXMX files in the browser.
2. Upload them to the runtime service with progress and clear errors.
3. Parse the model and preserve class names, hierarchy, properties, attributes, and references.
4. Display the Instance tree and selected object's properties.
5. Render the supported subset of Parts and basic geometry in a 3D viewport.
6. List unsupported classes and properties rather than silently dropping them.

The first milestone is an inspection preview, not full Roblox compatibility. Script execution, networking, physics parity, and complete asset dependency resolution are later work.

## Resource and safety policy

"Unrestricted" should mean avoiding arbitrary tiny browser-only limits, not promising infinite resources.

- Process large models on the service rather than requiring the browser to hold every asset and decoded texture at once.
- Stream import progress and preview data; load geometry and textures progressively.
- Keep the Instance tree usable without loading every texture.
- Allow the viewer to unload and release a preview session.
- Enforce configurable per-session memory, CPU, upload-size, and execution budgets on hosted deployments. Self-hosters may tune these limits to their hardware.
- Never execute uploaded Luau automatically. Scripts remain disabled during import and inspection.
- Before any user-controlled Luau execution is enabled, implement instruction/time and memory limits, capability restrictions, isolation, and explicit user consent.
- Do not bypass Roblox permissions or fetch private or restricted assets.

## Hosting and portability

The runtime service must be separable from the browser client and documented for self-hosting. Avoid making the initial design depend on a paid hosting provider, a specific database, or a permanent public endpoint. A hosted demo can be deployed after the import pipeline and security model are real.

## Current blockers

- Binary RBXM and XML RBXMX parsing, browser hierarchy/property inspection, and a basic Part-box viewport are implemented.
- The DataModel and Luau native extension are still early foundations.
- Godot backend adapters for Parts and model rendering do not exist yet; the browser viewport is a preview-only renderer.
- The native Luau GDExtension has compiled, loaded in headless Godot 4.3, and passed its Luau smoke test in GitHub Actions. The DataModel smoke test is being added to that CI workflow.

The RBXM/RBXMX inspection preview and basic Part-box viewport are implemented, with automated binary parser round-trip, XML parser, and HTTP upload tests. The renderer supports Block, Ball, Cylinder, and WedgePart primitives. MeshParts, CornerWedgeParts, and unions are still approximated as boxes, not their true geometry. Studio Lite is a research reference for browser-side rendering, Explorer/property workflows, and asset diagnostics; its README explicitly excludes its mesh parser, FlyCamera, downloaded assets, and Roblox-owned UI assets from its MIT license, so none of those files are copied. Asset resolution, accurate MeshPart/CSG geometry, script execution, and the Godot bridge remain pending.
