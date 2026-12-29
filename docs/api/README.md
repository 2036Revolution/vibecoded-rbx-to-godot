# Roblox API Reference Wiki

This directory is a method-by-method reference for the Roblox API surface that this project aims to reproduce in Godot.

These pages describe **Roblox's documented behavior** and the **compatibility requirements for this project**. They do not claim that every API is already implemented. Check the project compatibility specification and automated tests before relying on an API.

## Language and Godot mapping

- [Luau Function → Godot Script Compatibility Reference](../LUAU_FUNCTION_TO_GODOT_MAPPING.md) — language functions, standard libraries, Roblox globals, Instance methods, signals, remotes and Godot backend mappings.

## Instance

- [Instance.new()](Instance/New.md) — creates a Roblox-compatible Instance through the DataModel factory.
- [Instance:Destroy()](Instance/Destroy.md) — permanently destroys an Instance and its descendants.
- [Instance:Clone()](Instance/Clone.md) — creates a copy of an Instance hierarchy.
- [Instance:FindFirstChild()](Instance/FindFirstChild.md) — searches direct children, optionally recursively.
- [Instance.Parent](Instance/Parent.md) — controls an Instance's position in the DataModel hierarchy.

## Page layout

Each API page starts with a **Quick guide**: what the API is for, a short Roblox example, a Godot example, and the most important thing to remember. It is designed for readers who need the answer quickly.

The **Full guide** follows for readers who want the complete explanation, including the Roblox signature, parameters, return values, edge cases, code comparisons, compatibility requirements, related APIs, and official references. You can stop after the Quick guide if that is all you need.

The pages do not use ADHD or advanced labels. Both sections are available to everyone.

**Compatibility status:** Unless a page explicitly links to a passing implementation test, treat its Godot section as a target specification, not proof of implementation.

## RemoteEvent

- [RemoteEvent:FireServer()](RemoteEvent/FireServer.md) — client-to-server event.
- [RemoteEvent:FireClient()](RemoteEvent/FireClient.md) — server-to-one-client event.
- [RemoteEvent:FireAllClients()](RemoteEvent/FireAllClients.md) — server broadcast event.

## RemoteFunction

- [RemoteFunction:InvokeServer()](RemoteFunction/InvokeServer.md) — yielding client-to-server request/response.
- [RemoteFunction:InvokeClient()](RemoteFunction/InvokeClient.md) — yielding server-to-client request/response.

## Attachments, welds, and rigid assemblies

- [Attachment](Attachment/README.md) — local/world transforms, axes, parenting, constraint endpoints, dependent effects, and conformance tests.
- [Weld and WeldConstraint](Weld/README.md) — distinct Roblox weld classes, offset behavior, rigid assemblies, Godot backend requirements, and conformance tests.

## GuiButton

- [GuiButton.MouseButton1Click](GuiButton/MouseButton1Click.md) — mouse-only button click event, compared with Godot's Button.pressed signal.


## Complete generated inventories

- [Generated Roblox Engine API Catalogue](../GENERATED_ROBLOX_API_CATALOG.md) — every class and its direct properties, methods, events and callbacks from the pinned API dump, including inherited class relationships, security metadata and deprecated members.
- [Generated Luau Globals and Libraries](../GENERATED_LUAU_GLOBALS_AND_LIBRARIES.md) — global functions and values plus all listed standard libraries.
- [Generated Roblox Datatype Catalogue](../GENERATED_ROBLOX_DATATYPE_CATALOG.md) — constructors, methods and properties for Roblox datatypes.

## Additional common APIs

- [Player:Kick()](Player/Kick.md)
- [Instance:FindFirstDescendant()](Instance/FindFirstDescendant.md)
- [BasePart.Touched](BasePart/Touched.md)
- [RBXScriptSignal:Connect()](RBXScriptSignal/Connect.md)
- [Instance:Destroy()](Instance/Destroy.md)
- [GuiButton.MouseButton1Click](GuiButton/MouseButton1Click.md)
