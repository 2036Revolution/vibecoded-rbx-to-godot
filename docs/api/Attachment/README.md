# Attachment

> **Compatibility status:** Planned specification only. This page does not claim that Attachment behavior is implemented in the runtime. Mark a behavior Implemented only after the corresponding automated tests pass against the pinned Roblox API version.

## Quick guide

An `Attachment` is a named, scriptable point and orientation frame inside a Roblox hierarchy. It is not a physical part. Its local offset is represented by `CFrame`; its world transform is represented by `WorldCFrame`.

Attachments are used as precise endpoints for constraints and as emission/origin points for effects and other systems. A correct importer must preserve the Attachment Instance itself, its parent/reference relationships, and its transforms—not merely bake its position into a connected part.

## Core transform properties

| Property | Meaning | Compatibility requirement |
|---|---|---|
| `CFrame` | Local position and orientation offset | Preserve as the authoritative local transform. |
| `Position` | Local positional component | Keep synchronized with `CFrame`. |
| `Orientation` | Local orientation in Roblox's documented Z, X, Y rotation order | Preserve the API's conversion semantics; do not substitute Godot Euler ordering. |
| `WorldCFrame` | World-space position and orientation | Compute through the supported ancestor transform chain; setting it converts back to local space. |
| `WorldPosition` | World-space position | Setting it updates the local position while preserving the expected orientation. |
| `WorldOrientation` | World-space orientation | Preserve Roblox orientation conversion semantics. |

`CFrame` and `Position`/`Orientation` are related views of the same local transform. Updating one representation must update the others consistently. World-space values are derived from the parent/ancestor transform chain; they must not be stored as permanently independent transforms.

If there is no applicable ancestor `PVInstance` or `Attachment`, Roblox documents `CFrame` and `WorldCFrame` as equivalent.

## Axis properties

| Property | Meaning |
|---|---|
| `Axis` | Local X axis, as a unit `Vector3`. |
| `SecondaryAxis` | Local Y axis, as a unit `Vector3`. |
| `WorldAxis` | X axis expressed in world space. |
| `WorldSecondaryAxis` | Y axis expressed in world space. |

The local and world axis pairs must remain orthogonal and normalized. Setting `Axis` or `SecondaryAxis` follows Roblox's projection behavior; do not blindly store non-orthogonal input vectors. World-axis setters convert the supplied direction into the local parent frame and update the corresponding local axis.

The `Visible` boolean controls the in-experience debug visualization of the Attachment. It must not be confused with editor-only constraint overlays.

## Parenting and hierarchy

Preserve the Attachment as a first-class DataModel Instance with its own name, attributes, tags, children, parent, and lifecycle.

Its frame is relative to the supported ancestor frame: a `PVInstance`/part, `Bone`, or another `Attachment`. Nested Attachment transforms compose through the hierarchy. Reparenting changes the ancestor frame and therefore changes the resulting world transform; it must not silently discard the stored local offset.

Attachments remain individually addressable and must survive RBXM/RBXMX import, cloning, serialization, and round-tripping. Do not convert them into anonymous Godot marker nodes that scripts cannot find through Roblox-style Instance lookup.

## Constraints and other consumers

Many constraints refer to Attachment Instances through `Attachment0` and `Attachment1`. Resolve these as object references, not names or copied coordinates. A constraint must use the full Attachment frame—including orientation—not only its position.

Attachments can also provide the origin for effects and emitters, including ParticleEmitter, lights, and audio emitters. Their use is not limited to physics.

For the weld system:

- Keep `Weld.Part0`/`Part1` and `C0`/`C1` semantics distinct from attachment-based constraint endpoints.
- Keep `WeldConstraint` distinct from attachment-based constraints.
- Preserve attachment identity even if the relevant Godot backend object cannot currently be created.
- When an endpoint is moved, reparented, disabled, or destroyed, update or deactivate dependent backend constraints safely.

## Deprecated and versioned members

The Roblox API has deprecated Attachment helper methods such as `GetAxis`, `GetSecondaryAxis`, `SetAxis`, and `SetSecondaryAxis`; the corresponding properties are the preferred interface. Legacy `Rotation` and `WorldRotation` members are also deprecated in favor of `Orientation` and `WorldOrientation`.

Do not silently erase deprecated members from imported files or scripts. Preserve the pinned API dump's exact class/member metadata and expose compatibility behavior according to the project's selected Roblox API version. Hidden or non-replicated metadata does not automatically mean a property is irrelevant to local script compatibility.

## Godot backend guidance

Use a dedicated transform-bearing Node3D/backend adapter for each Attachment, while keeping the Roblox DataModel object authoritative. Synchronize its local transform from Roblox `CFrame`; derive world transforms through the Godot parent chain only when the coordinate-system conversion is correct.

Keep Roblox and Godot coordinate conventions explicit. Convert handedness, axis direction, and rotation representation at a single well-tested boundary. Never assume that copying Euler angles between engines preserves orientation.

Constraint adapters should bind to the Attachment's full world frame and rebuild when either endpoint's parent, transform, or lifecycle changes. Rendering/debug visibility should be optional and must not affect physics.

## Conformance tests required before marking Implemented

- [ ] Local `CFrame` produces the correct local and world transform.
- [ ] `Position` and `Orientation` remain synchronized with `CFrame`.
- [ ] Parent translation and rotation update world properties correctly.
- [ ] Setting `WorldCFrame` or `WorldPosition` converts correctly into local space.
- [ ] Nested Attachments compose transforms correctly.
- [ ] Reparenting preserves the local offset and updates the world transform.
- [ ] `Axis` and `SecondaryAxis` remain normalized and orthogonal after edits.
- [ ] World-axis setters update the corresponding local axes correctly.
- [ ] `Visible` affects only the debug visualization.
- [ ] Attachment references used by constraints resolve to the exact Instance.
- [ ] Effects/emitter origins use the Attachment frame rather than the parent part center.
- [ ] Clone, serialize, import, reparent, and destroy operations preserve references and lifecycle.
- [ ] Deprecated members follow the pinned API-version compatibility policy.

## Official references

- [Roblox Attachment class](https://create.roblox.com/docs/reference/engine/classes/Attachment)
- [Roblox mechanical constraints](https://create.roblox.com/docs/physics/mechanical-constraints)
- [Roblox CFrame datatype](https://create.roblox.com/docs/reference/engine/datatypes/CFrame)
