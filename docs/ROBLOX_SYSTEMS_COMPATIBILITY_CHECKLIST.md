# Roblox Systems Compatibility Checklist

> **Purpose:** A dedicated, item-by-item coverage ledger for Roblox systems that must work in the Godot runtime. This is an audit and implementation checklist, not a claim that listed features already work.
>
> **Status rule:** Start each item as **Unverified** until the implementation has been inspected. Change it to **Planned** when a concrete implementation task exists, **Partial** when only some documented behavior works, **Implemented** only after automated behavior tests pass, or **Unavailable** when intentionally unsupported. A parser, placeholder class, property name, visual approximation, or documentation entry alone is not implementation.
>
> **Implementation order:** This checklist does not change the repository's three-phase roadmap. Luau foundation remains Phase 1, Instances/physics Phase 2, and Roblox systems/tasks Phase 3. Character and animation work depends on the relevant Instance, transform, joint, scheduler, and asset foundations.

## Status definitions

| Status | Meaning |
|---|---|
| **Implemented** | Observable Roblox-compatible behavior exists and automated tests pass. |
| **Partial** | A limited path works; known behaviors or edge cases remain. |
| **Planned** | A concrete implementation task is recorded, but behavior is not yet working. |
| **Unverified** | Not yet audited against implementation and tests. |
| **Unavailable** | Intentionally unsupported, restricted, or blocked by a documented limitation. |

Use one status per item. Add a short evidence/test reference when changing an item from Unverified or Planned. Do not infer status from class existence.

## 1. Characters, avatars, and humanoids — high priority

### Character lifecycle
- [ ] Unverified — Player.Character and CharacterAdded / CharacterRemoving lifecycle
- [ ] Unverified — CharacterAutoLoads and LoadCharacter / LoadCharacterAsync behavior
- [ ] Unverified — Character spawn location, respawn timing, and spawn failure behavior
- [ ] Unverified — Player.CharacterAppearanceLoaded lifecycle
- [ ] Unverified — Character model parenting and removal
- [ ] Unverified — Server/client character ownership and visibility
- [ ] Unverified — Character.PrimaryPart and HumanoidRootPart conventions
- [ ] Unverified — R6 and R15 rig identification and behavior
- [ ] Unverified — Custom character rigs and nonstandard part names
- [ ] Unverified — Character scaling and avatar scale values

### Humanoid
- [ ] Unverified — Humanoid state machine and state transitions
- [ ] Unverified — Health, MaxHealth, HealthChanged, and Died
- [ ] Unverified — WalkSpeed, JumpPower, JumpHeight, UseJumpPower
- [ ] Unverified — HipHeight, AutoRotate, PlatformStand, Sit, and GettingUp
- [ ] Unverified — Move, MoveTo, MoveToFinished, and movement completion
- [ ] Unverified — FloorMaterial, FloorPart, and ground detection
- [ ] Unverified — Running, RunningNoPhysics, Jumping, FreeFalling, Climbing, Swimming
- [ ] Unverified — Humanoid:ChangeState and GetState
- [ ] Unverified — SetStateEnabled / GetStateEnabled
- [ ] Unverified — BreakJointsOnDeath and RequiresNeck
- [ ] Unverified — DisplayDistanceType, health display, name display, and overhead UI
- [ ] Unverified — Hip/neck/shoulder joint expectations and rig compatibility
- [ ] Unverified — HumanoidDescription application and retrieval
- [ ] Unverified — Seat / VehicleSeat occupancy and Sit behavior
- [ ] Unverified — Emotes and play-emote behavior

### Avatar appearance and accessories
- [ ] Unverified — Accessory and Hat attachment matching
- [ ] Unverified — Attachment names, transforms, and accessory weld creation
- [ ] Unverified — Layered clothing, wrap layers, cages, and ordering
- [ ] Unverified — Shirt, Pants, ShirtGraphic, and classic clothing templates
- [ ] Unverified — BodyColors and per-body-part colors
- [ ] Unverified — CharacterMesh and body-part mesh replacement
- [ ] Unverified — Head, face decal, dynamic head, and facial animation data
- [ ] Unverified — AvatarDescription body parts, accessories, clothing, colors, scales
- [ ] Unverified — R6/R15 body part mapping and avatar compatibility
- [ ] Unverified — PackageLink / linked avatar asset behavior where permitted
- [ ] Unverified — Missing, failed, or inaccessible avatar asset fallback

## 2. Animation system — high priority

### Core animation objects
- [ ] Unverified — Animator creation, parenting, and lifecycle
- [ ] Unverified — Animation object and AnimationId handling
- [ ] Unverified — Animator:LoadAnimation and Humanoid:LoadAnimation compatibility
- [ ] Unverified — AnimationTrack lifecycle and identity
- [ ] Unverified — AnimationTrack:Play, Stop, and AdjustSpeed
- [ ] Unverified — AnimationTrack:AdjustWeight and fade behavior
- [ ] Unverified — AnimationTrack properties: IsPlaying, Length, TimePosition, Speed, WeightCurrent, WeightTarget, Priority, Looped
- [ ] Unverified — AnimationTrack events: Stopped, Ended, DidLoop, KeyframeReached, GetMarkerReachedSignal
- [ ] Unverified — AnimationTrack: GetTimeOfKeyframe and marker behavior
- [ ] Unverified — Animation priority and blending (Core, Idle, Movement, Action levels)
- [ ] Unverified — Multiple tracks, blend weights, fade times, and deterministic evaluation
- [ ] Unverified — Looping, reverse playback where supported, speed zero, and seeking
- [ ] Unverified — Animation load failure, permissions, caching, and retries

### Animation data and rigs
- [ ] Unverified — KeyframeSequence and Keyframe hierarchy
- [ ] Unverified — Keyframe time, pose hierarchy, and easing data
- [ ] Unverified — Pose and nested pose transforms
- [ ] Unverified — Motor6D.Transform animation output
- [ ] Unverified — Motor6D C0/C1 interaction with animation
- [ ] Unverified — Bone transforms and skinned mesh animation
- [ ] Unverified — R6 animation mapping
- [ ] Unverified — R15 animation mapping
- [ ] Unverified — Custom rig and custom joint mapping
- [ ] Unverified — AnimationController and non-Humanoid animated models
- [ ] Unverified — AnimationConstraint and supported newer animation systems
- [ ] Unverified — IKControl, IK targets, chain configuration, and solver behavior
- [ ] Unverified — Animator:GetPlayingAnimationTracks
- [ ] Unverified — Animation replication and server/client authority
- [ ] Unverified — Animation marker callbacks and event ordering
- [ ] Unverified — Animation timing under variable frame rates and pause/resume
- [ ] Unverified — Import/export preservation of animation assets and references

### Animation conformance fixtures
- [ ] Unverified — R6 idle/walk/run/jump/fall test
- [ ] Unverified — R15 idle/walk/run/jump/fall test
- [ ] Unverified — Two simultaneous tracks with priority and weight blending
- [ ] Unverified — Stop/fade/loop/seek/speed-change test
- [ ] Unverified — Keyframe marker callback and event-order test
- [ ] Unverified — Motor6D and Bone transform test
- [ ] Unverified — Custom rig animation test
- [ ] Unverified — Animation replication test in multiplayer

## 3. Joints, welds, attachments, and constraints

- [ ] Unverified — Weld Part0, Part1, C0, C1, and Enabled behavior
- [ ] Unverified — WeldConstraint Part0, Part1, and Enabled behavior
- [ ] Unverified — Motor6D Part0, Part1, C0, C1, Transform, and Enabled behavior
- [ ] Unverified — Motor and legacy joint compatibility
- [ ] Unverified — Attachment CFrame, WorldCFrame, WorldPosition, WorldAxis, WorldSecondaryAxis
- [ ] Unverified — Attachment parent changes and world/local transform updates
- [ ] Unverified — Bone hierarchy and transform inheritance
- [ ] Unverified — RigidConstraint attachment binding
- [ ] Unverified — BallSocketConstraint limits and twist limits
- [ ] Unverified — HingeConstraint limits, angular velocity, and servo/motor modes
- [ ] Unverified — PrismaticConstraint limits and actuator modes
- [ ] Unverified — RopeConstraint, RodConstraint, SpringConstraint, CylindricalConstraint
- [ ] Unverified — AlignPosition and AlignOrientation modes and responsiveness
- [ ] Unverified — NoCollisionConstraint
- [ ] Unverified — Constraint attachment validation and deletion behavior
- [ ] Unverified — Assembly formation, root selection, and break behavior
- [ ] Unverified — Accessory attachment weld behavior
- [ ] Unverified — Joint and constraint serialization round-trip

## 4. Tools, equipment, and interaction

- [ ] Unverified — Tool lifecycle, Equipped, Unequipped, and Activated
- [ ] Unverified — Tool.RequiresHandle and Handle behavior
- [ ] Unverified — Tool.Grip, GripPos, GripForward, GripRight, GripUp
- [ ] Unverified — Backpack, StarterPack, StarterGear, and tool cloning
- [ ] Unverified — Tool activation input and cooldown patterns
- [ ] Unverified — ClickDetector distance and mouse events
- [ ] Unverified — ProximityPrompt activation, hold duration, and line-of-sight
- [ ] Unverified — DragDetector and drag behavior
- [ ] Unverified — TouchTransmitter and Touched / TouchEnded
- [ ] Unverified — ContextActionService bindings and priorities
- [ ] Unverified — VR hand/tool interaction hooks where supported

## 5. Meshes, geometry, and terrain

- [ ] Unverified — MeshPart geometry loading and mesh asset resolution
- [ ] Unverified — MeshPart Size, PivotOffset, CollisionFidelity, RenderFidelity
- [ ] Unverified — MeshPart DoubleSided and mesh-specific properties
- [ ] Unverified — SpecialMesh / FileMesh mesh types, scale, offset, and vertex color
- [ ] Unverified — BlockMesh, CylinderMesh, and legacy mesh behavior
- [ ] Unverified — WedgePart and CornerWedgePart geometry
- [ ] Unverified — UnionOperation / CSG geometry and collision
- [ ] Unverified — NegateOperation and union child/operation data
- [ ] Unverified — Skinned meshes, Bones, and deformation
- [ ] Unverified — Terrain voxels, materials, water, and terrain queries
- [ ] Unverified — Mesh collision fidelity and collision mesh fallback
- [ ] Unverified — Mesh UVs, normals, tangents, and vertex colors
- [ ] Unverified — Mesh LOD and rendering performance
- [ ] Unverified — Missing/unsupported mesh fallback without losing source metadata

## 6. Visual effects and environment

- [ ] Unverified — ParticleEmitter emission, rate, lifetime, speed, spread, rotation, size, transparency
- [ ] Unverified — Beam attachments, curve, segments, texture, width, transparency, color
- [ ] Unverified — Trail attachments, lifetime, width, color, transparency
- [ ] Unverified — Fire, Smoke, Sparkles
- [ ] Unverified — Highlight, selection outlines, and depth modes
- [ ] Unverified — PointLight, SpotLight, SurfaceLight
- [ ] Unverified — Sky, Atmosphere, Clouds
- [ ] Unverified — Bloom, Blur, ColorCorrection, DepthOfField, SunRays
- [ ] Unverified — Lighting technology, shadows, ambient, exposure, clock time
- [ ] Unverified — Post-processing order and quality fallback
- [ ] Unverified — Effects parenting, Enabled state, and lifecycle

## 7. Audio

- [ ] Unverified — Sound loading, playback, pause, resume, stop, and time position
- [ ] Unverified — SoundId resolution, permissions, and cache behavior
- [ ] Unverified — Sound.Played, Ended, Stopped, and playback events
- [ ] Unverified — Volume, PlaybackSpeed, Looped, TimeLength
- [ ] Unverified — SoundGroup routing and volume
- [ ] Unverified — SoundService global behavior
- [ ] Unverified — 3D spatial audio, rolloff, emitter size, and distance curves
- [ ] Unverified — AudioEmitter, AudioListener, AudioPlayer, Wire and newer audio graph
- [ ] Unverified — Equalizer, reverb, compressor, and supported audio effects
- [ ] Unverified — Streaming, loading failure, and cleanup

## 8. GUI and user interface

- [ ] Unverified — ScreenGui, PlayerGui, StarterGui lifecycle
- [ ] Unverified — Frame, ScrollingFrame, CanvasGroup, ViewportFrame, WorldModel
- [ ] Unverified — TextLabel, TextButton, TextBox, ImageLabel, ImageButton
- [ ] Unverified — SurfaceGui and BillboardGui world-space behavior
- [ ] Unverified — UIListLayout, UIGridLayout, UIPageLayout, UITableLayout
- [ ] Unverified — UIPadding, UIScale, UIAspectRatioConstraint, UISizeConstraint
- [ ] Unverified — UIStroke, UICorner, UIGradient
- [ ] Unverified — UDim, UDim2, AnchorPoint, Position, Size, AbsolutePosition, AbsoluteSize
- [ ] Unverified — ZIndex, DisplayOrder, ZIndexBehavior, clipping and insets
- [ ] Unverified — Text measurement, wrapping, truncation, rich text, and legacy fonts
- [ ] Unverified — Image assets, nine-slice, image scaling, and transparency
- [ ] Unverified — Mouse, touch, gamepad focus, selection, and Activated event semantics
- [ ] Unverified — GUI tweening and layout update timing
- [ ] Unverified — ResetOnSpawn and ScreenInsets behavior

## 9. Input, camera, and platform interaction

- [ ] Unverified — UserInputService keyboard, mouse, touch, and gamepad events
- [ ] Unverified — InputObject properties and coordinate conversion
- [ ] Unverified — ContextActionService bind/unbind and action priority
- [ ] Unverified — GuiService selection and navigation behavior
- [ ] Unverified — Camera CFrame, Focus, FieldOfView, CameraType, CameraSubject
- [ ] Unverified — Camera scripts and Scriptable camera behavior
- [ ] Unverified — MouseBehavior, MouseIcon, cursor lock, and sensitivity
- [ ] Unverified — Touch gestures and multi-touch
- [ ] Unverified — Gamepad mapping and dead zones
- [ ] Unverified — Desktop/mobile shared input abstraction
- [ ] Unverified — VRService, UserCFrame, VR hands, head tracking, and comfort settings
- [ ] Unverified — Mixed desktop/mobile/VR multiplayer interaction

## 10. Networking, replication, and multiplayer

- [ ] Unverified — RemoteEvent FireServer, FireClient, FireAllClients, OnServerEvent, OnClientEvent
- [ ] Unverified — RemoteFunction InvokeServer, InvokeClient, OnServerInvoke, OnClientInvoke
- [ ] Unverified — Reliable ordering, payload types, and error behavior
- [ ] Unverified — Server/client execution contexts and isolation
- [ ] Unverified — ReplicatedStorage and server-only containers
- [ ] Unverified — Instance replication and property replication rules
- [ ] Unverified — Network ownership and physics authority
- [ ] Unverified — PlayerAdded, PlayerRemoving, CharacterAdded, CharacterRemoving
- [ ] Unverified — StreamingEnabled-like behavior and streamed instance lifecycle
- [ ] Unverified — Disconnects, reconnects, timeouts, and late joiners
- [ ] Unverified — Remote validation, rate limiting, and abuse protection

## 11. Core services and gameplay systems

- [ ] Unverified — Workspace and world queries
- [ ] Unverified — Players and Player lifecycle
- [ ] Unverified — RunService frame events and execution context
- [ ] Unverified — TweenService and TweenInfo
- [ ] Unverified — CollectionService tags and tag signals
- [ ] Unverified — Debris timed cleanup
- [ ] Unverified — PathfindingService and PathfindingModifier / Link
- [ ] Unverified — PhysicsService and collision groups
- [ ] Unverified — Teams and Team lifecycle
- [ ] Unverified — TextChatService and chat channels
- [ ] Unverified — BadgeService / MarketplaceService equivalents, subject to platform policy
- [ ] Unverified — TeleportService equivalent and world/instance travel
- [ ] Unverified — HttpService JSON and permissioned HTTP
- [ ] Unverified — DataStoreService-compatible persistence and budgets
- [ ] Unverified — MemoryStoreService-like ephemeral data where selected
- [ ] Unverified — LocalizationService and locale-aware formatting
- [ ] Unverified — PolicyService and privacy/age-gated capability boundaries
- [ ] Unverified — Analytics and economy service equivalents, if included

## 12. Scripting, scheduling, and signals

- [ ] Unverified — Script, LocalScript, ModuleScript lifecycle and execution contexts
- [ ] Unverified — require() identity, caching, circular requires, and errors
- [ ] Unverified — task.spawn, task.defer, task.delay, task.wait, task.cancel
- [ ] Unverified — RBXScriptSignal Connect, Once, Wait, and connection lifetime
- [ ] Unverified — RBXScriptConnection Connected and Disconnect
- [ ] Unverified — GetPropertyChangedSignal and Changed semantics
- [ ] Unverified — BindableEvent and BindableFunction
- [ ] Unverified — Error handling, stack traces, cancellation, and script termination
- [ ] Unverified — Scheduler ordering relative to physics, animation, and rendering
- [ ] Unverified — VM isolation, instruction budgets, memory quotas, and capability restrictions

## 13. Import, serialization, and asset pipeline

- [ ] Unverified — RBXM and RBXMX preservation of class identity and hierarchy
- [ ] Unverified — Unknown classes and unknown properties retained without destructive loss
- [ ] Unverified — Attributes, tags, references, and referential integrity
- [ ] Unverified — Binary and XML round-trip tests
- [ ] Unverified — ContentId and asset reference preservation
- [ ] Unverified — Asset resolver for mesh, texture, animation, audio, avatar and image assets
- [ ] Unverified — Public/authorized asset access, permission failures, and retry behavior
- [ ] Unverified — Client-only temporary cache, eviction, and clear-cache control
- [ ] Unverified — Asset versioning and dependency resolution
- [ ] Unverified — No silent replacement of unsupported content with unrelated assets

## 14. Cross-platform and accessibility

- [ ] Unverified — macOS native runtime and rendering
- [ ] Unverified — Windows runtime and rendering
- [ ] Unverified — Linux runtime and rendering
- [ ] Unverified — Mobile touch controls and UI scaling
- [ ] Unverified — VR input and rendering path
- [ ] Unverified — Cross-platform multiplayer compatibility
- [ ] Unverified — Accessibility options: text scale, contrast, remapping, subtitles
- [ ] Unverified — Performance budgets for low-end devices and large scenes

## Required evidence before marking Implemented

For each item, add:
1. The implementation file(s) or runtime registration.
2. A reproducible automated test.
3. Expected Roblox behavior and any documented intentional difference.
4. Test result on the supported Godot/platform target.
5. Asset or permission assumptions, if relevant.

## High-priority integration test packs

- [ ] Unverified — **Avatar pack:** import R6 and R15 characters with body parts, accessories, classic clothing, layered clothing, and Humanoid settings.
- [ ] Unverified — **Character lifecycle pack:** spawn, respawn, death, removal, and client/server lifecycle events.
- [ ] Unverified — **Animation pack:** load and blend R6/R15 animations, markers, looping, speed, priorities, Motor6D, and Bone transforms.
- [ ] Unverified — **Tool pack:** equip/unequip, grip transforms, activation, and Backpack lifecycle.
- [ ] Unverified — **Physics pack:** assemblies, welds, constraints, collision, and animated joints.
- [ ] Unverified — **Effects pack:** particles, beams, trails, lighting, and post-processing.
- [ ] Unverified — **Multiplayer pack:** replicate character movement, animation state, tools, and remote events.
- [ ] Unverified — **Input pack:** desktop, mobile, gamepad, and VR interaction using the shared input abstraction.

## Maintenance

- Keep this checklist aligned with the versioned generated Roblox API catalogue.
- When Roblox adds or changes APIs, regenerate the catalogue and identify newly uncovered systems.
- Do not mark an entire category Implemented because a few representative classes work.
- Keep class/member-level coverage and system-level integration tests separate.
- Preserve the three-phase roadmap and report the actual status honestly.


## Initial code audit — characters and animation

**Audit scope:** inspected the current DataModel implementation, runtime scene scaffold, and available smoke tests on this branch. This is a source inspection, not a full build or runtime test.

### Confirmed existing foundations

- `RobloxInstance` supports generic instance names/classes, parent-child relationships, recursive lookup, ancestry checks, generic property and attribute dictionaries, basic signals, and destruction.
- `RobloxDataModel` can lazily create a limited set of named service objects, including `Players`, `Workspace`, and `RunService`.
- The DataModel smoke test verifies basic hierarchy, property/attribute storage, and service-object creation.

### Character and avatar findings

- **No character lifecycle implementation was found** in the inspected runtime files: no Player object behavior, `CharacterAdded` / `CharacterRemoving`, spawn/respawn, or character ownership.
- `Players` is currently a generic service placeholder, not a functioning Roblox Players service.
- The inspected class ancestry map has no `Humanoid`, `Animator`, `Accessory`, or character rig classes.
- No R6/R15 rig construction, avatar description application, accessory attachment, or character appearance pipeline was found.

### Animation findings

- No `Animator`, `Animation`, `AnimationTrack`, `KeyframeSequence`, `Keyframe`, or `Pose` runtime implementation was found in the inspected files.
- No animation asset loading, playback clock, blending, priority evaluation, marker events, or replication implementation was found.
- Animation cannot be considered implemented or partial based on the current inspected evidence.

### Joint and attachment prerequisites

- The inspected class ancestry map does not include `Attachment`, `Weld`, `WeldConstraint`, `Motor6D`, or `Bone`.
- Generic property storage is not equivalent to joint transforms, attachment world-space transforms, physical constraints, or animated rig evaluation.

### Next implementation dependencies

1. Complete the Phase 2 Instance class/property model and transform types needed by character rigs.
2. Implement and test Attachment, Weld/WeldConstraint, and Motor6D behavior.
3. Add a character rig foundation (R6 first, then R15) and Humanoid state/movement behavior.
4. Add animation asset/data loading, Animator/AnimationTrack playback, keyframe/pose evaluation, blending, and marker signals.
5. Add character and animation integration fixtures before changing checklist items to Implemented.

**Status decision:** All detailed character and animation checklist items remain Unverified. The inspected files establish only generic DataModel scaffolding; they do not establish Roblox character or animation behavior. This audit does not change the three-phase implementation order.
