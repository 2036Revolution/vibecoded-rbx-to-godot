# Web Preview

The preview has two ways to run:

- **GitHub Pages:** browser-only public viewer. No Node server, local install, upload server, or account required. The selected model stays in the browser.
- **Self-hosted Node service:** retains the existing server-side parser and local upload API.

## Luau → GDScript Translator

Open `public/translator.html` in a browser, or use the **Luau → GDScript Translator** link on the browser preview. It is an offline, deterministic experiment: no AI/API key, no network requests, and no source upload. It recognizes only a small set of explicitly coded syntax mappings. Green = direct syntax mapping, yellow = approximate mapping, red = unchanged/untranslated. See [the translator guide](TRANSLATOR.md). Unsupported Roblox APIs are not guessed or replaced.

The self-hosted server also serves `/translator.html` and `/translator.js`.

## GitHub Pages browser viewer

After enabling GitHub Pages for this repository (Settings → Pages → Source: **GitHub Actions**), every push affecting `web-preview/` triggers deployment.

Public URL: https://2036revolution.github.io/vibecoded-rbx-to-godot/

The static build bundles the RBXMX XML parser and downloads the MIT-licensed browser RBXM decoder from the pinned upstream commit recorded in `THIRD_PARTY_NOTICES.md`. Three.js and all viewer files are served from the Pages site. Uploaded models are parsed in the visitor's browser and are not uploaded or stored by this project.

Browser preview limits:
- Maximum file size: 256 MiB.
- Maximum normalized Instance count: 200,000 (binary decoder allocation occurs before this normalized-count check).
- Browser memory and CPU remain practical limits; very large files can freeze or crash a tab.
- Scripts are displayed as data only and are never executed.
- Binary RBXM decoding uses an older upstream browser parser; some newer or uncommon property types may be omitted.
- RBXMX parsing validates XML and rejects DTD/custom entity declarations.
- Ball, Cylinder, Block, and WedgePart primitives have dedicated preview geometry. MeshParts, CornerWedgeParts, and unions remain approximate boxes. The renderer borrows feature direction from Studio Lite, but does not copy its excluded/unlicensed mesh parser or camera files. Asset loading and complete Roblox rendering are not implemented.

GitHub Pages is static hosting: there is no server-side upload API or persistent model storage. The file is processed locally in the browser.

## Self-hosted Node service

Requirements: Node.js 22 LTS and network access for the first dependency installation.

From this directory:

```sh
npm install
npm start
```

Open http://127.0.0.1:8787.

On macOS, the upstream LZ4 native addon may need the active Xcode SDK path during installation:

```sh
export SDKROOT="$(xcrun --show-sdk-path)"
npm install
```

The dependency build is separate from compiling the Godot extension, but it does require the Xcode Command Line Tools.

The service binds to localhost by default. Do not expose it directly to the public internet. Before network exposure, add authentication, rate limiting, process isolation, TLS through a reverse proxy, and a deliberate upload policy.

## Node service configuration

| Variable | Default | Meaning |
|---|---:|---|
| `HOST` | `127.0.0.1` | Listen address |
| `PORT` | `8787` | Listen port |
| `MAX_UPLOAD_BYTES` | `268435456` | Maximum uploaded file size (256 MiB) |
| `MAX_INSTANCES` | `200000` | Maximum number of Instances serialized |

## Tests

Run `npm test` from this directory. GitHub Actions tests the self-hosted service. The GitHub Pages workflow separately assembles the browser-only static site and deploys it.
