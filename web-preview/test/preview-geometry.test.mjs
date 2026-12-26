import test from "node:test";
import assert from "node:assert/strict";
import { buildPreviewGeometry } from "../src/preview-geometry.mjs";

test("extracts Part transform, size, color, and transparency", () => {
  const result = buildPreviewGeometry({ instanceCount: 1, instances: [{
    id: "i1", className: "Part", name: "Block",
    properties: {
      Size: { value: { X: 4, Y: 2, Z: 3 } },
      CFrame: { value: { Position: { X: 10, Y: 5, Z: -2 }, Orientation: [1,0,0,0,1,0,0,0,1] } },
      Color: { value: { R: 1, G: 0.5, B: 0 } },
      Transparency: { value: 0.25 }
    }
  }] });
  assert.equal(result.parts.length, 1);
  assert.deepEqual(result.parts[0].size, { X:4, Y:2, Z:3 });
  assert.deepEqual(result.parts[0].position, { X:10, Y:5, Z:-2 });
  assert.equal(result.parts[0].opacity, 0.75);
  assert.equal(result.parts[0].geometryType, "box");
});

test("labels unsupported part geometry as an approximation", () => {
  const result = buildPreviewGeometry({ instanceCount: 1, instances: [{ id:"i1", className:"MeshPart", name:"Mesh", properties:{} }] });
  assert.equal(result.parts[0].geometryType, "box-approximation");
  assert.equal(result.approximateCount, 1);
});
