const DEFAULT_SIZE = { X: 4, Y: 1, Z: 2 };
const DEFAULT_COLOR = { R: 0.64, G: 0.64, B: 0.64 };
const IDENTITY = [1,0,0,0,1,0,0,0,1];
const PART_CLASSES = new Set(["Part", "MeshPart", "WedgePart", "CornerWedgePart", "UnionOperation", "TrussPart", "Seat", "VehicleSeat", "SpawnLocation"]);
// Enum.PartType: a number (RBXMX), a name (browser decoder), or { _name, _value } (rbxm-parser).
const SHAPES = { 0:"ball", 1:"block", 2:"cylinder", 3:"wedge", 4:"cornerwedge" };
// Roblox files store some properties under other names than scripts use: size, shape, Color3uint8.
const read = (instance, ...names) => {
  for (const name of names) {
    const value = instance.properties?.[name]?.value;
    if (value != null) return value;
  }
  return undefined;
};
const shapeOf = instance => {
  const stored = read(instance, "shape", "Shape") ?? "Block";
  const raw = stored._value ?? stored;
  return SHAPES[raw] ?? String(raw).toLowerCase();
};
// rbxm-parser and RBXMX give a 9-number Orientation. The browser decoder gives Components: position, then the matrix.
const rotationOf = cframe => {
  const matrix = Array.isArray(cframe?.Orientation) ? cframe.Orientation : Array.isArray(cframe?.Components) ? cframe.Components.slice(3) : null;
  return matrix?.length === 9 && matrix.every(Number.isFinite) ? matrix : IDENTITY;
};
const vector = (value, fallback) => value && Number.isFinite(value.X) && Number.isFinite(value.Y) && Number.isFinite(value.Z) ? { X:value.X, Y:value.Y, Z:value.Z } : { ...fallback };

export function buildPreviewGeometry(model) {
  const parts = [];
  let approximateCount = 0;
  for (const instance of model.instances) {
    if (!PART_CLASSES.has(instance.className)) continue;
    const size = vector(read(instance, "size", "Size"), DEFAULT_SIZE);
    const cframe = read(instance, "CFrame");
    const position = vector(cframe?.Position || read(instance, "Position"), { X:0, Y:0, Z:0 });
    const orientation = rotationOf(cframe);
    const rawColor = read(instance, "Color3uint8", "Color");
    const color = rawColor && [rawColor.R,rawColor.G,rawColor.B].every(Number.isFinite) ? rawColor : DEFAULT_COLOR;
    const transparency = read(instance, "Transparency");
    let geometryType = "box";
    if (instance.className === "Part") {
      const shape = shapeOf(instance);
      if (shape === "ball") {
        geometryType = "sphere";
        size.X = size.Y = size.Z = Math.min(size.X, size.Y, size.Z);
      } else if (shape === "cylinder") {
        geometryType = "cylinder";
        size.Y = size.Z = Math.min(size.Y, size.Z);
      } else if (shape === "wedge") geometryType = "wedge";
      else if (shape === "cornerwedge") geometryType = "box-approximation";
    } else if (instance.className === "WedgePart") {
      geometryType = "wedge";
    } else if (!["Seat", "VehicleSeat", "SpawnLocation"].includes(instance.className)) {
      geometryType = "box-approximation";
    }
    if (geometryType === "box-approximation") approximateCount++;
    parts.push({
      id: instance.id,
      name: instance.name,
      className: instance.className,
      size,
      position,
      orientation,
      color,
      opacity: Number.isFinite(transparency) ? Math.max(0, Math.min(1, 1 - transparency)) : 1,
      geometryType
    });
  }
  return { parts, approximateCount, instanceCount: model.instanceCount };
}
