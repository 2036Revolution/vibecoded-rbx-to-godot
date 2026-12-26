# Unions to 3D files

To convert a whole place with its unions, see [converting places](PLACES.md). This page is for getting unions as separate 3D files.

Rebuilds the unions in a Roblox file (`.rbxm`, `.rbxmx`, `.rbxl`, `.rbxlx`) from their pieces and negatives, and saves each one as a `.glb` file. Blender, Godot, and most 3D programs open `.glb`. For FBX, open the `.glb` in Blender and export it from there.

Needs **Godot 4.4 or newer** (tested with 4.7.1). The rest of this project still targets 4.3.

## Use it

1. In Roblox Studio: right-click the model > Save to File > `.rbxm`.
2. From this folder:

```sh
godot --headless --path . --script res://scripts/convert_unions.gd -- /full/path/model.rbxm /full/path/output
```

The output folder gets the `.glb` files and `unions.json`, which lists every union with its file, position, rotation (x, y, z, w), and the reason if it was not converted. Files are centered on the union, so use the position and rotation to place them. Unions with the same pieces, size, and color share one file.

## What it does

- A negative only cuts the pieces in its own layer, like in Studio. Unions inside unions work.
- Pieces keep their colors. `UsePartColor` paints the whole union.
- If Roblox's finished shape is also in the file, the volume is compared with it. When the pieces do not fit, the finished shape is used and `unions.json` says so.

## Limits

- **Pieces stored on Roblox:** many unions only hold an asset ID. They are listed as not converted. If you have those asset files, put them in a folder as `<asset id>.rbxm` and add that folder as the third argument. This tool does not download anything.
- Unions with a MeshPart inside only work if the finished shape is in the file.
- Materials and textures are not converted, only colors.
- The browser preview still shows unions as boxes.

## Test

```sh
godot --headless --path . --script res://tests/union_smoke_test.gd
```
