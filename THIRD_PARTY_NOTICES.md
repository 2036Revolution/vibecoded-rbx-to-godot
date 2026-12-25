# Third-Party Notices and Research References

This file tracks projects evaluated as possible references or dependencies. Mentioning a project here does not mean its code has been copied or incorporated.

Before importing any code, verify the exact upstream revision and license, preserve required notices, document modifications, and check compatibility with this project's license.

| Project | Intended research area | Upstream license | Current evaluation |
|---|---|---|---|
| [Kubaria](https://github.com/ermak-dev/kubaria) | Broad Godot-based Roblox-compatible runtime and API architecture | MIT (upstream README) | Research reference. Current workflow is Linux-focused and uses a custom Godot fork and a substantial toolchain; not a direct macOS-first dependency. |
| [GodotLuau](https://github.com/Pimpoli/GodotLuau) | C++ GDExtension embedding Luau and implementing Roblox-like APIs | MIT (upstream README) | Strong reference for API behavior. Upstream README lists Windows/Linux binaries and says macOS requires a source build. Evaluate build size and macOS source compilation before adopting. |
| [rblx-godot](https://github.com/rblx-godot/rblx-godot) | Rust GDExtension, Luau VM, task scheduler | Apache-2.0 (GitHub repository metadata) | Smaller experimental reference; upstream README marks Instances, datatypes, UI, rendering, physics, and networking as unfinished. |
| [rbxm-parser-ts](https://github.com/fiveman1/rbxm-parser-ts) | Binary RBXM parsing and public/free Creator Hub asset-ID loading | MIT (upstream LICENSE) | TypeScript library, not a native Godot parser. Upstream README says it supports RBXM only, not RBXMX/XML. |
| [rbxm-rs](https://github.com/CraftSpider/rbxm-rs) | Rust binary Roblox model reader | MIT OR Apache-2.0 (upstream README) | Potential Rust parser reference. Upstream README lists XML support as unfinished. |

| [Luau](https://github.com/luau-lang/luau) | Embedded Luau compiler and VM | MIT | Selected source dependency; not yet vendored or built into this project. Preserve upstream license and notices when integrating. |
| [godot-cpp](https://github.com/godotengine/godot-cpp) | Official Godot GDExtension C++ bindings | MIT | Selected native binding dependency; not yet vendored or built into this project. |

## Attribution policy

- Do not copy source code until its exact license and dependencies have been checked.
- Preserve copyright notices and license files for any incorporated code.
- Record the upstream URL, pinned commit or release, modifications, and bundled license.
- Keep Roblox-owned textures, meshes, fonts, sounds, animations, and other assets separate from this project's code license.
- Do not claim affiliation with or endorsement by Roblox Corporation, Godot Foundation, or the listed projects.

No third-party source code or Roblox proprietary assets are intentionally included in the initial scaffold.
