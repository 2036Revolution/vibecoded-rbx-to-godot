# Web Preview Service

This is the first browser-facing import milestone for the RBX to Godot project.

## Current support

- Upload binary Roblox `.rbxm` and XML `.rbxmx` files.
- Parse binary files with the MIT-licensed `rbxm-parser` package (pinned to version 1.1.4) and XML files with `fast-xml-parser` (pinned to version 4.5.3).
- Display the Instance hierarchy and stored property values with lazy branch expansion and paginated child lists.
- Batch preview boxes using Three.js instanced meshes to reduce draw calls for large models.
- Render basic Part boxes in an interactive Three.js viewport; MeshParts, wedges, and unions are approximate boxes.
- Preserve Instance-reference properties as explicit preview references.
- Show upload progress and parser errors.
- Never execute uploaded Luau scripts.

Not supported yet: accurate MeshPart/CSG geometry, asset downloads, Luau execution, and full Roblox compatibility. The upstream RBXM parser handles binary files only; the project has a separate limited XML parser for RBXMX.

## Requirements and setup

- Node.js 22 LTS (the tested version; see `.nvmrc`).
- Network access for the first dependency installation.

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

## Configuration

| Variable | Default | Meaning |
|---|---:|---|
| `HOST` | `127.0.0.1` | Listen address |
| `PORT` | `8787` | Listen port |
| `MAX_UPLOAD_BYTES` | `268435456` | Maximum uploaded file size (256 MiB) |
| `MAX_INSTANCES` | `200000` | Maximum number of Instances serialized |

Limits can be tuned by self-hosters, but unlimited uploads are unsafe. Malformed compressed files and large models can exhaust memory or CPU. The parser currently runs in the service process; only import models from trusted sources until parser hardening and process isolation are added.

## API

- `GET /health` — service status.
- `POST /api/import` — raw binary file body with `Content-Type: application/octet-stream` and `X-File-Name: model.rbxm`. Returns JSON containing roots, Instances, properties, metadata, and warnings.

## Tests

```sh
npm test
```

Tests cover model serialization, generated binary RBXM writer/parser round-trip, preview geometry extraction, and an HTTP end-to-end upload/import test. GitHub Actions runs these tests on pushes and pull requests. WebGL rendering is syntax-checked in CI but still needs a visual check in a real browser.
