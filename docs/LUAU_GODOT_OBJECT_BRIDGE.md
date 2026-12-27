# Luau ↔ Godot object bridge

The native Luau runtime exposes a deliberately small bridge to the Godot-backed Roblox DataModel.

## Attached context

- `LuauRuntime.set_data_model(data_model)` installs the host DataModel.
- `LuauRuntime.set_script_instance(script)` installs the current script object.
- Luau receives `game`, `workspace`, `script`, and `Instance.new()`.

## Supported in this bridge slice

- Godot Object identity represented as Luau userdata.
- Colon-method calls routed through Godot's Object call interface.
- Basic scalar property reads and writes, including Roblox `Name`, `ClassName`, and `Parent`.
- `Instance.new(className[, name])` creates a RobloxInstance through the attached DataModel factory.
- Basic scalar, object, array, and string-keyed dictionary conversion.

## Deliberate limitations

This is the first bridge slice, not complete Roblox compatibility. RBXScriptSignal values,
yielding/waiting, datatype constructors, full userdata value semantics, all Variant types,
instance class validation, network replication, physics, and service-specific behavior are
not implemented here. Unknown property writes currently route to the dynamic property store.
The current method dispatch assumes Roblox's colon-call convention.
