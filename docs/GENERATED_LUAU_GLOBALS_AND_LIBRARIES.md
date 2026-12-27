# Generated Luau Globals and Standard Library Inventory

> Generated from the official [Roblox Creator Docs engine reference](https://github.com/Roblox/creator-docs/tree/main/content/en-us/reference/engine) on 2026-12-27. This complements the [complete Roblox Engine API catalogue](GENERATED_ROBLOX_API_CATALOG.md), which lists class methods, properties, events and callbacks.
>
> Luau globals and library functions are part of the scripting runtime. Roblox class methods/events are listed in the engine catalogue. Keep native Luau semantics; Godot operations are backend implementations, not replacements visible to scripts.

## Luau globals

**Values / properties:** `_G`, `_VERSION`

**Functions:** `assert`, `collectgarbage`, `error`, `gcinfo`, `getfenv`, `getmetatable`, `ipairs`, `loadstring`, `newproxy`, `next`, `pairs`, `pcall`, `print`, `rawequal`, `rawget`, `rawlen`, `rawset`, `require`, `select`, `setfenv`, `setmetatable`, `tonumber`, `tostring`, `type`, `unpack`, `xpcall`

Source: [globals/LuaGlobals.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/globals/LuaGlobals.yaml)

## Roblox globals

**Values / properties:** `Enum`, `game`, `plugin`, `shared`, `script`, `workspace`

**Functions:** `delay`, `DebuggerManager`, `elapsedTime`, `PluginManager`, `printidentity`, `settings`, `spawn`, `stats`, `tick`, `time`, `typeof`, `UserSettings`, `version`, `wait`, `warn`, `ypcall`

Source: [globals/RobloxGlobals.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/globals/RobloxGlobals.yaml)

## bit32 library

**Functions:** `bit32.arshift`, `bit32.band`, `bit32.bnot`, `bit32.bor`, `bit32.btest`, `bit32.bxor`, `bit32.byteswap`, `bit32.countlz`, `bit32.countrz`, `bit32.extract`, `bit32.replace`, `bit32.lrotate`, `bit32.lshift`, `bit32.rrotate`, `bit32.rshift`

Source: [libraries/bit32.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/bit32.yaml)

## buffer library

**Functions:** `buffer.create`, `buffer.fromstring`, `buffer.tostring`, `buffer.len`, `buffer.readbits`, `buffer.readi8`, `buffer.readu8`, `buffer.readi16`, `buffer.readu16`, `buffer.readi32`, `buffer.readu32`, `buffer.readf32`, `buffer.readvectorf32x2`, `buffer.readvectorf32x3`, `buffer.readf64`, `buffer.writebits`, `buffer.writei8`, `buffer.writeu8`, `buffer.writei16`, `buffer.writeu16`, `buffer.writei32`, `buffer.writeu32`, `buffer.writef32`, `buffer.writevectorf32x2`, `buffer.writevectorf32x3`, `buffer.writef64`, `buffer.readstring`, `buffer.writestring`, `buffer.copy`, `buffer.fill`

Source: [libraries/buffer.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/buffer.yaml)

## coroutine library

**Functions:** `coroutine.close`, `coroutine.create`, `coroutine.finally`, `coroutine.isyieldable`, `coroutine.resume`, `coroutine.running`, `coroutine.status`, `coroutine.wrap`, `coroutine.yield`

Source: [libraries/coroutine.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/coroutine.yaml)

## debug library

**Functions:** `debug.traceback`, `debug.traceback`, `debug.info`, `debug.info`, `debug.info`, `debug.profilebegin`, `debug.profileend`, `debug.getmemorycategory`, `debug.setmemorycategory`, `debug.resetmemorycategory`, `debug.dumpcodesize`

Source: [libraries/debug.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/debug.yaml)

## math library

**Values / properties:** `math.e`, `math.huge`, `math.nan`, `math.phi`, `math.pi`, `math.sqrt2`, `math.tau`

**Functions:** `math.abs`, `math.acos`, `math.asin`, `math.atan`, `math.atan2`, `math.ceil`, `math.clamp`, `math.cos`, `math.cosh`, `math.deg`, `math.exp`, `math.floor`, `math.fmod`, `math.frexp`, `math.isfinite`, `math.isinf`, `math.isnan`, `math.ldexp`, `math.lerp`, `math.log`, `math.log10`, `math.map`, `math.max`, `math.min`, `math.modf`, `math.noise`, `math.pow`, `math.rad`, `math.random`, `math.randomseed`, `math.round`, `math.sign`, `math.sin`, `math.sinh`, `math.sqrt`, `math.tan`, `math.tanh`

Source: [libraries/math.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/math.yaml)

## os library

**Functions:** `os.clock`, `os.date`, `os.difftime`, `os.time`

Source: [libraries/os.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/os.yaml)

## string library

**Functions:** `string.byte`, `string.char`, `string.find`, `string.format`, `string.gmatch`, `string.gsub`, `string.len`, `string.lower`, `string.match`, `string.pack`, `string.packsize`, `string.rep`, `string.reverse`, `string.split`, `string.sub`, `string.unpack`, `string.upper`

Source: [libraries/string.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/string.yaml)

## table library

**Functions:** `table.clear`, `table.clone`, `table.concat`, `table.create`, `table.find`, `table.foreach`, `table.foreachi`, `table.freeze`, `table.getn`, `table.insert`, `table.insert`, `table.isfrozen`, `table.maxn`, `table.move`, `table.pack`, `table.remove`, `table.sort`, `table.unpack`

Source: [libraries/table.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/table.yaml)

## task library

**Functions:** `task.spawn`, `task.defer`, `task.delay`, `task.desynchronize`, `task.synchronize`, `task.wait`, `task.cancel`

Source: [libraries/task.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/task.yaml)

## utf8 library

**Values / properties:** `utf8.charpattern`

**Functions:** `utf8.char`, `utf8.codes`, `utf8.codepoint`, `utf8.len`, `utf8.offset`, `utf8.graphemes`, `utf8.nfcnormalize`, `utf8.nfdnormalize`

Source: [libraries/utf8.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/utf8.yaml)

## vector library

**Values / properties:** `vector.zero`, `vector.one`

**Functions:** `vector.create`, `vector.magnitude`, `vector.normalize`, `vector.cross`, `vector.dot`, `vector.angle`, `vector.floor`, `vector.ceil`, `vector.abs`, `vector.sign`, `vector.clamp`, `vector.lerp`, `vector.max`, `vector.min`

Source: [libraries/vector.yaml](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/libraries/vector.yaml)

## Godot compatibility rules

- Luau globals and standard library members must retain Luau calling conventions, truthiness, string/table semantics, numeric behavior, errors and multiple returns.
- Roblox globals such as `game`, `workspace`, `script`, `plugin`, `shared`, `Enum`, `Instance`, `task`, `typeof` and `warn` are engine/runtime facilities and need context-aware adapters.
- Scheduler functions (`task.spawn`, `task.defer`, `task.delay`, `task.wait`, `task.cancel`) must cooperate with Luau coroutines and Godot's frame loop without blocking it.
- Each listed function needs a runtime registration test and behavioral conformance tests against the pinned Luau release.

## Godot-side implementation targets

| Luau API group | Godot-side mapping | Rule |
|---|---|---|
| Lua globals (assert, error, pcall, xpcall, type, tostring, pairs, ipairs, next, select, rawget/rawset, metatables, etc.) | Official Luau VM runtime | Keep native Luau behavior; do not translate into GDScript equivalents. |
| math | Luau VM math library; Godot math primitives may back verified operations | Test rounding, numeric precision, NaN/infinity, radians and random behavior. |
| string | Luau byte-string/pattern implementation | Do not substitute Godot Unicode String or PCRE semantics. |
| table | Luau table implementation | Do not substitute Godot Array/Dictionary; preserve identity, metatables and nil behavior. |
| coroutine | Luau coroutine engine + cooperative scheduler | Never equate Luau coroutines with Godot Threads. |
| utf8 | Luau UTF-8 library | Preserve byte offsets and invalid-sequence behavior. |
| bit32 | Fixed-width 32-bit adapter or native Luau implementation | Preserve unsigned masking and shift behavior. |
| buffer | Bounds-checked PackedByteArray-backed userdata | Preserve byte order, bit offsets, binary strings and bounds errors. |
| debug | Restricted Luau VM diagnostics | Never expose host process or unrestricted Godot internals. |
| os | Luau-compatible time/date adapter | Respect Roblox sandbox restrictions and documented supported members. |
| vector | Luau vector value implementation | Do not conflate native Luau vector with Roblox Vector2/Vector3. |
| task | Luau coroutine scheduler integrated with Godot frame/timer events | Preserve spawn/defer/delay/wait/cancel semantics without blocking frames. |
| Roblox globals: game/workspace/script | DataModel and script-context registry | Stable Roblox Instance identity and context-specific references. |
| Roblox globals: Instance.new | DataModel class factory | Roblox class defaults, identity, parenting and creatability checks. |
| Roblox globals: typeof | Roblox-aware type dispatcher | Return Roblox/Luau types rather than Godot Variant type names. |
| Roblox globals: print/warn | Structured runtime logging | Preserve arguments and severity; attach script/session context. |
| Roblox globals: require | ModuleScript loader | Cache by module identity and execution context; handle cycles and errors. |
| Roblox globals: shared/_G | Scoped Luau environment | Do not share state across clients, servers or separate game sessions. |

The standard libraries remain Luau APIs. GDScript functions are implementation primitives only; a script written for Roblox should continue to call the same Luau function names.
