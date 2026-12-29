# Full Roblox API Compatibility Program

> Status: implementation plan and audit contract. This document does not claim that listed APIs are already implemented.
> Branch: `feature/full-roblox-api-compatibility`

## Existing catalogue audit findings

The repository's generated engine catalogue currently identifies API snapshot **Roblox production build 0.751.0.7511598 (2026-12-17)** and reports **983 classes, 9,294 direct class members, 4,433 properties, 3,674 methods/functions, 1,166 events, 21 callbacks and 682 enums**. This is the initial audit baseline, not a runtime coverage count.

A cross-check against the current Creator Hub Player reference found that the generated `Player` class section does not list the documented `CharacterAdded`, `CharacterRemoving` or `CharacterAppearanceLoaded` events, even though the official reference documents all three. The catalogue-generation/audit pipeline must therefore be checked for omissions and cross-validated against Creator Hub documentation; a raw API dump count alone is not sufficient evidence of completeness.

The current catalogue also lists `Players.PlayerAdded` and `PlayerRemoving`, the player lookup methods, `Player.Character`, `DataStoreService` factory/budget methods, `GlobalDataStore` Get/Set/Update/Remove/Increment methods, and `HttpService.RequestAsync`/GetAsync/PostAsync/JSON helpers. Their presence in the catalogue is reference coverage only: they are not implemented by the current runtime.

## Compatibility target

The target is the complete, version-pinned Roblox Engine API surface represented by the official Roblox API dump, plus the Luau globals, standard libraries, and Roblox datatypes. This means classes, inherited and direct properties, methods, events, callbacks, enums, constructors, operators, and service behavior—not only a hand-picked list of popular methods.

Original Roblox Luau source must run without translation to GDScript. Godot is the backend. Roblox identity, lifecycle, argument/return behavior, errors, security restrictions, and event ordering must be preserved.

“Entire API” is version-relative. Each release must pin an API dump revision and publish a coverage report against that exact revision. New Roblox API additions must appear as new audit entries rather than silently being treated as supported.

## Non-negotiable status rules

Every API member must have exactly one status:

- **Implemented** — working behavior with automated conformance tests.
- **Partial** — a working subset with explicit missing semantics and tests.
- **Planned** — design exists, but behavior is not implemented.
- **Restricted** — intentionally gated by execution context, capability, permission, or security level.
- **Unavailable** — cannot or will not be supported on this platform; explain why.
- **Unverified** — evidence is insufficient.

A declaration, type stub, documentation page, parser entry, method name, or Godot signal is not implementation evidence. No member becomes Implemented without behavior tests. Inherited members must be resolved and tested on applicable subclasses.

## Required API inventory

Generate and maintain a machine-readable inventory from the pinned official Roblox API dump. Include:

1. Every class and superclass relationship.
2. Every direct and inherited property, including type, default, read/write behavior, tags, serialization and security metadata.
3. Every method, overload, parameter, default, return type, thread-safety tag, security tag and deprecation tag.
4. Every event and callback, including argument/return signatures and connection behavior.
5. Every enum, enum item, value and alias.
6. Every datatype constructor, property, method, operator and conversion.
7. Every service and its creation/access rules.
8. All global functions, globals and standard-library exports supplied by the pinned Luau/Roblox runtime.

For each inventory entry, record the runtime adapter, source implementation, tests, platform constraints, security policy and compatibility status. Add a CI check that detects newly added, removed, or changed API dump members and fails if the coverage ledger has not been updated.

## First required implementation tranche: players and character lifecycle

Implement the following as real Luau-visible APIs, not just GDScript signals:

- `Players` service and `Players.LocalPlayer` in client context.
- `Players.PlayerAdded`, `PlayerRemoving`, `GetPlayers()`, `GetPlayerByUserId()`, and `GetPlayerFromCharacter()`.
- Player identity, UserId, Name, DisplayName, membership and lifecycle.
- `Player.Character`, `CharacterAdded`, `CharacterRemoving`, `LoadCharacter()`, and `LoadCharacterAsync()` where applicable.
- Character spawn, replacement, removal, respawn ordering, and cleanup of connections/tasks.
- `Player.CharacterAppearanceLoaded` and appearance loading only when the appearance subsystem is implemented; otherwise mark it Partial/Unavailable with a clear reason.
- Correct server/client context behavior and deterministic event ordering.

Tests must cover connecting before and after a player joins, multiple players, removal, respawn, character replacement, listener disconnection, destroyed Instances, and callback errors.

## Second required implementation tranche: persistence

Implement a platform-neutral DataStore-compatible backend with an explicit provider interface. Do not pretend that Roblox-hosted DataStores are available outside Roblox or imply access to Roblox's backend.

Required API surface includes, at minimum:

- `DataStoreService:GetDataStore()`, `GetGlobalDataStore()` where supported, and ordered data store creation/access.
- `GlobalDataStore:GetAsync()`, `SetAsync()`, `UpdateAsync()`, `RemoveAsync()`, `IncrementAsync()`, `GetVersionAsync()`, `ListVersionsAsync()`, `GetVersionAtTimeAsync()`, and `RemoveVersionAsync()` where supported by the pinned API.
- `OrderedDataStore:GetSortedAsync()` and the page/advance operations on returned pages.
- KeyInfo and version metadata, user IDs and metadata, scope handling, serialization, request budgets, throttling, retries, cancellation, and error behavior.
- MemoryStore APIs as a separate ephemeral/TTL-backed service, not as aliases for persistent DataStores.

Use a configurable Godot/server-side storage provider (for example a local development provider and a remote authoritative provider). Define atomic UpdateAsync behavior, concurrency conflict handling, limits, and durability. Never put privileged provider credentials in clients. Add tests for missing keys, nil values, malformed values, concurrent updates, throttling, provider failures, versions, and ordered sorting.

## Third required implementation tranche: HTTP and JSON

Implement `HttpService` through an explicit network capability and policy layer:

- `RequestAsync()`, `GetAsync()`, `PostAsync()`, `JSONEncode()`, `JSONDecode()`, `GenerateGUID()`, `UrlEncode()`, `UrlDecode()`, `GetSecret()` and other members present in the pinned inventory.
- Request method, headers, body, response status, response headers, timeout, TLS validation, redirect policy, cancellation and error semantics.
- Domain allowlists, private/local network protections, request/response size limits, rate limits, credential/secret redaction and server/client restrictions.
- Secrets must never be exposed to untrusted client scripts or logs. Do not silently grant arbitrary Internet access to imported scripts.
- Tests for success, non-2xx responses, malformed JSON, invalid URLs, TLS errors, timeout, redirects, blocked hosts, rate limits and oversized bodies.

## Remaining API families: complete coverage, not optional examples

Audit and implement every supported member in the pinned inventory across these families:

- Core DataModel, Instance, attributes, tags, collection and object lifecycle.
- Workspace, WorldRoot, BasePart, Model, terrain, physics, collision, raycasts, overlaps, assemblies, joints, welds, constraints and attachments.
- All Roblox datatypes and enum types, including constructors, operators, equality, conversions and edge cases.
- Script, LocalScript, ModuleScript, require caching, execution context, scheduler, task and coroutine integration.
- All services: players, run loop, input, GUI, sound, lighting, teams, storage, HTTP, tweening, collection, text/chat, localization, pathfinding, navigation, analytics, marketplace, policy, teleport, badges, groups, voice and other services present in the dump.
- All GUI classes, properties, methods, events, callbacks, layout, input, focus, rendering and accessibility behavior.
- Animation, humanoids, tools, character appearance, avatar, camera, controls and player lifecycle.
- Audio, effects, particles, beams, trails, lights, post-processing, materials, textures and asset loading.
- Networking, replication, remotes, bindables, serialization and server/client authority.
- Messaging, memory stores, data stores and other persistence/messaging services.
- Text filtering, chat, localization, policy and moderation-sensitive APIs, with safe platform-appropriate equivalents or explicit restrictions.
- Plugin-only, Studio-only, editor-only, privileged, deprecated and platform-specific APIs, each explicitly classified rather than accidentally exposed.

## Implementation architecture

- Keep Roblox class identity and Roblox values as the source of truth; Godot nodes/resources are backend representations.
- Use a central class/member registry generated or validated against the API inventory.
- Use typed adapters for values, arguments, return values, errors, signals and callbacks.
- Implement RBXScriptSignal and RBXScriptConnection semantics centrally, including Connect, Once, Wait, Disconnect and Connected.
- Implement a persistent Luau VM/session and cooperative scheduler before relying on yielding APIs.
- Keep server, client, plugin/editor and command contexts separate. Enforce Roblox security tags and project capability policy.
- Define platform-neutral interfaces for persistence, networking, assets, identity and multiplayer transport.
- Preserve deterministic lifecycle and event ordering where Roblox documents it.
- Never expose unrestricted Godot, filesystem, process, native, or network APIs to game scripts.

## Conformance and release gates

For every API entry, tests must validate the documented signature, argument validation, return values, errors, state changes, event order, lifecycle, security context and edge cases as applicable.

Required automated suites:

1. Inventory completeness and drift detection against the pinned API dump.
2. Luau-visible API registration and lookup tests.
3. Per-member behavior/conformance tests.
4. Cross-class inheritance and property validation tests.
5. Server/client/plugin context and security tests.
6. Lifecycle, scheduler, event and cancellation tests.
7. Serialization, persistence, networking and failure-injection tests.
8. Real-world unmodified Roblox Luau fixture tests.

A release report must list exact counts for Implemented, Partial, Planned, Restricted, Unavailable and Unverified entries. Do not claim “full Roblox API compatibility” until every entry in the pinned target inventory is either Implemented with passing tests or explicitly Restricted/Unavailable with a documented platform/security reason accepted as part of the compatibility contract. Any meaningful unimplemented public API means full compatibility has not been achieved.

## Current repository baseline

The existing repository is a foundation, not a full engine implementation:

- The native Luau runner currently creates a fresh VM per execution and exposes a small set of safe libraries plus print capture.
- The DataModel currently has a small initial service list and a minimal Instance hierarchy.
- The current Instance signals are internal Godot-side signals; they are not yet a complete Luau-visible RBXScriptSignal system.
- Player lifecycle, character lifecycle, DataStore behavior and HttpService request behavior are not implemented as Roblox-compatible runtime APIs.
- The generated API catalogue is documentation/inventory input, not proof of runtime coverage.

The implementation must proceed in dependency order: persistent Luau sessions and scheduler; DataModel/Instance and signal foundations; player/character lifecycle; datatypes and core services; HTTP and persistence providers; then the remaining service/API families. Work may be parallelized only where dependencies are satisfied.
