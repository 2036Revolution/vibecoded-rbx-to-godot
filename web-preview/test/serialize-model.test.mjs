import test from "node:test";
import assert from "node:assert/strict";
import { serializeRobloxFile } from "../src/serialize-model.mjs";
function inst(className, name, children = [], props = new Map()) { return { ClassName: className, Name: name, IsService: false, Children: children, Props: props }; }
test("serializes hierarchy, properties, and Instance references", () => {
  const root = inst("Model", "Demo");
  const part = inst("Part", "Block", [], new Map([["Name", { type: 1, value: "Block" }], ["Size", { type: 14, value: { X: 4, Y: 1, Z: 2 } }], ["ObjectValue", { type: 19, value: root }]]));
  root.Children.push(part);
  const result = serializeRobloxFile({ Roots: [root], Metadata: new Map([["Creator", "fixture"]]) });
  assert.equal(result.instanceCount, 2);
  assert.equal(result.instances[0].className, "Model");
  assert.equal(result.instances[1].parentId, result.instances[0].id);
  assert.deepEqual(result.instances[1].properties.ObjectValue.value, { $instanceRef: result.instances[0].id });
  assert.deepEqual(result.instances[1].properties.Size.value, { X: 4, Y: 1, Z: 2 });
  assert.equal(result.metadata.Creator, "fixture");
  assert.equal(result.scriptsExecuted, false);
});
test("rejects empty models", () => assert.throws(() => serializeRobloxFile({ Roots: [] }), /readable Roblox model/));
test("enforces configured Instance budget", () => {
  const root = inst("Folder", "root", [inst("Part", "a", [inst("Part", "b")])]);
  assert.throws(() => serializeRobloxFile({ Roots: [root], Metadata: new Map() }, { maxInstances: 2 }), /Instance limit/);
});
