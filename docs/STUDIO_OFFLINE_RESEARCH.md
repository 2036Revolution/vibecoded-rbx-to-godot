# Studio Offline Research Reference

This document records architectural observations from the public
[Roblox-Devs/studio-offline repository](https://github.com/Roblox-Devs/studio-offline)
and its [release archive](https://github.com/Roblox-Devs/studio-offline/releases).
It is a research reference for this Godot project, not a dependency or an instruction
to execute the original binaries.

## Reviewed source and release

- Repository: `Roblox-Devs/studio-offline`
- Reviewed branch: `main`
- Latest release observed during research: `v1.3`
- Release date: 2026-01-31
- Release asset: `studio_offline_release.zip`
- Published SHA-256: `cfb7a28ae5aadeb31b15d65cab3e1811a8ff1f292e7a8b12e27dac6c3aafed38`
- Release notes: fixes for materials and mesh importing.

The release archive is useful for studying the shipped layout and bundled local
resources. Binary payloads are not executed as part of this project.

## Architecture observed

The project has two distinct components:

1. A Windows client DLL that hooks selected Studio URL/security functions and
   redirects requests to localhost.
2. A Rust/Axum local HTTP server that responds to Studio endpoints and serves
   locally cached asset files.

The client code uses Windows-specific APIs, signature scanning, and MinHook.
That implementation is not portable to macOS or Godot and should not be copied
into our runtime.

The server binds to `127.0.0.1:80` and provides, among others:

- Asset delivery by query ID and by path.
- Batch asset delivery at `/v1/assets/batch`.
- Client settings, OAuth, upload, telemetry, and application-config routes.
- Static file serving from a local assets directory.

The server distinguishes three modes:

- **Asset Grab Mode:** requests asset delivery using a configured Roblox session
  cookie and caches downloaded bytes.
- **Regular Mode:** serves previously cached local assets.
- **Reflection Mode:** redirects asset requests to Roblox's asset-delivery endpoint.

The repository README explains that assets must be preloaded; the bundled Baseplate
is the only preloaded place called out in the documentation. It also notes that
rigs, animations, and other assets can be collected by opening and playing the
target place during the asset-grab process.

## Design lessons for the Godot platform

These are architectural lessons, not an instruction to reproduce Studio's private
or undocumented endpoints exactly.

1. **Separate asset resolution from rendering.** Resolve an asset identifier to a
   typed asset record and a local content object; let the rendering/import layer
   consume that object.
2. **Use a local content cache.** Cache by stable asset identity plus any format or
   representation variant that changes the bytes. Verify content hashes and avoid
   treating a missing cache entry as a valid empty asset.
3. **Support batch resolution.** A place load can request many meshes, textures,
   sounds, animations, and other resources. Batch lookup reduces overhead.
4. **Keep offline and online policies explicit.** A local-only mode should never
   silently attempt network access. An online cache-fill mode should have clear
   authentication, permission, and rate-limit handling.
5. **Model asset types explicitly.** The reference project maintains a mapping from
   asset type names to numeric identifiers. Our importer should instead use a
   central typed registry with format validation and import handlers.
6. **Make imports deterministic.** Record source ID, source hash, representation,
   importer version, and generated resource path so assets can be re-imported
   reproducibly.
7. **Treat place content and runtime services separately.** A local asset server
   does not provide DataStores, networking, replication, or Roblox service
   semantics. Those need independent Godot implementations.

## Security and compatibility boundaries

- Do not embed or request the user's Roblox `.ROBLOSECURITY` cookie in this
  Godot project.
- Do not reuse the reference project's binary hooks, executable, or DLLs as a
  dependency.
- Do not assume its private endpoint behavior is a stable public Roblox contract.
- Prefer documented public formats, owned exports, and explicit user-provided
  archives for content import.
- Validate file type, size, hash, and parser limits before importing untrusted
  assets.

## Sources reviewed

- [Studio Offline repository](https://github.com/Roblox-Devs/studio-offline)
- [Studio Offline README](https://github.com/Roblox-Devs/studio-offline/blob/main/readme.md)
- [Studio Offline releases](https://github.com/Roblox-Devs/studio-offline/releases)
- [Asset delivery route implementation](https://github.com/Roblox-Devs/studio-offline/blob/main/server/src/routes/assets.rs)
- [Asset type mapping](https://github.com/Roblox-Devs/studio-offline/blob/main/server/src/asset_types.rs)
- [Client hook implementation](https://github.com/Roblox-Devs/studio-offline/blob/main/client/studio_offline/src/hooks.rs)
