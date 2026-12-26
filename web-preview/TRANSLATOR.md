# Luau → GDScript Translator

This is an offline, deterministic browser tool. It has no AI/API dependency and does not upload source code.

## Live behavior

The output refreshes on every input edit and also has a Translate now button. Green means direct syntax or already-valid-looking GDScript; yellow means an approximate conversion; red means the line is deliberately left unchanged. Hover a line for its validation note.

## Current explicit rules

- `while condition do` / `end` → GDScript `while condition:` and indentation.
- `if condition then`, `elseif`, `else`, `end` → GDScript conditional blocks.
- `local name = value` → `var name = value` (yellow because scope/type inference can differ).
- Lua `--` comments → GDScript `#` comments.
- `~=` → `!=`, `nil` → `null`, and `..` → `+` outside quoted strings (yellow because semantics can differ).
- Basic `function name(...)` declarations → `func name(...):` (yellow).

Unsupported constructs (including `for`, `repeat/until`, method declarations, and unimplemented Roblox APIs such as `task.wait`, `game`, `workspace`, `Instance`, and Roblox datatypes) are not guessed or silently replaced. They remain unchanged and are marked red.

This is not a full Luau parser, GDScript compiler, or complete translator. Green means syntax mapping only, not that the complete script has been tested. The repository's unofficial compatibility/API documentation is the reference; it does not justify inventing missing mappings.
