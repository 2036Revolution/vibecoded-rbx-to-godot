# Third-Party Notices and Research References

This file tracks projects evaluated as possible references or dependencies. Mentioning a project here does not mean its code has been copied or incorporated.

Before importing any code, verify the exact upstream revision and license, preserve required notices, document modifications, and check compatibility with this project's license.

| Project | Intended research area | Upstream license | Current evaluation |
|---|---|---|---|
| [Kubaria](https://github.com/ermak-dev/kubaria) | Broad Godot-based Roblox-compatible runtime and API architecture | MIT (upstream README) | Research reference. Current workflow is Linux-focused and uses a custom Godot fork and a substantial toolchain; not a direct macOS-first dependency. |
| [GodotLuau](https://github.com/Pimpoli/GodotLuau) | C++ GDExtension embedding Luau and implementing Roblox-like APIs | MIT (upstream README) | Strong reference for API behavior. Upstream README lists Windows/Linux binaries and says macOS requires a source build. Evaluate build size and macOS source compilation before adopting. |
| [rblx-godot](https://github.com/rblx-godot/rblx-godot) | Rust GDExtension, Luau VM, task scheduler | Apache-2.0 (GitHub repository metadata) | Smaller experimental reference; upstream README marks Instances, datatypes, UI, rendering, physics, and networking as unfinished. |
| [rbxm-parser-ts](https://github.com/fiveman1/rbxm-parser-ts) | Binary RBXM parsing | MIT (upstream LICENSE) | Integrated as the pinned `rbxm-parser@1.1.4` dependency in `web-preview/`. It parses binary RBXM only; RBXMX/XML is not supported. This project wraps its parsed model into a JSON inspection response; no upstream source files are copied. |
| [rbxm-rs](https://github.com/CraftSpider/rbxm-rs) | Rust binary Roblox model reader | MIT OR Apache-2.0 (upstream README) | Potential Rust parser reference. Upstream README lists XML support as unfinished. |
| [Studio Lite](https://github.com/Asicosilomu/studio-lite) | Browser-based Roblox model/place viewer; rendering, Explorer, properties, asset diagnostics | MIT for most project code, with explicit unlicensed/non-free exclusions | Research reference only. Its README excludes `app/rendering/mesh/MeshParser.js` and `app/controls/FlyCamera.js` as unlicensed, and excludes downloaded assets, examples, and Roblox-owned content/icons. No Studio Lite source or assets are copied. Primitive-shape support and viewer workflow informed our own implementation. |

| [Luau](https://github.com/luau-lang/luau) | Embedded Luau compiler and VM | MIT | Selected source dependency; not yet vendored or built into this project. Preserve upstream license and notices when integrating. |
| [godot-cpp](https://github.com/godotengine/godot-cpp) | Official Godot GDExtension C++ bindings | MIT | Selected native binding dependency; not yet vendored or built into this project. |
| [Three.js](https://github.com/mrdoob/three.js) | Browser 3D viewport rendering | MIT | Integrated as the pinned `three@0.170.0` npm dependency in `web-preview/`. Used only to display the supported preview geometry. |
| [fast-xml-parser](https://github.com/NaturalIntelligence/fast-xml-parser) | XML parsing for RBXMX models | MIT | Integrated as the pinned `fast-xml-parser@4.5.3` dependency in `web-preview/`. Used to parse XML safely with explicit validation and DTD/entity rejection. |

## Attribution policy

- Do not copy source code until its exact license and dependencies have been checked.
- Preserve copyright notices and license files for any incorporated code.
- Record the upstream URL, pinned commit or release, modifications, and bundled license.
- Keep Roblox-owned textures, meshes, fonts, sounds, animations, and other assets separate from this project's code license.
- Do not claim affiliation with or endorsement by Roblox Corporation, Godot Foundation, or the listed projects.

The Node `web-preview/` service depends on the published `rbxm-parser@1.1.4`, `three@0.170.0`, and `fast-xml-parser@4.5.3` npm packages at runtime. The static GitHub Pages build uses the browser bundle of `rbxBinaryParser` from the pinned upstream commit above; its license is copied into the published artifact. The project does not include Roblox proprietary assets.


## Official Roblox and Luau sources

These are primary documentation and compatibility references for the behavior this independent project aims to reproduce. They are documentation sources, not software dependencies, and linking them does not imply that Roblox code or assets have been copied.

| Official source | Research scope | How this project uses it |
|---|---|---|
| [Roblox](https://www.roblox.com/) | Roblox platform and product context | Identifies the platform whose public-facing engine behavior is the compatibility target. This is not a code dependency. |
| [Roblox Creator Hub](https://create.roblox.com/docs/) | Official creator documentation and engineering guidance | Primary source for supported workflows, engine concepts, and platform behavior. |
| [Roblox Engine API Reference](https://create.roblox.com/docs/reference/engine) | Engine classes, data types, enums, globals, libraries, properties, methods, events, and callbacks | Primary API inventory and behavior reference. Follow the individual class, datatype, enum, global, and library pages linked from this index; this includes the reference's descendant pages, not only its overview. |
| [Roblox Engine API documentation index](https://create.roblox.com/docs/reference/engine/llms.txt) | Machine-readable index for the Engine API reference pages | Navigation aid for systematically discovering and reviewing the Engine API reference's page hierarchy. |
| [Roblox Creator Docs source](https://github.com/Roblox/creator-docs) | Source repository for Roblox's public creator documentation | Useful for tracking documentation structure and source changes. |
| [Luau](https://luau.org/) | Official Luau language documentation | Primary language reference for syntax, types, standard libraries, and runtime semantics. |
| [Luau GitHub](https://github.com/luau-lang/luau) | Official open-source Luau compiler, VM, and libraries | Language implementation source and selected software dependency; see the dependency table above for integration status. |

### Roblox and Luau attribution

This project is independent and is not affiliated with, endorsed by, or sponsored by Roblox Corporation or the Godot Foundation. Roblox and the Roblox logo are trademarks of Roblox Corporation. Luau is a trademark of Roblox Corporation. Use of Roblox or Luau names here identifies the compatibility target and research sources only; it does not imply endorsement. Roblox-owned assets and trademarks remain the property of their respective owners.
