const DEFAULT_SIZE = { X: 4, Y: 1, Z: 2 };
const DEFAULT_COLOR = { R: 0.64, G: 0.64, B: 0.64 };
const IDENTITY = [1,0,0,0,1,0,0,0,1];
const read = (instance, name) => instance.properties?.[name]?.value;
const vector = (value, fallback) => value && Number.isFinite(value.X) && Number.isFinite(value.Y) && Number.isFinite(value.Z) ? { X:value.X, Y:value.Y, Z:value.Z } : { ...fallback };

export function buildPreviewGeometry(model) {
  const parts = [];
  let approximateCount = 0;
  for (const instance of model.instances) {
    const isPart = ["Part", "MeshPart", "WedgePart", "CornerWedgePart", "UnionOperation"].includes(instance.className);
    if (!isPart) continue;
    const size = vector(read(instance, "Size"), DEFAULT_SIZE);
    const cframe = read(instance, "CFrame");
    const position = vector(cframe?.Position || read(instance, "Position"), { X:0, Y:0, Z:0 });
    const orientation = Array.isArray(cframe?.Orientation) && cframe.Orientation.length === 9 ? cframe.Orientation : IDENTITY;
    const rawColor = read(instance, "Color");
    const color = rawColor && [rawColor.R,rawColor.G,rawColor.B].every(Number.isFinite) ? rawColor : DEFAULT_COLOR;
    const transparency = read(instance, "Transparency");
    let geometryType = "box";
    if (instance.className === "Part") {
      const shape = String(read(instance, "Shape") ?? "Block").toLowerCase();
      if (shape === "ball") geometryType = "sphere";
      else if (shape === "cylinder") geometryType = "cylinder";
    } else if (instance.className === "WedgePart") {
      geometryType = "wedge";
    } else {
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
