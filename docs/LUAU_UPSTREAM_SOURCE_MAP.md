# Official Luau Upstream Source Map and Godot Integration Guide

> **Purpose:** Document the official `luau-lang/luau` source repository as the language/runtime foundation for this project. This guide explains what upstream contains, which parts matter to the Godot implementation, what should be reused instead of reimplemented, and what remains project-owned work.
>
> **Status:** Research and implementation guide. This document is not evidence that every upstream component is integrated or that Roblox compatibility is complete.
>
> **Reviewed:** 2026-12-26  
> **Upstream repository:** https://github.com/luau-lang/luau  
> **Upstream default branch:** `master`  
> **Reviewed upstream tree commit:** `658989e5a686c2983fc47bbf28c20a4733aef232`  
> **Reviewed upstream tree size:** 2,127 tracked paths (recursive Git tree; not a line-by-line audit of every file).

---

## 1. What the official repository is

Luau is a fast, small, safe, gradually typed, embeddable scripting language derived from Lua. It is used by Roblox and other projects. The upstream repository contains the language implementation and associated developer tools; the separate Luau documentation site and RFC repository explain language behavior and design decisions.

Primary upstream references:

- [Official Luau source repository](https://github.com/luau-lang/luau)
- [Upstream README](https://github.com/luau-lang/luau/blob/master/README.md)
- [Upstream CMake build definition](https://github.com/luau-lang/luau/blob/master/CMakeLists.txt)
- [Upstream source target list](https://github.com/luau-lang/luau/blob/master/Sources.cmake)
- [Luau language documentation](https://luau.org/)
- [Luau documentation source](https://github.com/luau-lang/site)
- [Luau RFCs](https://github.com/luau-lang/rfcs)

**Important distinction:** the upstream repository provides a language compiler, bytecode implementation, VM, analysis/type-checking tools, optional native code generation, and supporting tools. It does not provide the Roblox engine. It does not implement Roblox's DataModel, Instances, services, physics, replication, UI, or asset system.

The project must therefore use upstream Luau for the language itself and implement its Roblox-like engine layer separately.

## 2. Snapshot and review scope

The recursive Git tree for the reviewed upstream commit contained 2,127 tracked paths and was not marked truncated by GitHub. The major source areas include:

| Upstream area | Tracked paths in reviewed tree | Role |
|---|---:|---|
| `Analysis/` | 176 | Type checking, linting, autocomplete, module analysis, diagnostics |
| `Ast/` | 22 | Lexer, parser, syntax tree, source locations, pretty printing |
| `Bytecode/` | 18 | Bytecode construction, operations, validation, dumps and graph tools |
| `CLI/` | 29 | Command-line frontends and supporting code |
| `CodeGen/` | 95 | Optional native code generation and machine-code lowering |
| `Common/` | 21 | Shared types, utilities, bytecode definitions and wire-format helpers |
| `Compiler/` | 23 | Source/AST to Luau bytecode compilation |
| `Config/` | 10 | Configuration, modes, aliases and lint settings |
| `Inliner/` | 11 | Bytecode/VM inlining support |
| `Require/` | 16 | Configurable require-by-string/module navigation support |
| `VM/` | 60 | Runtime, execution, garbage collection, tables, coroutines and built-ins |
| `tests/` | 972 | Unit, conformance, compiler, analysis, VM and code-generation tests |
| `bench/` | 358 | Benchmarks and performance workloads |
| `extern/` | 225 | External support code used by tools/tests |
| `fuzz/` | 18 | Fuzzing targets and input definitions |
| `tools/` | 49 | Test, debugging, profiling, statistics and developer utilities |

Counts describe paths in that upstream snapshot, including nested files; they are not counts of public APIs or features.

### Review limitations

This is a repository-wide structural inventory plus targeted inspection of the upstream README, CMake target graph, source manifest, and representative public headers (parser/AST, compiler API, VM API, library API, analysis frontend, config, require and code generation). It is **not** a manual review of all 2,127 files, every implementation line, every test, or every platform-specific code path. The upstream project changes; refresh the pinned tree and this map when upgrading Luau.

Do not describe this as a security audit or a complete behavioral verification of upstream.

## 2.1. Safety precautions before using upstream or third-party code

**Do not treat a repository as safe merely because it is popular, linked by the official project, or builds successfully.** The official Luau repository is the preferred source for Luau itself, but every dependency update and integration change still needs review.

Before downloading, building, updating or integrating code:

1. **Verify the source.** Use the official `luau-lang/luau` repository and confirm the owner, repository URL and selected commit. Do not substitute similarly named forks or mirrors without a separate review.
2. **Pin exact revisions.** Never use an unpinned moving branch for a reproducible build. Record the commit hash and review the diff before upgrading.
3. **Inspect build and automation files.** Review CMake scripts, submodule declarations, package manifests, shell scripts, GitHub Actions and downloaded build tools. Do not run unfamiliar scripts or prebuilt binaries just because a README recommends them.
4. **Build from reviewed source.** Prefer reproducible builds in a clean, disposable environment. Avoid giving build tools unnecessary access to personal files, credentials, tokens or production services.
5. **Audit dependencies and licenses.** Check every added submodule/transitive dependency, its license, maintenance status and relevant security advisories. Preserve all required notices. Do not copy code from repositories with missing or incompatible licenses.
6. **Keep changes isolated.** Integrate Luau in a dedicated native dependency/build area. Do not overwrite unrelated project files or modify the user's RBXL/RBXLX assets as part of a Luau update. Back up important project files and commit a clean baseline before significant changes.
7. **Treat game scripts as untrusted input.** Luau sandboxing is not a complete security boundary by itself. Do not expose filesystem access, process execution, arbitrary native calls, secrets or unrestricted networking to scripts. Add memory/instruction/time limits, cancellation and per-session isolation, and validate every native/Godot binding.
8. **Test before accepting changes.** Run the upstream test suite and the project's integration tests after changes. Check startup, script execution, error handling, memory behavior, coroutine scheduling and supported platforms. Do not call an integration complete based only on a successful compile or demo.
9. **Keep rollback possible.** Preserve the previous known-good dependency revision and build artifacts. If tests fail or unexpected behavior appears, revert the dependency change rather than layering unverified fixes on top.

**Project rule:** no third-party fork, decompiler, binary package or copied code should become a runtime dependency until its source, license, build process, security implications and compatibility have been reviewed and explicitly documented. Research references are not approved dependencies.

## 3. Upstream source tree, subsystem by subsystem

### 3.1 `Ast/` — lexical analysis, parsing and syntax trees

Key responsibilities:

- Tokenization and lexical rules.
- Parsing Luau source into syntax/AST structures.
- Parsing expressions and type expressions.
- Source locations and parse diagnostics.
- AST visitors, node structures and pretty-printing support.

Representative public headers include `Ast/include/Luau/Lexer.h`, `Parser.h`, `Ast.h`, `ParseOptions.h`, `ParseResult.h`, and `Location.h`.

**Godot project use:** do not write a second Luau parser in GDScript. The official compiler already uses this parser. The project may use parser/AST APIs for editor diagnostics or source tooling later, but execution should go through the official compiler/VM APIs.

### 3.2 `Compiler/` — compile Luau source to bytecode

Key responsibilities:

- Compiling source code (through the AST) into Luau bytecode.
- Compiler options, optimization and debug-information controls.
- Compile-time knowledge of built-ins and vector construction options.
- Public embedding interface in `Compiler/include/luacode.h`.

The upstream README's embedding flow is conceptually:

1. Create a Luau state with the VM API.
2. Call `luau_compile()` on source text.
3. Call `luau_load()` to load the produced bytecode into the state.
4. Execute the loaded chunk through the VM API.
5. Release the compiler-produced bytecode buffer.

The compiler and VM are separate components by design. A deployment that only needs to execute already-compiled bytecode may not need to ship the compiler, but this project intends to accept source scripts, so the compiler is required.

**Godot project use:** compile source and report compile/load errors with source and chunk identifiers. Preserve line/debug information needed for stack traces. Do not confuse compilation with static type checking.

### 3.3 `Bytecode/` and `Common/` — bytecode format and shared foundations

`Bytecode/` contains bytecode-building and analysis support, including operation definitions, validation, graph/dump utilities and related helpers.

`Common/` contains shared utilities and common bytecode-related definitions, including bytecode wire-format helpers.

**Godot project use:** treat bytecode as an internal upstream compiler/VM contract. Do not hand-author bytecode, patch opcodes, or assume bytecode is stable across arbitrary upstream versions. Pin one upstream revision and rebuild compiler and VM together. If bytecode is persisted or cached, include a version/hash strategy and reject incompatible artifacts cleanly.

### 3.4 `VM/` — actual script execution

Key responsibilities include:

- Luau value representation and stack operations.
- Tables, closures, functions, userdata and metatables.
- Execution engine and bytecode dispatch.
- Garbage collection and memory management.
- Coroutines and yield/resume behavior.
- Built-in runtime functions and standard libraries.
- Error propagation and debug/stack information.
- Sandboxing helpers and host embedding interfaces.

Important public headers include:

- `VM/include/lua.h` — core VM C API and state/value/stack operations.
- `VM/include/lualib.h` — auxiliary/library APIs and standard library registration.
- `VM/include/luaconf.h` — build/configuration definitions.

The VM is based on the Lua 5.x API shape but Luau has meaningful differences. Follow Luau's own API documentation and headers rather than assuming stock Lua behavior. One documented difference is that Luau requires source compilation to bytecode before loading; another is the lack of `__gc` support in favor of `lua_newuserdatadtor`.

**Godot project use:** this is the execution core to embed in the native GDExtension. Keep VM state ownership explicit. The current project proof of concept is not yet a persistent Roblox script environment.

### 3.5 `Analysis/` — static type checking, linting and editor analysis

Key responsibilities include:

- Gradual type checking and inference.
- Type constraints, normalization, unification and type graph operations.
- Module dependency analysis.
- Lint diagnostics.
- Autocomplete and editor-facing analysis.
- Source/configuration resolution and diagnostics.

The frontend and analysis APIs are separate from normal VM execution.

**Godot project use:** use this subsystem for optional static analysis, editor diagnostics and type-aware tooling. It is not required to execute a script. Static annotations must not be mistaken for runtime enforcement. Roblox-specific types and globals require project-maintained definitions/configuration; upstream Luau does not automatically know the Roblox API surface.

### 3.6 `Config/` — analysis and lint configuration

Contains configuration parsing and settings such as strictness modes, globals, aliases and lint configuration, including `.luaurc` handling.

**Godot project use:** define how project scripts are configured and which Roblox globals/type definitions are available to analysis. Do not silently inherit arbitrary host filesystem configuration when running untrusted content.

### 3.7 `Require/` — module path resolution support

Provides a configurable require-by-string facility whose host supplies navigation callbacks and context. The upstream interface is not itself a Roblox ModuleScript implementation.

**Godot project use:** Roblox-style `require(ModuleScript)`, module identity, caching, circular dependencies, script ownership and execution-context rules remain project responsibilities. Evaluate upstream Require as a possible helper only after matching its resolver model to the DataModel. Do not assume it reproduces Roblox ModuleScript behavior out of the box.

### 3.8 `CodeGen/` — optional native code generation

Provides optional native code generation and lowering for supported targets/configurations. It is an optimization path, not the basic requirement for correct script execution.

**Godot project use:** defer native code generation until the interpreter integration is stable, portable and profiled. Correctness, safe yielding, memory limits, script isolation and cross-platform behavior take priority. Native code generation may complicate sandboxing and debugging; evaluate it separately.

### 3.9 `Inliner/` — optimization support

Contains inlining functionality associated with VM/bytecode optimization.

**Godot project use:** no separate project implementation is required. Treat this as upstream compiler/runtime internals. Preserve debug behavior and compatibility by using upstream build targets as intended.

### 3.10 `CLI/` — developer command-line tools

The upstream CMake project defines command-line programs including:

- `luau` — REPL and script runner.
- `luau-analyze` — type checker and linter.
- `luau-ast` — AST-related inspection.
- `luau-reduce` — test-case reduction.
- `luau-compile` — compile source to bytecode.
- `luau-bytecode` — bytecode inspection.

These tools are useful for local development and regression testing. They are not all required to ship the Godot runtime.

### 3.11 `tests/` — upstream behavior and regression suite

The upstream suite includes C++ unit tests and Luau conformance tests, plus focused tests for compiler, parser, VM, type checker, linter, bytecode, require, code generation and related components.

**Godot project use:**

- Run relevant upstream tests when changing or upgrading the vendored Luau source.
- Add project-owned tests for the native GDExtension boundary and Roblox behavior.
- Keep upstream tests distinguishable from project tests.
- Add regression cases for every bug found in the bridge.
- A passing upstream suite does not prove Roblox API compatibility.

### 3.12 `bench/`, `fuzz/` and `tools/`

- `bench/`: performance benchmarks and workloads.
- `fuzz/`: fuzz targets for parser/compiler/analysis-related inputs.
- `tools/`: debugging, profiling, test management, golden-file and performance utilities.

**Godot project use:** benchmarks can inform optimization decisions; fuzzing is valuable for parser/compiler boundaries and native bindings. These tools are upstream development aids, not runtime features.

### 3.13 `extern/` and repository maintenance files

`extern/` contains supporting third-party code used by upstream tools/tests. The root also contains CMake/Make build files, CI workflows, contribution guidance, security policy, formatting configuration and license files.

Do not assume every upstream external component is shipped in a minimal runtime build. Check actual target linkage and build options before attributing or packaging transitive tools.

## 4. CMake targets and what the Godot extension needs

The upstream CMake project defines separate library targets, including:

| Target | Responsibility | Initial Godot need |
|---|---|---|
| `Luau.Common` | Shared utilities | Transitive dependency |
| `Luau.Ast` | Parser/AST | Transitive compiler dependency |
| `Luau.Bytecode` | Bytecode support | Transitive compiler dependency |
| `Luau.Compiler` | Source-to-bytecode compiler | **Required** for source scripts |
| `Luau.VM` | Bytecode execution/runtime | **Required** |
| `Luau.Analysis` | Type checking/linting | Optional tooling phase |
| `Luau.Config` | Analysis/configuration | Optional with Analysis |
| `Luau.Require` | Require-by-string helper | Optional; assess against ModuleScript semantics |
| `Luau.CodeGen` | Native code generation | Optional optimization |
| `Luau.Inliner` | Inlining support | Upstream internal dependency |
| CLI/test targets | Developer tools and tests | Development/CI only |

The upstream README explicitly identifies `Luau.Compiler` and `Luau.VM` as the minimum libraries for embedding source execution. CMake target dependencies may pull in supporting libraries automatically.

### Build configuration cautions

Upstream CMake options include CLI, tests, web build, warnings-as-errors, shared/static libraries, C API export configuration and vector representation options. Do not change vector precision/layout or shared-library export settings casually: they affect ABI/value representation and must match the host bindings.

For this project:

- Build only required targets for the native extension where possible.
- Keep compiler and VM from the exact same upstream commit.
- Prefer static linking initially if that matches the current GDExtension packaging.
- Record compiler, CMake, Godot and godot-cpp versions.
- Build and test macOS arm64 first, then validate Windows/Linux separately.
- Keep upstream build options explicit and reproducible in CI.

The official upstream README currently documents CMake builds and a Makefile path for Linux/macOS. Follow the instructions at the pinned revision rather than copying commands from an older Luau release.

## 5. Mapping Luau upstream to this project's architecture

| Project responsibility | Upstream source to use | What this project must still implement |
|---|---|---|
| Luau syntax/parser | `Ast/`, `Compiler/` | Editor integration and project diagnostics |
| Source compilation | `Compiler/`, `Bytecode/`, `Common/` | GDExtension wrapper, chunk lifecycle, error transport |
| Script execution | `VM/` | Persistent sessions, script ownership, execution contexts |
| Language standard libraries | `VM/` | Select safe libraries and document any deliberate omissions |
| Type checking/linting | `Analysis/`, `Config/` | Roblox globals/types, project config, Godot editor UI |
| Module path helper | `Require/` | Roblox ModuleScript identity/cache/semantics |
| Coroutines | `VM/` | Cooperative scheduler, Godot frame integration, cancellation |
| Native optimization | `CodeGen/`, `Inliner/` | Optional platform policy and sandbox evaluation |
| Roblox Instances | None; not provided by Luau | DataModel, inheritance, properties, parenting, lifecycle |
| Roblox datatypes | Luau supports values/userdata but not Roblox's engine API | Vector3, CFrame, Color3, Enum, sequences, etc. |
| Roblox services | None | game/workspace/Players/RunService/etc. |
| Physics/rendering/audio/input | None | Godot backend adapters and compatibility behavior |
| Networking/replication | None | Client/server model, remotes, serialization, authority |
| Asset loading | None | RBXM/RBXMX, asset resolver, permissions and caching |

### Core architectural rule

The Luau VM must not become the source of truth for Roblox Instances. Keep the project DataModel as the identity-preserving object graph. Expose controlled references/wrappers to Luau so scripts can read and mutate DataModel state. Godot nodes/resources are backend representations, not replacements for Roblox Instance identity.

## 6. Runtime integration requirements

The current native proof of concept establishes that the project can compile and execute a basic Luau chunk. It does not yet establish a complete script runtime.

The following work remains necessary.

### 6.1 Persistent VM/session ownership

- Define who owns each `lua_State` and how long it lives.
- Do not create and destroy a fresh state for every script execution once persistent script behavior is required.
- Define whether a game/session has one VM with separate Luau threads/environments or multiple isolated states.
- Keep ModuleScript cache scope and globals consistent with the chosen execution model.
- Ensure references are released when scripts, Instances, worlds or sessions are destroyed.

### 6.2 Controlled environments and security

- Open only explicitly approved libraries and globals.
- Use Luau sandboxing helpers as appropriate, including safe environment setup for isolated script globals.
- Do not expose host filesystem, process execution, arbitrary native calls, editor internals, credentials or unrestricted network access.
- Add memory quotas, instruction/time budgets, cancellation and runaway-script handling.
- Treat native GDExtension methods as privileged capabilities; validate every argument and object lifetime.
- Isolate script errors so one script cannot crash the whole game process.
- Test hostile and malformed inputs; sandboxing alone is not a complete resource-limit strategy.

### 6.3 Coroutines and scheduler

The VM supplies coroutine primitives; it does not automatically provide Roblox's task scheduler or Godot frame timing.

Implement a project-owned scheduler that can:

- Resume Luau threads without blocking the Godot main thread.
- Support delayed, deferred and immediate scheduling queues.
- Resume waiters from timers, events and frame signals.
- Cancel tasks safely.
- Stop callbacks when their script/Instance/session is destroyed.
- Define deterministic ordering where practical.
- Integrate frame delta and physics/render phases without pretending that Godot timing exactly matches Roblox.

### 6.4 Native bridge and value mapping

Define stable conversion and lifetime rules for:

- nil, booleans, numbers and strings.
- Luau tables and functions.
- Luau vectors and buffer values.
- Godot objects and project-owned Roblox Instance wrappers.
- Signals, connections and callbacks.
- Errors, stack traces and source locations.

Avoid converting every table or Instance into a fresh Godot dictionary/object on every access. Preserve identity where scripts can compare, store or use values as table keys. Ensure native callbacks cannot retain dead Godot objects or destroyed script contexts.

### 6.5 Type tooling is not runtime compatibility

Static analysis can describe supported APIs and catch mistakes, but it does not implement those APIs. Maintain Roblox-compatible type definitions that match actual behavior. Mark partial/unavailable members honestly. Runtime tests remain the authority for implementation status.

## 7. Testing plan based on upstream

Use two distinct test layers.

### A. Upstream Luau tests

Run upstream unit and conformance tests for the exact pinned revision. These validate Luau itself and help detect accidental changes from build flags or integration patches.

### B. Project integration and compatibility tests

Create tests for:

1. Compile source, load bytecode and execute.
2. Syntax, compile, runtime and memory errors.
3. Standard library behavior and missing/disabled libraries.
4. Multiple chunks and persistent globals according to the chosen session model.
5. Closures, tables, metatables and identity across native calls.
6. Coroutines, yield/resume, cancellation and scheduler ordering.
7. Memory/time limits and isolation between scripts.
8. Native userdata wrappers and safe object lifetime.
9. DataModel property reads/writes and Instance identity.
10. Signals, callbacks and destroyed-object handling.
11. ModuleScript loading/cache/circular dependency behavior.
12. Roblox API compatibility tests against official Creator Hub/Engine API references.

Every project test should record expected behavior and intentional differences. A test that only checks that a function name exists is insufficient.

## 8. Versioning and update policy

The reviewed source tree commit is:

`658989e5a686c2983fc47bbf28c20a4733aef232`

This is a documentation snapshot, not yet proof that the project's currently built native dependency is pinned to this commit.

Before updating Luau:

1. Select a specific upstream commit/tag.
2. Review upstream release notes, changed public headers, CMake targets and relevant RFCs.
3. Rebuild compiler and VM together.
4. Run upstream unit and conformance tests.
5. Run project native-extension smoke tests.
6. Run project integration and compatibility tests.
7. Review ABI/build changes, vector configuration, sandbox behavior and bytecode compatibility.
8. Update this map and the third-party notices.
9. Record the exact revision in the build configuration and generated build metadata.

Do not silently track the moving `master` branch for reproducible releases. If the dependency is fetched during CI, pin it to a commit.

## 9. License and attribution

The official Luau implementation is distributed under the MIT License. The upstream repository also includes a separate Lua license notice because Luau is based on Lua 5.x implementation code.

When Luau is integrated, preserve the upstream license and applicable notices in the distributed product. The upstream README asks projects embedding Luau to include Luau attribution in user-facing product documentation; using the Luau logo is encouraged when reasonable.

References:

- [Luau LICENSE.txt](https://github.com/luau-lang/luau/blob/master/LICENSE.txt)
- [Lua license notice](https://github.com/luau-lang/luau/blob/master/lua_LICENSE.txt)
- [Upstream README — License](https://github.com/luau-lang/luau#license)

This project's third-party notices must be updated when the dependency is actually vendored/built, including the exact pinned commit and any local modifications. A link in documentation alone is not a substitute for including required license text with distributed binaries/source.

## 10. What Luau does not supply: Roblox compatibility work

Even with the official compiler, VM, standard libraries and analysis tools, the following remain project-owned:

- Roblox global environment: `game`, `workspace`, `script`, `shared`, `_G`, and supported legacy globals.
- Roblox Instance class hierarchy, property metadata, methods and events.
- Instance construction, parenting, cloning, destruction, traversal and attributes.
- Roblox datatypes and exact operators/serialization behavior.
- Script, LocalScript and ModuleScript lifecycle and execution contexts.
- Roblox `task` scheduling semantics and RunService frame events.
- Services such as Players, Workspace, ReplicatedStorage, RunService, TweenService, UserInputService, Lighting and HttpService.
- Physics, parts, assemblies, welds, constraints, raycasts and collision behavior.
- GUI, input, tools, characters, animation, audio and effects.
- RemoteEvents, RemoteFunctions, client/server execution and replication.
- Persistence/DataStore-like behavior and platform-neutral equivalents.
- RBXM/RBXMX integration and asset reference resolution.

These are not missing Luau modules; they are separate engine systems that this project must implement.

## 11. Work order for this project

This follows the repository's existing three-phase roadmap.

### Phase 1 — Luau language/runtime (first)

1. Pin upstream Luau and make the build reproducible.
2. Stabilize the native GDExtension and persistent VM/session ownership.
3. Verify compiler, VM, standard libraries, tables, metatables and value behavior.
4. Implement coroutine primitives and the project scheduler boundary.
5. Add resource limits, cancellation, isolation and error/stack reporting.
6. Add static analysis/type definitions as a separate tooling layer.
7. Run upstream tests and project-owned language/runtime tests.
8. Publish a measured Phase 1 compatibility report.

### Phase 2 — DataModel, Instances and physics (second)

1. Implement identity-preserving Instance wrappers and class metadata.
2. Implement properties, parenting, lifecycle, attributes and signals.
3. Implement Roblox datatypes and conversions.
4. Connect Parts, Models, attachments, joints and constraints to Godot adapters.
5. Test behavior through Luau scripts, not only GDScript.

### Phase 3 — Roblox systems and tasks (third)

1. Implement globals and script classes/contexts.
2. Implement ModuleScript require semantics and task scheduling.
3. Add core services and selected GUI/input/audio/animation systems.
4. Add networking, replication and persistence equivalents.
5. Expand API coverage only with tests and documented compatibility gaps.

Do not mark a phase complete because documentation, class stubs or a smoke test exists. The exit gates in [ROADMAP.md](ROADMAP.md) still apply.

## 12. Current status and honest conclusion

- The official Luau source repository is the correct primary implementation foundation for the language/runtime.
- The repository contains substantially more than a VM: parser/AST, compiler, bytecode support, VM, standard libraries, analysis/type checking, configuration, require support, optional code generation, CLI tools, tests, fuzzers and benchmarks.
- This project should embed upstream compiler + VM rather than recreate Luau.
- Analysis, require helpers and native code generation are optional components whose value must be assessed separately.
- Roblox engine behavior remains project-owned work.
- The reviewed tree and representative interfaces are documented here, but not every upstream source file has been audited line by line.
- The project's current VM proof of concept is not a complete Luau runtime and is not Roblox compatibility.

**Next implementation priority:** pin the official Luau commit in the native build, then complete persistent VM/session ownership, safe environments, coroutine scheduling and integration tests before expanding the Roblox API surface.

---

## Related project documents

- [Implementation roadmap](ROADMAP.md)
- [Architecture](ARCHITECTURE.md)
- [Roblox Luau → Godot compatibility specification](ROBLOX_LUAU_GODOT_COMPATIBILITY.md)
- [Luau runtime integration decision](LUAU_INTEGRATION.md)
- [Native Luau build guide](LUAU_NATIVE_BUILD.md)
- [Third-party notices](../THIRD_PARTY_NOTICES.md)
