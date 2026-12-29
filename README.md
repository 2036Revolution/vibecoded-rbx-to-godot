> ⚠️ **VIBE-CODED PROJECT — NOT RECOMMENDED FOR USE**
>
> This repository was created with AI-assisted/vibe coding. Its code may contain bugs, security vulnerabilities, incomplete implementations, or untested functionality. It has not necessarily undergone independent security or quality review. Use at your own risk. **Not recommended for production or critical projects.**

---

# VibeCoded RBX to Godot

**An experimental, vibe-coded Roblox compatibility runtime for Godot, powered by Luau.**

This project aims to run Roblox-style instances and Luau scripts inside Godot while preserving Roblox's data model and behavior as closely as practical. It is not a destructive one-click converter that rewrites Roblox projects into unrelated Godot scenes or GDScript.

> **Development disclosure:** This is a vibe-coded / AI-assisted open-source project. Generated code and documentation require human review, testing, security checks, and license review. Compatibility is experimental and must not be assumed until demonstrated by tests.

## Project direction

- Preserve Roblox instance class names, properties, hierarchy, attributes, and references.
- Execute original Luau scripts through an embedded Luau runtime; do not translate them into GDScript.
- Provide Roblox-like APIs and services incrementally.
- Use Godot as the rendering, physics, audio, and platform backend through adapters.
- Load supported Roblox models from RBXM / RBXMX files and publicly accessible asset IDs.
- Reproduce classic Roblox materials from the pre-2022 material system where feasible.
- Keep original asset identifiers and metadata instead of silently discarding unsupported content.

## Explicit non-goals for the initial scope

- Full-place RBXL / RBXLX importing. Large place files are out of the initial scope.
- Using Luau-to-GDScript translation as the engine's execution model; the optional experimental browser translator is separate from the runtime.
- Claiming complete Roblox engine compatibility.
- Bypassing Roblox permissions, private-asset restrictions, or authentication.
- Bundling proprietary Roblox assets without permission.

## Current status

The initial DataModel scaffold is committed. A first native GDExtension implementation has now been added under `native/`. It embeds the official Luau compiler and VM, exposes a `LuauRuntime` class to Godot, captures `print()`, and returns syntax/runtime errors. The native extension has been built, loaded by headless Godot 4.3, and passed its Luau smoke test in GitHub Actions on a macOS arm64 runner. The separate DataModel smoke test is now included in CI as an additional validation step.

This is only a VM proof of concept. It does not yet expose Roblox globals such as `game`, `workspace`, or `script`, nor Roblox services, Instance bindings, task scheduling, or asset loading.

## Build the native extension on macOS

Requirements:
- macOS (Apple Silicon is the first target).
- Godot 4.3 or newer.
- Xcode Command Line Tools.
- CMake 3.21 or newer.
- Python 3 and Git.

Install CMake if needed:

```sh
brew install cmake
```

Install Xcode Command Line Tools if needed:

```sh
xcode-select --install
```

From the repository root:

```sh
chmod +x scripts/build_luau_extension.sh
./scripts/build_luau_extension.sh
```

The first build downloads the official `godot-cpp` and `luau` sources and may take several minutes. The resulting library is written to `native/bin/libroblox_luau.dylib`.

Then run the smoke test:

```sh
godot --headless --path . --script res://tests/luau_extension_smoke_test.gd
```

See [the detailed native build guide](docs/LUAU_NATIVE_BUILD.md).

For the language/API compatibility target and implementation status, see the [Roblox Luau → Godot compatibility specification](docs/ROBLOX_LUAU_GODOT_COMPATIBILITY.md). For dedicated system-by-system coverage—including characters, avatars, animation, tools, effects, audio, input, networking, and services—see the [Roblox Systems Compatibility Checklist](docs/ROBLOX_SYSTEMS_COMPATIBILITY_CHECKLIST.md). For the callable Luau function inventory and Godot-side implementation mappings, see the [Luau Function → Godot Script Compatibility Reference](docs/LUAU_FUNCTION_TO_GODOT_MAPPING.md). For method-by-method reference pages with Luau examples and Godot compatibility requirements, see the [Roblox API Reference Wiki](docs/api/README.md). For an optional, approximate AI-assisted Roblox Luau → GDScript conversion prompt, see [the conversion prompt](docs/prompts/ROBLOX_TO_GDSCRIPT_CONVERTER.md). For a small offline, line-by-line translator with color-coded results and a Godot 4.3 documentation-backed mapping policy, open the [Luau → GDScript Translator](https://2036revolution.github.io/vibecoded-rbx-to-godot/translator.html), see [its guide](web-preview/TRANSLATOR.md), and review the [Godot translator reference](docs/GODOT_TRANSLATOR_REFERENCE.md). The translator is separate from the runtime and does not change the project\u2019s primary goal of executing original Luau.

## Planned compatibility layers

1. **Roblox DataModel** — an engine-independent representation of Instances, properties, parent/child relationships, attributes, and references.
2. **Luau runtime** — embedded Luau execution and a bridge between Luau values and the DataModel.
3. **Roblox API surface** — Instance methods, signals/events, datatypes, and services implemented in tested increments.
4. **Godot backend** — adapters that render and simulate Roblox objects without replacing their Roblox identity.
5. **Asset pipeline** — RBXM/RBXMX parsing, public asset retrieval where permitted, dependency resolution, and caching.
6. **Classic material support** — pre-2022 Roblox material behavior and appearance, with careful separation of implementation code from copyrighted source assets.

## Asset access and privacy

The target is to support publicly accessible Roblox assets without requiring the user to provide a personal Roblox API key. Availability depends on Roblox's current asset-delivery behavior and the asset's permissions. Private, restricted, moderated, or otherwise inaccessible assets will not be bypassed. The project must not ask users to commit API keys, cookies, or other credentials.

Downloaded Roblox assets should be cached temporarily on each player's own device (native OS cache or browser origin storage), not permanently copied into the project or a central asset bucket. Clients should have a Clear Asset Cache control; clearing it removes cached copies, not source asset IDs or imported models. Browser storage may be evicted by the browser at any time. Direct retrieval remains subject to Roblox delivery permissions, authentication requirements, and browser CORS restrictions.

## Platform plan

- First development and testing target: **macOS**.
- Future targets: Windows and Linux, subject to the selected Luau integration and Godot backend.
- Initial GDExtension API baseline: Godot 4.3; this will be validated against the user's installed Godot version.

## Existing projects and attribution

This project studies prior work rather than copying another complete engine:
- [Kubaria](https://github.com/ermak-dev/kubaria) — broad Roblox-compatible engine architecture.
- [GodotLuau](https://github.com/Pimpoli/GodotLuau) — useful reference for Luau integration and Roblox-style APIs.
- [rblx-godot](https://github.com/rblx-godot/rblx-godot) — Rust GDExtension and Luau scheduler reference.
- [rbxm-parser-ts](https://github.com/fiveman1/rbxm-parser-ts) and [rbxm-rs](https://github.com/CraftSpider/rbxm-rs) — parser research references.

**Selected foundations:** the official [Luau VM](https://github.com/luau-lang/luau) (MIT) and official [godot-cpp GDExtension bindings](https://github.com/godotengine/godot-cpp) (MIT). The project builds its own small extension around them. See [the integration decision](docs/LUAU_INTEGRATION.md) and [third-party notices](THIRD_PARTY_NOTICES.md).

## Security status

The current VM proof of concept does not expose Godot or network APIs, but it does not yet enforce instruction/time or memory quotas. Run only trusted scripts. A production script runtime must add resource limits and explicit capability controls before executing untrusted content.

## Contributing

Early contributions should focus on small, testable compatibility units. Every implemented Roblox behavior should have tests and a note describing known differences from Roblox. Do not commit credentials or proprietary Roblox asset files.

## License

The project code is intended to use the MIT License. Third-party dependencies and assets retain their own licenses; see LICENSE and THIRD_PARTY_NOTICES.md.


## Browser-based model preview

The browser preview in `web-preview/` supports `.rbxm` and `.rbxmx` model inspection, an Instance Explorer, property display, and an interactive 3D preview. A browser-only GitHub Pages build is being added at https://2036revolution.github.io/vibecoded-rbx-to-godot/; enable Pages once in repository Settings → Pages → GitHub Actions to publish it. The viewport now renders Block, Ball, Cylinder, and WedgePart primitives; MeshParts, CornerWedgeParts, and unions remain approximate. Files are parsed locally in the visitor's browser and are not uploaded. A separate Node.js 22 self-hosted version remains available. MeshParts, wedges, and unions are approximate boxes; accurate mesh/CSG rendering, asset resolution, and the Godot runtime bridge remain future work. See [the web preview guide](web-preview/README.md), [architecture](docs/WEB_PREVIEW.md), and [roadmap](docs/ROADMAP.md).


## Official Roblox and Luau documentation sources

The compatibility target is researched against the official [Roblox Engine API Reference](https://create.roblox.com/docs/reference/engine), including its linked class, datatype, enum, global, and library pages. The [Engine API documentation index](https://create.roblox.com/docs/reference/engine/llms.txt) helps navigate the full reference hierarchy. Other primary sources include [Roblox Creator Hub](https://create.roblox.com/docs/), [Roblox](https://www.roblox.com/), [Luau documentation](https://luau.org/), and the [official Luau source repository](https://github.com/luau-lang/luau). The Luau source tree, its compiler/VM/analysis subsystems, build targets, tests, and the remaining Godot integration work are mapped in [the official Luau upstream source guide](docs/LUAU_UPSTREAM_SOURCE_MAP.md).

These are research and compatibility references, not claims of affiliation or endorsement. Roblox and Luau are trademarks of Roblox Corporation. This is an independent project and is not affiliated with or endorsed by Roblox Corporation. See [third-party notices and research references](THIRD_PARTY_NOTICES.md) for attribution and dependency status.


## Complete Roblox/Luau API documentation

The documentation now includes generated inventories of the Roblox engine classes/members, Roblox datatypes, and Luau globals/standard libraries:
- [Complete Roblox Engine API Catalogue](docs/GENERATED_ROBLOX_API_CATALOG.md)
- [Roblox Datatype API Catalogue](docs/GENERATED_ROBLOX_DATATYPE_CATALOG.md)
- [Luau Globals and Libraries](docs/GENERATED_LUAU_GLOBALS_AND_LIBRARIES.md)
- [Detailed API examples](docs/api/README.md)

These are API inventories and compatibility targets; each member still needs runtime implementation and conformance tests.
