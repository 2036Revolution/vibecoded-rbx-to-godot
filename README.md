# VibeCoded RBX to Godot

**An experimental, vibe-coded Roblox compatibility runtime for Godot, powered by Luau.**

This project aims to run Roblox-style instances and Luau scripts inside Godot while preserving Roblox's data model and behavior as closely as practical. It is not a destructive one-click converter that rewrites Roblox projects into unrelated Godot scenes or GDScript.

> **Development disclosure:** This is a vibe-coded / AI-assisted open-source project. Generated code and documentation require human review, testing, security checks, and license review. Compatibility is experimental and must not be assumed until demonstrated by tests.

## Project direction

- Preserve Roblox instance class names, properties, hierarchy, attributes, and references.
- Execute Luau scripts through an embedded Luau runtime.
- Provide Roblox-like APIs and services incrementally.
- Use Godot as the rendering, physics, audio, and platform backend through adapters.
- Load supported Roblox models from RBXM / RBXMX files and publicly accessible asset IDs.
- Reproduce classic Roblox materials from the pre-2022 material system where feasible.
- Keep original asset identifiers and metadata instead of silently discarding unsupported content.

## Explicit non-goals for the initial scope

- Full-place RBXL / RBXLX importing. Large place files are out of the initial scope.
- Automatically translating Roblox Luau into GDScript.
- Claiming complete Roblox engine compatibility.
- Bypassing Roblox permissions, private-asset restrictions, or authentication.
- Bundling proprietary Roblox assets without permission.

## Planned compatibility layers

1. **Roblox DataModel** — an engine-independent representation of Instances, properties, parent/child relationships, attributes, and references.
2. **Luau runtime** — embedded Luau execution and a bridge between Luau values and the DataModel.
3. **Roblox API surface** — Instance methods, signals/events, datatypes, and services implemented in tested increments.
4. **Godot backend** — adapters that render and simulate Roblox objects without replacing their Roblox identity.
5. **Asset pipeline** — RBXM/RBXMX parsing, public asset retrieval where permitted, dependency resolution, and caching.
6. **Classic material support** — pre-2022 Roblox material behavior and appearance, with careful separation of implementation code from copyrighted source assets.

## Asset access and privacy

The target is to support publicly accessible Roblox assets without requiring the user to provide a personal Roblox API key. Availability depends on Roblox's current asset-delivery behavior and the asset's permissions. Private, restricted, moderated, or otherwise inaccessible assets will not be bypassed. The project must not ask users to commit API keys, cookies, or other credentials.

## Platform plan

- First development and testing target: **macOS**.
- Future targets: Windows and Linux, subject to the selected Luau integration and Godot backend.
- Target Godot 4.x; the precise minimum version will be established after the runtime dependencies are selected and tested.

## Existing projects and attribution

This project will study and, where license-compatible, build on prior work rather than reimplement everything.

Potential references to evaluate:
- [Kubaria](https://github.com/ermak-dev/kubaria) — a broad Roblox-compatible engine built on a custom Godot fork. Its current development workflow is Linux-focused and uses a substantial toolchain.
- [GodotLuau](https://github.com/Pimpoli/GodotLuau) — a C++ GDExtension embedding Luau and implementing a broad Roblox-like API. Its README says macOS requires a source build; prebuilt binaries are listed for Windows and Linux.
- [rblx-godot](https://github.com/rblx-godot/rblx-godot) — a Rust GDExtension with a Luau VM and task scheduler; its README marks many Roblox APIs and engine features as unfinished.
- [rbxm-parser-ts](https://github.com/fiveman1/rbxm-parser-ts) — a TypeScript binary RBXM parser with a public/free Creator Hub asset-ID loading method. Its README says RBXMX/XML is not supported.
- [rbxm-rs](https://github.com/CraftSpider/rbxm-rs) — a Rust binary Roblox model reader; its README lists XML support as unfinished.

**Selected foundations:** the official [Luau VM](https://github.com/luau-lang/luau) (MIT) and official [godot-cpp GDExtension bindings](https://github.com/godotengine/godot-cpp) (MIT). The plan is to build a small project-owned native extension around them, keeping this repository's DataModel as the source of truth. This avoids adopting another complete engine/runtime. The integration is selected architecturally but is **not implemented or tested yet**. See [the decision record](docs/LUAU_INTEGRATION.md) and THIRD_PARTY_NOTICES.md.

## Current status

The initial Godot project scaffold and first DataModel skeleton are committed. The Instance model currently supports basic hierarchy, parent-cycle prevention, lookup, attributes, generic properties, and a small provisional IsA class map. A smoke test has been added but has **not yet been run in Godot**.

No Luau runtime, RBXM parser, Roblox API implementation, asset downloader, or classic material library is claimed to be working yet.

To run the current DataModel smoke test from the repository root with Godot installed:

```sh
godot --headless --path . --script res://tests/datamodel_smoke_test.gd
```

See the roadmap and architecture notes in docs/.

## Contributing

Early contributions should focus on small, testable compatibility units. Every implemented Roblox behavior should have tests and a note describing known differences from Roblox. Do not commit credentials or proprietary Roblox asset files.

## License

The project code is intended to use the MIT License. Third-party dependencies and assets retain their own licenses; see LICENSE and THIRD_PARTY_NOTICES.md.
