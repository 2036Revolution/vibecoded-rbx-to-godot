import test from "node:test";
import assert from "node:assert/strict";
import { RobloxFile, CoreInstance, DataType, Vector3, CFrame, Color3, PartType } from "rbxm-parser";
import { buildPreviewGeometry } from "../src/preview-geometry.mjs";
import { parseRbxmx } from "../src/parse-rbxmx.mjs";
import { serializeRobloxFile } from "../src/serialize-model.mjs";

const TURNED = [0,0,1,0,1,0,-1,0,0];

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

test("uses primitive geometry for Ball and Cylinder Parts", () => {
  const result = buildPreviewGeometry({ instanceCount: 2, instances: [
    { id:"i1", className:"Part", name:"Ball", properties:{ Shape:{value:"Ball"} } },
    { id:"i2", className:"Part", name:"Cylinder", properties:{ Shape:{value:"Cylinder"} } }
  ] });
  assert.deepEqual(result.parts.map(part => part.geometryType), ["sphere", "cylinder"]);
  assert.equal(result.approximateCount, 0);
});

test("uses wedge geometry while retaining approximations for unsupported classes", () => {
  const result = buildPreviewGeometry({ instanceCount: 2, instances: [
    { id:"i1", className:"WedgePart", name:"Wedge", properties:{} },
    { id:"i2", className:"UnionOperation", name:"Union", properties:{} }
  ] });
  assert.deepEqual(result.parts.map(part => part.geometryType), ["wedge", "box-approximation"]);
  assert.equal(result.approximateCount, 1);
});

test("reads size, shape, color, and rotation the way Roblox saves them in RBXMX", () => {
  const keys = ["R00","R01","R02","R10","R11","R12","R20","R21","R22"];
  const item = shape => `<Item class="Part"><Properties>
    <Vector3 name="size"><X>6</X><Y>2</Y><Z>3</Z></Vector3>
    <token name="shape">${shape}</token>
    <Color3uint8 name="Color3uint8">4294934528</Color3uint8>
    <CoordinateFrame name="CFrame"><X>1</X><Y>2</Y><Z>3</Z>${keys.map((key, i) => `<${key}>${TURNED[i]}</${key}>`).join("")}</CoordinateFrame>
  </Properties></Item>`;
  const { parts } = buildPreviewGeometry(parseRbxmx(`<roblox version="4">${[0,1,2,3].map(item).join("")}</roblox>`));
  assert.deepEqual(parts.map(part => part.geometryType), ["sphere", "box", "cylinder", "wedge"]);
  assert.deepEqual(parts.map(part => part.size), [{ X:2, Y:2, Z:2 }, { X:6, Y:2, Z:3 }, { X:6, Y:2, Z:2 }, { X:6, Y:2, Z:3 }]);
  assert.deepEqual(parts[1].color, { R:1, G:128/255, B:0 });
  assert.deepEqual(parts[1].orientation, TURNED);
});

test("reads size, shape, color, and rotation from a binary RBXM", () => {
  const file = new RobloxFile();
  const part = new CoreInstance(false, "Part");
  part.Name = "Cylinder";
  part.SetProp("size", DataType.Vector3, new Vector3(6, 2, 2));
  part.SetProp("shape", DataType.Enum, PartType.Cylinder);
  part.SetProp("Color3uint8", DataType.Color3uint8, Color3.FromRGB(255, 128, 0));
  part.SetProp("CFrame", DataType.CFrame, new CFrame(new Vector3(1, 2, 3), TURNED));
  file.AddRoot(part);
  const [shown] = buildPreviewGeometry(serializeRobloxFile(RobloxFile.ReadFromBuffer(file.WriteToBuffer()))).parts;
  assert.equal(shown.geometryType, "cylinder");
  assert.deepEqual(shown.size, { X:6, Y:2, Z:2 });
  assert.deepEqual(shown.color, { R:1, G:128/255, B:0 });
  assert.deepEqual(shown.orientation, TURNED);
});

test("reads rotation from the browser decoder's CFrame Components", () => {
  const { parts } = buildPreviewGeometry({ instanceCount: 1, instances: [{ id:"i1", className:"Part", name:"Turned", properties:{
    CFrame:{ value:{ Position:{ X:1, Y:2, Z:3 }, Orientation:{ X:0, Y:90, Z:0 }, Components:[1,2,3,...TURNED] } }
  } }] });
  assert.deepEqual(parts[0].orientation, TURNED);
});

test("shows seats and spawns, and marks trusses as approximate", () => {
  const result = buildPreviewGeometry({ instanceCount: 3, instances: ["Seat","SpawnLocation","TrussPart"].map((className, i) => ({ id:"i"+i, className, name:className, properties:{} })) });
  assert.deepEqual(result.parts.map(part => part.geometryType), ["box", "box", "box-approximation"]);
});
