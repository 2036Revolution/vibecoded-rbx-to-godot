# Godot 4.3 Documentation Reference for the Luau → GDScript Translator

This document defines the documentation baseline and evidence requirements for conversion rules in the browser translator.

## Target version

- **Target:** Godot 4.3 / GDScript 2.0.
- **Primary authority:** Official Godot 4.3 documentation.
- **Secondary material:** Community tutorials and examples may suggest approaches, but they do not override the official language reference or class reference.
- **Roblox behavior:** Use the repository's Roblox API reference pages and official Roblox Creator documentation to understand the source behavior. A Godot method with a similar name is not automatically equivalent.

Do not silently update conversion rules to newer Godot syntax. If support for another Godot version is added, identify that target explicitly and test it separately.

## Conversion confidence

| Color | Meaning | Required evidence |
|---|---|---|
| Green | Direct syntax mapping with no known semantic change | Official GDScript language documentation and a test |
| Yellow | Approximation or conditional mapping | Official Godot API documentation, explicit assumptions, and a test |
| Red | No safe mapping established | Preserve the original source and explain what is missing |
| Blue | More than one reasonable Godot approach | Present alternatives; do not choose automatically |

A color is not a compiler result. The browser translator does not compile or execute the generated GDScript.

## Documented mappings currently implemented

### `task.wait(seconds)` and `task.wait()` → Godot frame/timer waits

**Luau**
```lua
task.wait(5)
task.wait()
```

**Godot 4.3**
```gdscript
await get_tree().create_timer(5).timeout
await get_tree().process_frame
```

**Status:** Yellow — supported approximate conversions, not unsupported code.

For an explicit duration, Godot's documented `SceneTree.create_timer()` creates a one-shot timer and its `timeout` signal can be awaited. With no duration, the translator uses the `SceneTree.process_frame` signal to yield until the next process frame. Both require a Node script with SceneTree access. Roblox's scheduler and Godot's frame/timer processing are not identical, so the results are useful equivalents rather than exact timing guarantees.

References:
- [GDScript 4.3: await, signals, and coroutines](https://docs.godotengine.org/en/4.3/tutorials/scripting/gdscript/gdscript_basics.html)
- [Timer class 4.3](https://docs.godotengine.org/en/4.3/classes/class_timer.html)
- [Using signals 4.3](https://docs.godotengine.org/en/4.3/getting_started/step_by_step/signals.html)

### `object:Destroy()` → `object.queue_free()`

**Luau**
```lua
part:Destroy()
```

**Godot 4.3 (conditional)**
```gdscript
part.queue_free()
```

**Status:** Yellow — conditional approximation.

This is only valid when the variable refers to a Godot Node. Godot's `Node.queue_free()` schedules that Node and its children for deletion at the end of the frame. Roblox `Instance:Destroy()` has additional DataModel, parenting, event-connection, and engine-specific behavior. This conversion does not reproduce all of those semantics.

The translator deliberately does **not** convert `game:Destroy()`: Roblox `game` is the DataModel, not an ordinary Godot Node.

References:
- [Node class 4.3](https://docs.godotengine.org/en/4.3/classes/class_node.html)
- [Godot 4.3: Nodes and scene instances](https://docs.godotengine.org/en/4.3/tutorials/scripting/nodes_and_scene_instances.html)
- [Project Roblox API reference: Instance:Destroy()](api/Instance/Destroy.md)

## Existing syntax rules and their limits

These are syntax-level conversions, not proof of full language equivalence:

- `while condition do` / `end` → `while condition:` with indentation.
- `if condition then`, `elseif`, `else`, `end` → GDScript conditional blocks.
- `local name = value` → `var name = value` (yellow; scope and inference differ).
- Lua `--` comments → GDScript `#` comments.
- `~=` → `!=`, `nil` → `null`, and `..` → `+` outside strings (yellow; verify operand semantics).
- Basic `function name(...)` → `func name(...):` (yellow; scope, typing, and return behavior may differ).

Official syntax reference:
- [GDScript basics 4.3](https://docs.godotengine.org/en/4.3/tutorials/scripting/gdscript/gdscript_basics.html)

## Not mapped automatically

These need more source-behavior research before a safe conversion is possible:

- `game:GetService(...)` and Roblox services.
- `Instance.new(...)`, Roblox Instance classes, and parenting.
- `WaitForChild`, `FindFirstChild`, and hierarchy lookups.
- `task.spawn`, `task.defer`, and `task.delay` (distinct scheduling behavior; not guessed as simple timer replacements).
- Roblox events and `:Connect()` (Godot signals have a different API and lifecycle).
- Roblox datatypes such as `Vector3`, `CFrame`, `Color3`, and `UDim2`.
- `for` loop variants and `repeat/until`.
- Roblox physics, replication, networking, and services.

Keep these red until the translator has a documented, tested mapping. Where there are multiple plausible Godot implementations, prefer a blue alternatives state rather than guessing.

## Adding a new mapping

Every new rule must include:

1. The exact Luau source pattern.
2. The generated GDScript pattern.
3. The Godot 4.3 official documentation URL.
4. The Roblox behavior reference (when mapping an API).
5. Required assumptions, such as “the variable must be a Node.”
6. A confidence color and explanation of semantic differences.
7. An automated test for both the generated text and its status.
8. A check that strings and comments are not accidentally rewritten.

Do not treat a community snippet as proof of API equivalence. Do not silently insert node paths, create missing objects, infer types, invent service replacements, or auto-fix code.

## Community references

Community resources can help discover idiomatic approaches and examples, but should be checked against the official 4.3 documentation before becoming a rule:

- [GDQuest](https://www.gdquest.com/)
- [Godot Tutorials](https://skeleutils.github.io/godot-tutorials/)

No community implementation is currently a required runtime dependency of the translator.

## Important distinction

This translator is a convenience tool for approximate source conversion. The main project remains focused on running original Luau through its Luau runtime and implementing Roblox-compatible APIs. Translating all Roblox scripts into GDScript is not the engine's execution model.
