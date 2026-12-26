# Roblox Instance to Godot Representation Mapping

> **Status:** Architecture and compatibility reference, not proof of implementation. Every mapping below is a candidate until verified by runtime tests.
>
> **Purpose:** Explain how Roblox Instances retain Roblox identity while Godot nodes, resources, physics bodies, and controls provide their native representation.

## 1. Core rule

The Roblox DataModel is authoritative. A Roblox Instance is never replaced by a Godot Node.

Each supported Instance owns its Roblox class identity, inheritance, Name, Parent, child order, properties, attributes, tags, references, signals, and lifecycle. A class-specific adapter may create one or more Godot objects to render, simulate, play audio, or display UI.

Godot objects are implementation details. Luau scripts continue to see Roblox classes and Roblox-compatible values.

```text
Luau scripts
    ↓ Roblox API bindings
Roblox DataModel / Instance objects (source of truth)
    ↓ class-specific adapters
Godot Nodes + Resources + Physics + Rendering
    ↑ validated backend changes
Roblox property updates
```

Do not expose arbitrary Godot properties as Roblox properties. Do not silently invent unknown Roblox properties.

## 2. Mapping status labels

| Label | Meaning |
|---|---|
| Candidate | Reasonable Godot representation; not verified. |
| Conditional | Depends on properties, context, or runtime behavior. |
| Custom adapter | Godot has no direct equivalent; compatibility logic is required. |
| Data-only | Preserve in the DataModel; no dedicated Godot node is required. |
| Unsupported | Do not claim emulation until deliberately implemented. |

A mapping is not complete merely because a node can be created. Test properties, lifecycle, hierarchy, serialization, and applicable rendering, physics, and Luau behavior.

## 3. Core hierarchy and containers

| Roblox class | Candidate Godot representation | Compatibility notes |
|---|---|---|
| DataModel | Root compatibility object; backend root Node | Roblox services and hierarchy remain in the DataModel. |
| Instance | Data-only base object | Owns identity, properties, parent/child relations, attributes, tags, signals. |
| Folder | Node | Container only; no visual or physics behavior. |
| Model | Node3D plus model adapter | Preserve PrimaryPart, pivot operations, descendants, and bounding behavior. |
| WorldModel | Node3D or isolated world adapter | Preserve its distinct simulation context where required. |
| Configuration | Node or data-only object | Preserve child values and lookup semantics. |
| ValueBase subclasses | Data-only objects | Preserve exact Roblox value type, Value property, and Changed behavior. |
| ObjectValue | Data-only reference wrapper | Value references a Roblox Instance, not a Godot Node path. |
| Attachment | Marker3D | Convert CFrame, position, and orientation centrally. |
| Bone | Bone3D plus compatibility wrapper | Preserve Roblox bone transforms and animation semantics. |
| Camera | Camera3D plus compatibility wrapper | Preserve Roblox Camera properties and coordinate conventions. |

## 4. Parts and geometry

A Roblox BasePart should generally be represented by a backend assembly, not assumed to be one Godot node. The assembly may include a physics body, collision shape, mesh instance, materials, and helper nodes.

| Roblox class | Candidate Godot representation | Compatibility notes |
|---|---|---|
| BasePart | Abstract compatibility type plus backend assembly | Own common transforms, anchoring, collision, touch/query flags, material, color, transparency, reflectance, mass, and velocities. |
| Part (Block) | StaticBody3D or RigidBody3D + CollisionShape3D(BoxShape3D) + MeshInstance3D(BoxMesh) | Choose body behavior from Anchored and assembly state. |
| Part (Ball) | Same assembly with SphereShape3D and SphereMesh | Visual and collision radii must agree. |
| Part (Cylinder) | Same assembly with cylinder collision and mesh | Verify and convert primitive axis orientation. |
| Part (Wedge) | Custom mesh plus matching convex collision | A box approximation is not accurate geometry. |
| Part (CornerWedge) | Custom mesh plus matching collision | Requires geometry and orientation fixtures. |
| MeshPart | MeshInstance3D plus compatible physics body/collision | Resolve mesh assets; preserve mesh size, material/texture overrides, collision fidelity, and permissions. |
| UnionOperation | Imported/constructed mesh plus collision representation | A box approximation is not compatibility. Preserve geometry and surface data. |
| TrussPart | Custom mesh/visual adapter plus part physics | Preserve appearance and special interactions where supported. |
| Seat | Part assembly plus seat interaction adapter | Occupant state and character seating need a separate system. |
| VehicleSeat | Part assembly plus vehicle input/occupant adapter | Vehicle control is not provided by a static body. |
| SpawnLocation | Part assembly plus spawn service adapter | Preserve team, neutral, enabled, and spawn rules. |
| Terrain | Terrain/voxel backend or custom chunk mesh | Data conversion, materials, water, collision, and editing need a dedicated subsystem. |

### 4.1 Physics selection

Do not map every part to StaticBody3D.

- Anchored, non-moving geometry can use a static representation.
- Unanchored assemblies need dynamic rigid-body behavior.
- Script-controlled movement needs an explicit strategy; do not equate it automatically with CharacterBody3D.
- Connected parts belong to an assembly model with coordinated mass, center of mass, and constraints.
- Collision geometry must match the supported shape, not default to a box.

The DataModel remains authoritative for Anchored, CanCollide, CanTouch, CanQuery, Massless, CustomPhysicalProperties, and other Roblox-facing properties. Backend changes pass through validated adapters.

## 5. Joints, constraints, and forces

| Roblox class | Candidate Godot representation | Compatibility notes |
|---|---|---|
| JointInstance family | Custom compatibility adapter | Preserve C0/C1 and Part0/Part1; not merely parent-child transforms. |
| Weld | Generic6DOFJoint3D or fixed-joint adapter | Validate offsets and assembly behavior. |
| WeldConstraint | Fixed Generic6DOFJoint3D or custom fixed constraint | Preserve Part0/Part1 and activation lifecycle. |
| Motor6D | Joint adapter plus animation transform driver | Preserve Transform, C0, C1, and animation update order. |
| HingeConstraint | HingeJoint3D | Convert attachments, limits, servo/motor settings, and torque. |
| BallSocketConstraint | ConeTwistJoint3D or custom joint | Verify angular and twist limits. |
| PrismaticConstraint | SliderJoint3D | Verify axis, limits, and motor behavior. |
| SpringConstraint | DampedSpringJoint3D | Verify stiffness, damping, free length, and force limits. |
| CylindricalConstraint | Combined/custom joint adapter | No assumption of exact one-node equivalence. |
| RopeConstraint | Custom constraint or physics joint | Preserve length, restitution, thickness, and visible rope. |
| RodConstraint | Custom fixed-distance constraint | Preserve length and attachment semantics. |
| AlignPosition | Force/servo adapter | Respect force limits, responsiveness, rigidity, and attachments. |
| AlignOrientation | Torque/servo adapter | Respect torque limits, responsiveness, rigidity, and attachments. |
| VectorForce | ConstantForce3D or force adapter | Apply in the correct local/world frame. |
| LinearVelocity | Velocity controller adapter | Preserve force limits and relative-to behavior. |
| AngularVelocity | Angular velocity controller adapter | Preserve torque limits and coordinate frame. |
| Torque | ConstantTorque3D or force adapter | Preserve relative/world frame semantics. |
| Legacy BodyMover classes | Custom compatibility adapters | Implement legacy behavior deliberately; do not map by name alone. |

## 6. Lighting, sky, and visual effects

| Roblox class | Candidate Godot representation | Compatibility notes |
|---|---|---|
| Lighting service | Environment controller plus WorldEnvironment | Map ClockTime, latitude, brightness, exposure, fog, ambient and outdoor ambient deliberately. |
| Sky | Sky resource with ProceduralSkyMaterial or PanoramaSkyMaterial | Convert six face images and orientations explicitly; preserve per-face assets and reset behavior. |
| Atmosphere | Fog/FogMaterial or custom atmosphere shader | Density, offset, color, decay, haze, and glare require calibration. |
| BloomEffect | Glow on Environment | Match intensity, threshold, and size as closely as possible. |
| BlurEffect | CameraAttributes or custom post-process shader | Camera-scoped behavior may need a custom compositor. |
| ColorCorrectionEffect | Environment adjustment or custom post-process | Map tint, contrast, saturation, and brightness. |
| DepthOfFieldEffect | CameraAttributes depth-of-field settings | Preserve focus distance and near/far intensity. |
| SunRaysEffect | Custom post-process shader | No exact built-in equivalent assumed. |
| Clouds | Custom volumetric/mesh cloud system | Preserve cover, density, color, and movement where supported. |

## 7. GUI and 2D/3D interface objects

Roblox GUI uses UDim/UDim2 layout semantics and Roblox-specific input behavior. Godot Control nodes are backend primitives, not drop-in equivalents.

| Roblox class | Candidate Godot representation | Compatibility notes |
|---|---|---|
| ScreenGui | CanvasLayer plus Control root | Preserve DisplayOrder, IgnoreGuiInset, Enabled, ZIndex, and safe-area rules. |
| BillboardGui | Camera-facing SubViewport/3D quad adapter | Preserve Adornee, StudsOffset, pixel sizing, and camera-facing behavior. |
| SurfaceGui | SubViewport rendered to material on a 3D face | Preserve Adornee, Face, sizing, PixelsPerStud, and input routing. |
| GuiObject | Control adapter | Map AnchorPoint, Position, Size, rotation, visibility, clipping, layout order, and ZIndex. |
| Frame | Panel or Control | Convert background, border, clipping, and layout. |
| TextLabel | Label | Map font, wrapping, rich text, alignment, line height, stroke, transparency, and text bounds. |
| TextButton | Button | Preserve Roblox input events, activation, and state behavior. |
| TextBox | LineEdit or TextEdit | Multi-line, focus, cursor, filtering, and input semantics differ. |
| ImageLabel | TextureRect | Resolve image permissions; preserve scale mode and transparency. |
| ImageButton | TextureButton | Preserve hover/press/selection states and events. |
| ScrollingFrame | ScrollContainer plus content Control | Map CanvasPosition, CanvasSize, scrollbar behavior, and automatic sizing. |
| ViewportFrame | SubViewportContainer plus SubViewport | Maintain isolated world, camera, lighting, and cloning rules. |
| UIListLayout | VBoxContainer or HBoxContainer | Preserve ordering, padding, alignment, and invalidation. |
| UIGridLayout | GridContainer or custom layout | Convert cell sizing and fill direction. |
| UIPadding | Theme margins/custom layout adapter | Preserve scale and offset components. |
| UIScale | Custom Control scaling adapter | Respect hierarchy and layout. |
| UIAspectRatioConstraint | Aspect-ratio container/adapter | Preserve dominant-axis behavior. |
| UICorner | StyleBox corner radius | Per-corner behavior may need custom drawing. |
| UIStroke | StyleBox border/custom drawing | Preserve thickness, color, transparency, and apply mode. |
| UIGradient | Gradient resource/custom shader | Preserve rotation, offset, and sequences. |

## 8. Audio, particles, animation, and interaction

| Roblox class | Candidate Godot representation | Compatibility notes |
|---|---|---|
| Sound | AudioStreamPlayer or AudioStreamPlayer3D | Preserve asset resolution, playback state, volume, speed, looping, rolloff, spatialization. |
| SoundGroup | Audio bus plus compatibility object | Preserve group hierarchy and effects. |
| SoundEffect subclasses | Audio bus effects | Map each effect separately. |
| ParticleEmitter | GPUParticles3D or CPUParticles3D | Translate emission, lifetime, rate, shape, sequences, size, color, texture, and speed. |
| Trail | RibbonTrailMesh or custom mesh | Preserve attachments, lifetime, width, and sequences. |
| Beam | Custom mesh/curve between attachments | Preserve curve, segments, texture, width, and sequences. |
| Fire, Smoke, Sparkles | Particle/shader adapter | Approximate visuals and document differences. |
| Highlight | Custom outline/overlay shader | Preserve Adornee, fill/outline colors, transparency, and depth mode. |
| Decal | Material texture on selected surface | Preserve face, transparency, mapping, and asset access. |
| Texture | Repeated material texture on selected surface | Preserve StudsPerTileU/V and offsets. |
| AnimationController | AnimationPlayer/AnimationTree adapter | Roblox track and priority semantics need compatibility logic. |
| Animator | AnimationTree/AnimationMixer controller | Preserve tracks, blending, priorities, markers, and lifecycle. |
| Humanoid | Custom character controller | Not equivalent to CharacterBody3D; state machine, health, movement, scaling, and events need implementation. |
| ProximityPrompt | Area3D plus prompt UI adapter | Preserve distance, hold duration, line-of-sight, exclusivity, and input. |
| ClickDetector | Raycast/input adapter | Preserve MaxActivationDistance and click events. |
| DragDetector | Input/physics interaction adapter | Preserve drag styles, limits, and response. |
| Tool | DataModel object plus equipment/input adapter | Preserve Handle, grip, activation, equip/unequip, and Backpack lifecycle. |

## 9. Services and script-only objects

Services are Roblox compatibility objects. Some own backend nodes/resources, but should not be mechanically mapped to same-named Godot nodes.

| Roblox class/service | Godot-side strategy | Compatibility notes |
|---|---|---|
| Workspace | World root/controller | Owns spatial instances and world physics; retain Roblox service identity. |
| Players | Multiplayer/session service adapter | Player objects and character lifecycle are custom. |
| RunService | Frame scheduler adapter | Preserve event timing and client/server distinctions. |
| ReplicatedStorage | DataModel container plus replication layer | No direct Godot equivalent. |
| ServerStorage, ServerScriptService | Server-only DataModel containers | Must not leak into client context. |
| StarterGui, StarterPack, StarterPlayer | Template containers plus lifecycle adapters | Clone/apply templates using Roblox-like rules. |
| Lighting | Environment controller | See lighting section. |
| TweenService | Tween adapter over validated properties | Tween Roblox values and fire Roblox completion events. |
| UserInputService, ContextActionService | Input adapter | Translate platform input while preserving Roblox API semantics. |
| CollectionService | Tag registry | Tags belong to Roblox Instances, not only Godot groups. |
| HttpService | Restricted network capability | Explicit allowlist/permission model; no unrestricted script networking. |
| DataStoreService | Platform persistence adapter | Not Roblox cloud DataStores; document storage differences. |
| Debris | Lifecycle/timer scheduler | Destroy Roblox Instances on schedule. |
| PathfindingService | NavigationServer3D adapter | Path and agent semantics require tests. |
| PhysicsService | Collision-layer/mask adapter | Preserve Roblox collision groups and pairwise rules. |
| ReplicatedFirst | Startup/replication lifecycle adapter | Preserve initialization order. |
| Teams | Team/session data model | Custom compatibility object. |
| Chat, TextChatService | Platform chat adapter | Use platform-native filtering, moderation, and privacy policy. |
| MarketplaceService | Roblox commerce unsupported; optional separate platform-neutral commerce | Never simulate Roblox purchases. |
| TeleportService | This platform's session/scene transfer adapter | Do not call Roblox teleport endpoints. |

## 10. Property and datatype conversion

Create centralized conversion adapters. Preserve Roblox values in the DataModel and convert only at backend boundaries.

| Roblox property/value | Godot-side handling |
|---|---|
| Vector2, Vector3 | Convert through one tested coordinate adapter. |
| CFrame | Dedicated compatibility datatype; convert to/from Transform3D at backend boundary. Preserve rotation and composition, not position alone. |
| Color3 | Preserve Roblox color semantics and explicit color-space conversion. |
| BrickColor | Preserve palette identity/name/number as well as resolved color. |
| UDim, UDim2 | Keep scale and offset components; resolve against parent dimensions in GUI adapter. |
| EnumItem | Preserve enum type, item name, and numeric value. |
| NumberSequence, ColorSequence | Preserve keypoints and interpolation; bake only at rendering boundaries. |
| RaycastParams, OverlapParams | Convert filters and collision groups into Godot physics query parameters. |
| PhysicalProperties | Convert density, friction, elasticity, and weights deliberately; document solver differences. |
| ContentId/asset IDs | Preserve original identifier and metadata; resolve through permission-aware asset pipeline. |

### Coordinate conventions

Roblox and Godot use different coordinate and camera conventions. Implement one tested adapter for positions, directions, rotations, CFrames, camera orientation, mesh axes, attachments, joints, and ray directions. Never add ad-hoc axis flips inside individual classes.

## 11. Synchronization and lifecycle

1. A Luau property write validates and updates the Roblox DataModel first.
2. The adapter receives a change notification and updates its Godot representation.
3. Backend-originated changes (physics, input, animation) pass through a defined callback and update the DataModel only where semantics permit.
4. Use change-origin tokens or equivalent guards to prevent recursive update loops.
5. Reparenting updates both hierarchies atomically from the compatibility layer's perspective.
6. Destroying an Instance disconnects signals, cancels owned tasks, removes backend objects, and invalidates references according to Roblox semantics.
7. Cloning duplicates Roblox-owned data and creates fresh backend representations; mutable Godot resources must not be accidentally shared.
8. Serialization stores Roblox class/property data, not transient Godot node paths as the only source of truth.
9. Unknown classes/properties should be preserved as inert archival data on import, with warnings; do not silently discard them.
10. Backend creation failure leaves the Roblox-side object inspectable and reports a clear unsupported/failed representation state.

## 12. Testing and completion criteria

For every mapped class, add tests for applicable items:

- Class identity, inheritance, IsA, Name, Parent, child order, lookup, and traversal.
- Default property values, valid/invalid writes, and property-change signals.
- Roblox-to-Godot and Godot-to-Roblox synchronization.
- Coordinate conversion, transforms, dimensions, and orientation.
- Rendering and material appearance where applicable.
- Collision, raycasts, joints, forces, and physics behavior where applicable.
- Clone, destroy, reparent, save, load, and unknown-property preservation.
- Luau scripts interacting with the object through Roblox APIs.
- Platform differences and unsupported edge cases.

A passing parser test or visible preview is not evidence of runtime compatibility.

### Suggested staged coverage

1. Foundation: Instance, Folder, Model, BasePart, Part (Block/Ball/Cylinder), Attachment, Camera.
2. World fidelity: MeshPart, unions, wedges, materials, decals, textures, collision, assemblies, joints, constraints.
3. Environment: Lighting, Sky, Atmosphere, visual effects.
4. UI: ScreenGui, BillboardGui, SurfaceGui, GuiObjects, layouts, constraints.
5. Interaction/media: Sound, particles, animation, Humanoid, tools, prompts, detectors.
6. Services: Implement adapters according to the project roadmap and actual use cases.

Do not mark a class complete until automated behavior tests and documented limitations exist.

## 13. Official references

Use current official Roblox documentation as the source of truth for class inheritance, properties, methods, events, enums, and datatypes:
- [Roblox Engine API Reference](https://create.roblox.com/docs/reference/engine)
- [Instance](https://create.roblox.com/docs/reference/engine/classes/Instance)
- [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart)
- [Part](https://create.roblox.com/docs/reference/engine/classes/Part)
- [Model](https://create.roblox.com/docs/reference/engine/classes/Model)
- [Attachment](https://create.roblox.com/docs/reference/engine/classes/Attachment)
- [Roblox DataModel](https://create.roblox.com/docs/projects/data-model)
- [Godot Node](https://docs.godotengine.org/en/stable/classes/class_node.html)
- [Godot Node3D](https://docs.godotengine.org/en/stable/classes/class_node3d.html)
- [Godot Physics](https://docs.godotengine.org/en/stable/tutorials/physics/physics_introduction.html)
- [Godot Control](https://docs.godotengine.org/en/stable/classes/class_control.html)

This is a curated architectural mapping, not a generated inventory of every Roblox class. Maintain a machine-generated class/member coverage report as implementation matures.
