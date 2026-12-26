import test from "node:test";
import assert from "node:assert/strict";
import { RobloxFile, CoreInstance, DataType, Vector3 } from "rbxm-parser";
import { serializeRobloxFile } from "../src/serialize-model.mjs";

test("upstream RBXM writer round-trips a small Model and Part", () => {
  const source = new RobloxFile();
  const model = new CoreInstance(false, "Model");
  model.Name = "FixtureModel";
  source.AddRoot(model);

  const part = new CoreInstance(false, "Part");
  part.Name = "FixturePart";
  part.SetProp("Size", DataType.Vector3, new Vector3(4, 1, 2));
  part.Parent = model;

  const binary = source.WriteToBuffer();
  assert.ok(Buffer.isBuffer(binary));
  const parsed = RobloxFile.ReadFromBuffer(binary);
  assert.ok(parsed, "parser should read its own writer output");

  const result = serializeRobloxFile(parsed);
  assert.equal(result.instanceCount, 2);
  assert.equal(result.instances[0].name, "FixtureModel");
  assert.equal(result.instances[1].name, "FixturePart");
  assert.equal(result.instances[1].parentId, result.instances[0].id);
  assert.deepEqual(result.instances[1].properties.Size.value, { X: 4, Y: 1, Z: 2 });
});
