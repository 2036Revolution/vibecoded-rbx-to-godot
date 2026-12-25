# Build the native Luau extension on macOS

This is the first native execution proof of concept. It embeds the official Luau compiler and VM in a Godot GDExtension.

## Requirements

- macOS (Apple Silicon is the first target).
- Godot 4.3 or newer.
- Xcode Command Line Tools.
- CMake 3.21 or newer.
- Python 3.
- Git.

Install CMake if needed:

```sh
brew install cmake python
```

Install command-line developer tools if needed:

```sh
xcode-select --install
```

## Build

From the repository root:

```sh
chmod +x scripts/build_luau_extension.sh
./scripts/build_luau_extension.sh
```

The first build downloads the official `godot-cpp` and `luau` source repositories through CMake FetchContent and compiles the extension. It requires an internet connection and may take several minutes. Build files are kept in `build/native`; the resulting extension is written to `native/bin/libroblox_luau.dylib`.

Open the Godot project after the build. The extension configuration is in `native/roblox_luau.gdextension`.

## Test

Run from the repository root:

```sh
godot --headless --path . --script res://tests/luau_extension_smoke_test.gd
```

The test checks:
- The extension class registers.
- A Luau script executes.
- `print()` output is captured.
- Syntax errors are returned.
- Runtime errors are returned.

## Current limitations

- This is a Luau VM proof of concept, not a Roblox emulator.
- The VM currently runs a fresh state for each call.
- No Roblox globals (`game`, `workspace`, `script`) or Roblox services are exposed yet.
- No yielding, `task` scheduler, ModuleScript loader, or script lifecycle exists yet.
- Scripts have no Godot or network access through this extension.
- Instruction/time and memory quotas are not implemented. Do not run untrusted scripts in this proof of concept.
- The native extension has not yet been built or tested on the user's Mac. Treat it as experimental until the smoke test passes.

## Dependency versions

CMake currently fetches the Godot 4.3 stable `godot-cpp` branch and the Luau `master` branch. These are moving references for the initial experiment; a known-good commit pair must be pinned after the first successful build.
