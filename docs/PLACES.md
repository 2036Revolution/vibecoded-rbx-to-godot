# Converting whole Roblox files

Works with `.rbxl`, `.rbxlx`, `.rbxm` and `.rbxmx`. Needs Godot 4.4 or newer (tested with 4.7.1).

## Without Terminal

Open this project in Godot, press Play, and pick or drop your file. The new project is made next to it, in a folder called `<your file> Godot`. Nothing is ever written over.

`.rbxl` is faster to read than `.rbxlx`. The result is the same.

## With Terminal

```sh
godot --headless --path . --script res://scripts/convert_place.gd -- /full/path/place.rbxl /full/path/new_folder [/full/path/asset_folder]
```

## What you get

| Folder or file | What is in it |
|---|---|
| `main.tscn` | The game: Workspace, StarterGui, sun, sky and player |
| `place/` | One scene for each service. Storage is not loaded until you use it |
| `meshes/` | The shapes of unions and meshes |
| `scripts/` | Every script, unchanged, as `.server.luau`, `.client.luau` or `.luau` |
| `roblox_report.txt` | What was converted, and what is not the same yet |

1 stud is 1 Godot unit, so all positions and sizes are the same numbers as in Roblox. Tags are groups called `tag:<name>`. Other Roblox properties stay on the nodes:

```gdscript
const Info := preload("res://runtime/roblox_info.gd")
Info.prop(node, "BrickColor")
```

## Pictures, meshes and unions that are only on Roblox

A Roblox file often holds only an ID. This tool does not download anything and never makes up a replacement: pictures stay blank, and shapes use the rough one in the file, or a block. If you have the files, give their folder: `<id>.png` / `.jpg` / `.webp` for pictures, `<id>.mesh` for meshes, `<id>.rbxm` for unions.

## Not yet

- Scripts do not run.
- Terrain, sounds, particles and other effects, animations.
- SurfaceGui and BillboardGui, layouts such as UIListLayout, Roblox fonts.
- Roblox's material textures. Parts have the right color.
- Moving joints. Welded parts that are not anchored stay where they are.
- Collision is made when the game starts. If you move a part that does not fall, its collision stays behind.
