# Architecture

## Core rule: preserve Roblox identity

The runtime must not treat conversion to Godot nodes as the source of truth. Roblox objects remain Roblox-style Instances in an independent DataModel. Godot nodes and resources are backend representations used to display or simulate those objects.

This separation is intended to prevent a rendering or physics limitation from destroying original Roblox class names, properties, hierarchy, attributes, references, or script-visible behavior.

## Layers

### 1. DataModel

An engine-independent object graph representing Roblox Instances.

Each Instance should eventually retain:
- Original Roblox class name.
- Name and parent/child relationships.
- Properties with Roblox-compatible value types.
- Attributes and tags.
- References to other Instances.
- Signals/events and connection state.
- Source metadata and unsupported properties.

The DataModel should be usable by Luau without requiring every Instance to be a Godot Node.

### 2. Luau runtime and bridge

Embed Luau and expose a controlled bridge to the DataModel. The bridge must define value conversion, object lifetime, script scheduling, errors, and event delivery.

Do not translate Luau source into GDScript. The goal is to execute Luau and implement Roblox APIs that scripts depend on.

The exact GDExtension or binding dependency is not selected yet. Evaluate existing projects and test macOS builds before committing to one.

### 3. Roblox API compatibility

Implement APIs in small groups with automated tests. Early candidates include:
- Instance construction and lookup: Instance.new, FindFirstChild, WaitForChild, GetChildren, GetDescendants.
- Parent and ancestry behavior.
- Signals and connections.
- Core Roblox datatypes such as Vector3, CFrame, Color3, UDim2, and Enum.
- A small initial set of services, expanded only as implementations become reliable.

Do not expose an API as supported merely because a method name exists. Track behavioral compatibility and known differences.

### 4. Godot backend

Godot is the platform backend for rendering, physics, audio, input, and windowing. Backend adapters observe or consume DataModel state and produce the required Godot representation.

A backend node is not a replacement for the Roblox Instance. Changes made by scripts must flow through the adapter, and supported Godot-side interactions must update the DataModel through defined rules.

### 5. Asset pipeline

Initial supported inputs:
- Local RBXM files.
- Local RBXMX files.
- Publicly accessible Roblox model asset IDs, where Roblox permits unauthenticated retrieval.

The parser should preserve unknown classes and properties as far as the file format allows. Asset retrieval must respect permissions and must not bypass private or restricted access.

External mesh, image, texture, audio, and other dependencies need a resolver with caching, size limits, and clear failure reporting. Never silently replace a missing asset with an unrelated one.

### 6. Classic materials

Support the pre-2022 Roblox material system as a compatibility target. Material behavior and appearance should be represented independently of any single renderer.

Do not assume that modern Godot defaults reproduce classic Roblox materials. Test material scale, tiling, color tinting, roughness/metalness, transparency, and surface behavior.

Do not redistribute proprietary Roblox material textures unless their use and distribution are authorized. Prefer user-provided assets, permitted source assets, or independently generated compatible approximations.

## Initial scene

scenes/runtime.tscn contains only organizational roots for the DataModel, services, and rendered world. These are scaffolding, not a functioning Roblox engine.

## Dependency selection gates

Before adding a third-party runtime or parser:
1. Inspect the current upstream repository and its actual license.
2. Confirm Godot 4 and macOS compatibility.
3. Build and run a minimal proof of concept.
4. Record required attribution and modifications.
5. Add tests and pin a known-good version or commit.

## Findings from the first dependency review

- **GodotLuau** is a substantial C++ GDExtension and a useful API reference. Its upstream README lists Godot 4.3+, prebuilt Windows/Linux binaries, and source compilation for macOS. We must test an Apple Silicon build before choosing it as our base.
- **rblx-godot** is a smaller Rust GDExtension that already includes a Luau VM and scheduler, but its README explicitly marks many Roblox-facing features as TODO. It is a candidate for a minimal VM proof of concept, not a ready-made Roblox runtime.
- **Kubaria** demonstrates a broad clean-room Roblox API implementation, but its current documented workflow is Linux-oriented and builds a custom Godot fork. It is best treated as an architectural reference for this macOS-first project.
- **rbxm-parser-ts** can read binary RBXM and documents asset-ID loading for models distributed freely on Creator Hub, but it is TypeScript and does not support RBXMX/XML according to its README.
- **rbxm-rs** is a Rust binary model reader. Its README lists XML support as unfinished and its license is dual MIT/Apache-2.0.

These constraints mean we should not select or vendor a dependency solely because it looks promising on GitHub. The first technical experiment should establish which Luau binding can build and execute on the user's Apple Silicon Mac.
