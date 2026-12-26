# Roblox API Reference Wiki

This directory is a method-by-method reference for the Roblox API surface that this project aims to reproduce in Godot.

These pages describe **Roblox's documented behavior** and the **compatibility requirements for this project**. They do not claim that every API is already implemented. Check the project compatibility specification and automated tests before relying on an API.

## Instance

- [Instance:Destroy()](Instance/Destroy.md) — permanently destroys an Instance and its descendants.
- [Instance:Clone()](Instance/Clone.md) — creates a copy of an Instance hierarchy.
- [Instance:FindFirstChild()](Instance/FindFirstChild.md) — searches direct children, optionally recursively.
- [Instance.Parent](Instance/Parent.md) — controls an Instance's position in the DataModel hierarchy.

## Page conventions

Each API page aims to document:
1. Roblox signature, parameters, and return value.
2. Officially documented behavior and important edge cases.
3. Luau usage examples.
4. Expected behavior in this Godot compatibility runtime.
5. Related APIs and the official source.

**Compatibility status:** Unless a page explicitly links to a passing implementation test, treat its Godot section as a target specification, not proof of implementation.

## GuiButton

- [GuiButton.MouseButton1Click](GuiButton/MouseButton1Click.md) — mouse-only button click event, compared with Godot's Button.pressed signal.
