# Luau → GDScript Translator

> **Unofficial and experimental:** This is not an official Roblox or Godot tool, is not endorsed or certified by either project, and is not guaranteed to produce correct, complete, or valid GDScript. It is not a replacement for official tools. Color labels describe only local rule matching; they do not certify correctness. Always review, validate, and test the result yourself.

The current translator is an offline, deterministic browser tool. It has no AI/API dependency and does not upload source code.

## Live behavior

The output refreshes on every input edit and also has a Translate now button. Green means direct syntax or already-valid-looking GDScript; yellow means an approximate conversion; red means the line is deliberately left unchanged. Hover a line for its validation note.

## Current explicit rules

- `while condition do` / `end` → GDScript `while condition:` and indentation.
- `if condition then`, `elseif`, `else`, `end` → GDScript conditional blocks.
- `local name = value` → `var name = value` (yellow because scope/type inference can differ).
- Lua `--` comments → GDScript `#` comments.
- `~=` → `!=`, `nil` → `null`, and `..` → `+` outside quoted strings (yellow because semantics can differ).
- Basic `function name(...)` declarations → `func name(...):` (yellow).
- `task.wait(seconds)` → `await get_tree().create_timer(seconds).timeout` (yellow; supported approximate timer conversion; requires a Node script with SceneTree access).
- `task.wait()` → `await get_tree().process_frame` (yellow; yields until the next process frame; scheduler behavior is approximate).
- `object:Destroy()` → `object.queue_free()` (yellow; only when the target variable is a Godot Node; Roblox destruction semantics are not identical).

A yellow result means a usable conversion was found but has a stated limitation; it does not mean the source is incompatible. Red is reserved for constructs where this translator has no safe mapping. Unsupported constructs (including `for`, `repeat/until`, method declarations, and unimplemented Roblox APIs such as `game`, `workspace`, `Instance`, and Roblox datatypes) are not guessed or silently replaced. They remain unchanged and are marked red. `game:Destroy()` is deliberately left red: Roblox `game` is the DataModel, which is not equivalent to Godot's SceneTree or an individual Node.

## Documentation policy

The translator targets **Godot 4.3** and uses the matching official 4.3 documentation as its primary GDScript reference. Each new conversion rule must have a source link, a stated compatibility condition, a confidence color, and a test. Community tutorials may suggest patterns, but official Godot class and language references take priority. A documented Godot method is not automatically a safe Roblox equivalent: mappings remain yellow when runtime semantics or object types differ. See [the translator reference and mapping policy](../docs/GODOT_TRANSLATOR_REFERENCE.md).

This is not a full Luau parser, GDScript compiler, or complete translator. Green means syntax mapping only, not that the complete script has been tested. The repository's unofficial compatibility/API documentation is the reference; it does not justify inventing missing mappings.

## Optional AI-assisted mode (future option)

An AI agent may be offered as an optional second mode only if a genuinely free option is available. The offline rule-based translator must continue to work without it. Do not silently send source code to a hosted service: any future hosted AI mode must clearly identify the provider, explain that code leaves the browser, and require the user to opt in. Do not add a paid API, subscription, or API-key requirement by default. A local model could be considered separately, but it may require substantial disk space and computing resources. No AI mode is currently implemented.
