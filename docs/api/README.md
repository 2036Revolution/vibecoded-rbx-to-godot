# Roblox API Reference Wiki

This directory is a method-by-method reference for the Roblox API surface that this project aims to reproduce in Godot.

These pages describe **Roblox's documented behavior** and the **compatibility requirements for this project**. They do not claim that every API is already implemented. Check the project compatibility specification and automated tests before relying on an API.

## Instance

- [Instance:Destroy()](Instance/Destroy.md) — permanently destroys an Instance and its descendants.
- [Instance:Clone()](Instance/Clone.md) — creates a copy of an Instance hierarchy.
- [Instance:FindFirstChild()](Instance/FindFirstChild.md) — searches direct children, optionally recursively.
- [Instance.Parent](Instance/Parent.md) — controls an Instance's position in the DataModel hierarchy.

## Page layout

Each API page starts with a **Quick guide**: what the API is for, a short Roblox example, a Godot example, and the most important thing to remember. It is designed for readers who need the answer quickly.

The **Full guide** follows for readers who want the complete explanation, including the Roblox signature, parameters, return values, edge cases, code comparisons, compatibility requirements, related APIs, and official references. You can stop after the Quick guide if that is all you need.

The pages do not use ADHD or advanced labels. Both sections are available to everyone.

**Compatibility status:** Unless a page explicitly links to a passing implementation test, treat its Godot section as a target specification, not proof of implementation.

## MeshPart

- [MeshPart](MeshPart.md) — custom mesh geometry, textures, collision fidelity, skinning, asset loading, and Godot representation requirements.

## GuiButton

- [GuiButton.MouseButton1Click](GuiButton/MouseButton1Click.md) — mouse-only button click event, compared with Godot's Button.pressed signal.
