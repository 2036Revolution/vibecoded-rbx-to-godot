# Weld and WeldConstraint

> **Compatibility status:** Planned specification only. This page does not claim that either class is implemented in the runtime. Mark a behavior Implemented only after the corresponding automated tests pass.

## Quick guide

Roblox has two commonly used rigid-weld classes:
- **Weld** is a legacy JointInstance. It connects Part0 and Part1 using the part-local offsets C0 and C1.
- **WeldConstraint** connects two BasePart objects and preserves their relative position and orientation when the constraint becomes active.

Both should make the connected parts behave as one rigid physical assembly. They are not the same as Motor6D, which supports articulated/animated movement.

Weld endpoints and many other Roblox constraints depend on correctly implemented [Attachments](../Attachment/README.md). Attachment identity, local/world transforms, and lifecycle must be preserved; a constraint must not substitute a part origin for an attachment frame.

## Roblox examples

### Weld

```lua
local weld = Instance.new("Weld")
weld.Part0 = partA
weld.Part1 = partB
weld.C0 = partA.CFrame:ToObjectSpace(partB.CFrame)
weld.C1 = CFrame.new()
weld.Parent = partA
```

The defining relationship is:

```text
Part0.CFrame * C0 = Part1.CFrame * C1
```

C0 and C1 are local offsets. Changing them changes the relative joint pose; they must not be replaced with an automatically recalculated offset on every update.

### WeldConstraint

```lua
local weld = Instance.new("WeldConstraint")
weld.Part0 = partA
weld.Part1 = partB
weld.Parent = partA
```

The two parts keep the relative position and orientation they have when the constraint is established. They can be separated in space before being connected; physical contact is not required.

## Required Instance behavior

### Weld

Preserve the class identity and inherited JointInstance behavior, including:
- Part0 and Part1 references.
- C0 and C1 local CFrame offsets.
- Enabled, read-only Active, parenting, destruction, and endpoint changes.
- Existing offsets when loading RBXM/RBXMX content.

Do not treat a Weld as a WeldConstraint with its offsets discarded. Preserve both offsets and maintain the documented transform equation within solver tolerance.

### WeldConstraint

Preserve:
- Part0 and Part1 BasePart references.
- Enabled and read-only Active state.
- The relative transform established when the connection becomes active.
- Correct inactive behavior when disabled, missing an endpoint, or disconnected by lifecycle/anchoring rules.

Do not require the two parts to touch. Do not collapse their separate DataModel Instances, meshes, materials, collision settings, or properties into one object.

## Rigid assembly requirements

A connected set of rigidly welded parts must act as one physical assembly:
1. Moving or rotating either member through physics moves the other members with it.
2. Forces and impulses applied to any member affect the shared assembly, rather than only pulling a designated follower toward a leader.
3. Members share coherent assembly-level root, mass, center-of-mass, and linear/angular velocity behavior.
4. Anchoring one member anchors the connected assembly as Roblox does. Conflicting independently anchored members must split/deactivate the relevant connection rather than create an impossible solver constraint.
5. Multiple welds form connected assemblies; disabling, removing, or destroying a weld updates the assembly graph safely.
6. Individual parts remain individually addressable, visible, collidable, and scriptable.

Motor6D must remain a separate articulated joint type. It is used for rigging and animation and must not be reduced to a rigid weld.

## Godot implementation guidance

Use a solver-backed fixed 3D constraint or an equivalent native rigid-assembly implementation. A properly configured six-degree-of-freedom joint with all translation and rotation axes locked is one possible backend strategy.

The following are not sufficient implementations:
- PinJoint3D used as though it were a fixed weld.
- Making one part a child of another and relying on scene-tree transforms.
- A one-way script that copies Part0's transform to Part1 every frame.
- Combining all connected geometry into one mesh and discarding the original part Instances.

Keep the Roblox DataModel authoritative. Godot nodes/joints are backend representations that must be rebuilt or synchronized when endpoint references, offsets, enabled state, ancestry, or destruction changes. Document solver differences and do not claim bit-identical Roblox simulation.

## Conformance tests required before marking Implemented

- [ ] Two separated parts retain their relative offset and orientation after welding.
- [ ] Either member can be moved/rotated through physics and the whole assembly follows.
- [ ] Applying an impulse/force to either member affects the same assembly.
- [ ] Editing Weld.C0 or Weld.C1 updates the joint correctly.
- [ ] Toggling WeldConstraint.Enabled activates/deactivates the connection correctly.
- [ ] Missing, destroyed, or reparented endpoints are handled safely.
- [ ] Anchoring one member anchors the assembly; conflicting anchored members split/deactivate the connection correctly.
- [ ] Multiple welds create and break assemblies without losing individual part identity or collision properties.
- [ ] Motor6D remains articulated and is not treated as a rigid weld.

## Official references

- [Roblox Weld class](https://create.roblox.com/docs/reference/engine/classes/Weld)
- [Roblox WeldConstraint class](https://create.roblox.com/docs/reference/engine/classes/WeldConstraint)
- [Roblox mechanical constraints](https://create.roblox.com/docs/physics/mechanical-constraints)
- [Roblox assemblies](https://create.roblox.com/docs/physics/assemblies)
