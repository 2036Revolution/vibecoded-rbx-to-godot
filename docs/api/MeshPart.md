# MeshPart

**Roblox class:** `MeshPart`  
**Inheritance:** `Instance → PVInstance → BasePart → TriangleMeshPart → MeshPart`  
**Purpose:** A BasePart whose shape is supplied by a custom 3D mesh and whose collision geometry is associated with that mesh.

> **Compatibility status:** This page is a research and implementation specification. The mappings below are targets, not proof that the project currently loads Roblox MeshParts accurately. The browser preview currently uses approximate boxes for MeshParts; accurate mesh rendering, asset resolution, and collision are future work.

## Quick guide

**Use it when:** You need a Roblox part with a custom shape, imported model geometry, a texture, and physics/collision.

**Roblox Luau — find and inspect a MeshPart:**
```lua
local meshPart = workspace:WaitForChild("MyMesh")

print(meshPart:IsA("MeshPart"))
print(meshPart.MeshId)
print(meshPart.TextureID)
print(meshPart.DoubleSided)
```

**Roblox Luau — remove its classic texture:**
```lua
local meshPart = workspace:WaitForChild("MyMesh")
meshPart.TextureID = ""
```

**Godot 4 — basic native visual representation (illustrative only):**
```gdscript
var mesh_instance := MeshInstance3D.new()
mesh_instance.mesh = load("res://models/example_mesh.glb")

var body := StaticBody3D.new()
body.add_child(mesh_instance)
```

**Remember:** A MeshPart is still a Roblox `BasePart`. It is not just a decorative mesh. Its transform, size, anchoring, collision flags, material, physics, hierarchy, and signals must remain available through the Roblox compatibility API.

## Full guide

## What a MeshPart is

A `MeshPart` is a physically simulated custom mesh. Unlike legacy mesh objects such as `SpecialMesh`, it is itself a part and does not need to be parented under a separate BasePart to provide its geometry.

A mesh is made from vertices, edges, and faces. The visual mesh and the collision geometry are related, but they are not necessarily identical. Roblox exposes fidelity settings that control how the mesh is rendered and how its physical collision shape is generated.

A MeshPart inherits the common behavior of BasePart. This includes its Roblox identity and hierarchy, CFrame, Size, Anchored, CanCollide, CanTouch, CanQuery, material, color, transparency, reflectance, physical properties, velocities, and applicable events. Implementing only the mesh display is therefore not a complete MeshPart implementation.

## Creating and importing meshes in Roblox

Meshes are generally authored in a 3D modeling tool such as Blender or Maya, then imported into Roblox as MeshParts. Roblox also provides mesh assets through the Creator Store, subject to asset permissions and availability.

A mesh asset may include geometry, UV coordinates, and associated texture information. PBR material maps can be supplied using a `SurfaceAppearance` child or supported material features. A classic `TextureID` is not a universal replacement for PBR material maps.

For this project, preserve the original asset identifier and import metadata. Do not assume every asset ID is publicly retrievable, and do not bypass private-asset permissions or authentication.

## Important MeshPart properties

| Roblox property | Meaning | Godot compatibility target |
|---|---|---|
| `MeshId` | Content ID for the mesh; reads the mesh content reference. It is not freely writable by ordinary scripts at runtime. | Preserve the Roblox content reference. Resolve it through the asset pipeline into an imported Godot mesh resource. Do not expose a fake writable property. |
| `MeshContent` | Mesh content used by the MeshPart. | Preserve content identity and imported resource metadata separately. |
| `TextureID` | Classic texture content reference; an empty string removes that texture. | Resolve to a texture/material resource while retaining the original ID. |
| `TextureContent` | Texture content applied to the mesh. | Preserve the content reference and map it to the appropriate material texture slot. |
| `DoubleSided` | Controls whether both polygon faces are rendered. | Configure material culling to disabled/two-sided rendering. Check per-surface materials and imported material overrides. |
| `RenderFidelity` | Controls mesh rendering detail. | Implement an LOD policy using Godot mesh LODs or distance-based resource selection. Do not claim identical Roblox distance thresholds without tests. |
| `HasSkinnedMesh` | Engine-reported indicator that the mesh contains skinning data; not a normal user-set property. | Detect imported skinning data and preserve the read-only status in the Roblox API. |
| `CollisionFidelity` | Inherited mesh collision fidelity setting. | Select an appropriate Godot collision representation or custom decomposition. |
| `FluidFidelity` | Inherited fluid/aerodynamic geometry fidelity setting. | Preserve as data until a compatible fluid/physics implementation exists. |
| `MeshSize` | Inherited mesh dimensions information. | Preserve Roblox-facing dimensions and validate imported mesh bounds/scale. |

Some properties and content members have security or read/write restrictions. The runtime must follow the current Roblox API reference rather than assuming that a property can be changed because Godot can replace a resource.

## Collision fidelity

The rendered mesh should not automatically be used as the collision shape in every situation. Roblox offers multiple collision fidelity modes, with different accuracy and performance trade-offs.

| Roblox mode | General intent | Godot-side strategy |
|---|---|---|
| `Box` | Simple bounding box. | `BoxShape3D` based on the correct local bounds. |
| `Hull` | One convex hull around the mesh. | `ConvexPolygonShape3D` or a generated convex collision shape. |
| `Default` | Roblox-generated approximate collision, supporting some concavity. | A generated decomposition or documented approximation; do not silently substitute a box. |
| `PreciseConvexDecomposition` | More detailed convex decomposition for complex geometry. | Multiple convex collision shapes, subject to Godot physics limits and performance tests. |
| `Tunable` | Decomposition with adjustable precision controls. | Preserve tuning data; implement only when the asset pipeline and physics backend can honor it. |

Godot's `ConcavePolygonShape3D` is intended for static collision and is not a drop-in solution for a moving, dynamic Roblox MeshPart. Dynamic bodies generally need convex collision shapes or a compound set of convex shapes. The adapter must choose a valid body/collision combination based on Anchored state and assembly behavior.

**Do not use a box as the permanent fallback without reporting it.** If mesh collision generation fails, retain the Roblox Instance and its source data, show a clear representation warning, and make the fallback status visible.

## Rendering, materials, and textures

A reasonable Godot visual backend is:

- `MeshInstance3D` for the imported mesh.
- A Godot `Mesh` resource such as an imported `ArrayMesh` for geometry.
- One or more materials for surface appearance.
- A collision body and collision shapes managed separately from the visual mesh.

The adapter must preserve mesh surface/material slot assignments. It must not flatten every surface into one material if the source mesh has multiple materials.

Support should be planned for:

1. Classic `TextureID` textures and UV mapping.
2. `SurfaceAppearance` PBR maps, including color/albedo, normal, roughness, and metalness data where present.
3. Material and MaterialVariant behavior where supported.
4. Transparency, color tint, and inherited BasePart visual properties.
5. Double-sided rendering.
6. Mesh scale, pivot, local origin, and coordinate conversion.

A texture image alone is not enough to reproduce a mesh. Correct UV coordinates, surface assignments, material settings, and asset dependencies are also needed.

## Skinning and deformation

Some MeshParts contain skeletal skinning data. Roblox exposes `HasSkinnedMesh` as an engine-managed indicator; it is not a property scripts should set directly.

The importer should detect skeletons, bones/joints, vertex weights, and bind data. Godot may represent these through `MeshInstance3D`, `Skeleton3D`, and `BoneAttachment3D`, but Roblox joint naming, connected-part skinning, Bone instances, Motor6D behavior, and animation updates require explicit compatibility logic.

Do not treat a skinned MeshPart as a static mesh if the source contains deformation data. If the importer cannot preserve skinning, keep the source metadata and report the limitation.

## Changing mesh content

The mesh content and collision geometry must remain synchronized. Roblox does not allow ordinary scripts to freely assign a new `MeshId` at runtime as if it were a normal string property.

Roblox provides `AssetService:CreateMeshPartAsync()` to create a MeshPart from mesh content with selected fidelity options. `MeshPart:ApplyMesh()` copies mesh-related content and geometry from another MeshPart, including its texture content and fidelity/size data.

Example:

```lua
local source = workspace:WaitForChild("SourceMesh")
local target = workspace:WaitForChild("TargetMesh")

target:ApplyMesh(source)
```

The compatibility implementation must validate the argument type and update visual mesh data, texture/material data, collision geometry, and related fidelity properties as one coordinated operation. Updating only the visible mesh while leaving stale collision geometry is incorrect.

## Godot representation architecture

A MeshPart should be represented by a Roblox-side Instance object plus a backend assembly. A possible backend layout is:

```text
MeshPart compatibility object (authoritative Roblox data)
└── Godot backend assembly
    ├── StaticBody3D or RigidBody3D (selected by physics state)
    │   └── CollisionShape3D (one or more shapes)
    └── MeshInstance3D
        └── Imported Mesh resource + surface materials
```

This is a conceptual layout, not a required literal scene tree. The implementation may use helper nodes or custom physics adapters. Luau scripts must still receive a Roblox `MeshPart`, not a raw `MeshInstance3D`.

### Required behavior

1. Preserve `MeshPart` class identity and `IsA("BasePart")` inheritance.
2. Preserve all inherited BasePart properties and lifecycle behavior.
3. Preserve mesh and texture content IDs even if downloading or decoding fails.
4. Resolve assets only when permitted and available.
5. Import geometry with correct axes, scale, origin, normals, UVs, and material slots.
6. Generate collision separately using the selected fidelity mode.
7. Choose static/dynamic physics behavior from Anchored and assembly state.
8. Support DoubleSided and rendering fidelity behavior.
9. Detect and preserve skinning data where present.
10. Keep visual, collision, and Roblox-side properties synchronized.
11. Clone, destroy, reparent, serialize, and reload MeshParts without losing source metadata.
12. Report unsupported formats, inaccessible assets, and collision-generation failures clearly.

## Common incorrect shortcuts

- **Replacing every MeshPart with a box:** loses the defining custom geometry.
- **Using only MeshInstance3D:** provides visuals but not BasePart physics, collision, or Roblox API behavior.
- **Using only a collision mesh:** does not reproduce the visible mesh or materials.
- **Assuming TextureID contains every material map:** ignores PBR SurfaceAppearance data.
- **Assuming all MeshIds can be changed at runtime:** ignores Roblox write restrictions and mesh/collision synchronization.
- **Using concave collision on every dynamic body:** may be unsupported or physically unsuitable in Godot.
- **Dropping skinning data:** breaks animated/deforming meshes.
- **Discarding asset IDs after import:** prevents reliable reload, re-resolution, and source traceability.

## Testing checklist

A MeshPart implementation is not complete until tests cover:

- [ ] MeshPart class identity and BasePart inheritance.
- [ ] Correct mesh import, vertex geometry, normals, UVs, and bounds.
- [ ] Multiple surface/material slots.
- [ ] Classic textures and PBR SurfaceAppearance assets.
- [ ] Double-sided rendering.
- [ ] Mesh scale, pivot, CFrame, and coordinate conversion.
- [ ] Each supported collision fidelity mode.
- [ ] Anchored and unanchored physics behavior.
- [ ] CanCollide, CanTouch, and CanQuery behavior.
- [ ] Mesh and collision updates through ApplyMesh-like behavior.
- [ ] Skinning and animation, or an explicit unsupported warning.
- [ ] Missing, private, malformed, or unsupported asset handling.
- [ ] Clone, reparent, destroy, save, and reload.
- [ ] Luau scripts reading and writing the documented properties with Roblox-compatible restrictions.

## Related classes and APIs

- [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart)
- [TriangleMeshPart](https://create.roblox.com/docs/reference/engine/classes/TriangleMeshPart)
- [Part](https://create.roblox.com/docs/reference/engine/classes/Part)
- [SurfaceAppearance](https://create.roblox.com/docs/reference/engine/classes/SurfaceAppearance)
- [AssetService:CreateMeshPartAsync()](https://create.roblox.com/docs/reference/engine/classes/AssetService#CreateMeshPartAsync)
- [MeshPart:ApplyMesh()](https://create.roblox.com/docs/reference/engine/classes/MeshPart#ApplyMesh)
- [CollisionFidelity enum](https://create.roblox.com/docs/reference/engine/enums/CollisionFidelity)

## Official references

- [Roblox Creator Hub — MeshPart class](https://create.roblox.com/docs/reference/engine/classes/MeshPart)
- [Roblox Creator Hub — Meshes](https://create.roblox.com/docs/parts/meshes)
- [Roblox Creator Hub — CollisionFidelity](https://create.roblox.com/docs/reference/engine/enums/CollisionFidelity)
- [Godot — MeshInstance3D](https://docs.godotengine.org/en/stable/classes/class_meshinstance3d.html)
- [Godot — ArrayMesh](https://docs.godotengine.org/en/stable/classes/class_arraymesh.html)
- [Godot — CollisionShape3D](https://docs.godotengine.org/en/stable/classes/class_collisionshape3d.html)
- [Godot — ConvexPolygonShape3D](https://docs.godotengine.org/en/stable/classes/class_convexpolygonshape3d.html)
- [Godot — ConcavePolygonShape3D](https://docs.godotengine.org/en/stable/classes/class_concavepolygonshape3d.html)

This page is an independent compatibility specification. It is not affiliated with or endorsed by Roblox. All Godot mappings require implementation and runtime verification before being described as compatible.
