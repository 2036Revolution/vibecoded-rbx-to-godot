import test from "node:test";
import assert from "node:assert/strict";
import { parseRbxmx } from "../src/parse-rbxmx.mjs";

const fixture = `<?xml version="1.0" encoding="utf-8"?>
<roblox version="4">
  <Meta name="Creator">Fixture Builder</Meta>
  <Item class="Model" referent="RBX0">
    <Properties><string name="Name">XMLModel</string></Properties>
    <Item class="Part" referent="RBX1">
      <Properties>
        <string name="Name">XMLPart</string>
        <Vector3 name="Size"><X>4</X><Y>2</Y><Z>3</Z></Vector3>
        <CoordinateFrame name="CFrame"><X>1</X><Y>2</Y><Z>3</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>
        <Color3 name="Color"><R>0.2</R><G>0.4</G><B>0.6</B></Color3>
        <Ref name="ObjectValue">RBX0</Ref>
        <ProtectedString name="Source"><![CDATA[print("not executed")]]></ProtectedString>
      </Properties>
    </Item>
  </Item>
</roblox>`;

test("parses RBXMX hierarchy, properties, references, and script source without executing it", () => {
  const model = parseRbxmx(fixture);
  assert.equal(model.format, "RBXMX");
  assert.equal(model.instanceCount, 2);
  assert.equal(model.metadata.Creator, "Fixture Builder");
  assert.equal(model.instances[0].name, "XMLModel");
  assert.equal(model.instances[1].name, "XMLPart");
  assert.equal(model.instances[1].parentId, model.instances[0].id);
  assert.deepEqual(model.instances[1].properties.Size.value, { X:4, Y:2, Z:3 });
  assert.deepEqual(model.instances[1].properties.CFrame.value.Position, { X:1, Y:2, Z:3 });
  assert.deepEqual(model.instances[1].properties.ObjectValue.value, { $instanceRef: model.instances[0].id });
  assert.equal(model.instances[1].properties.Source.value, 'print("not executed")');
  assert.equal(model.scriptsExecuted, false);
});

test("rejects malformed XML and DTD/entity declarations", () => {
  assert.throws(() => parseRbxmx("<roblox><Item></roblox>"), /malformed/);
  assert.throws(() => parseRbxmx('<!DOCTYPE roblox [<!ENTITY x "x">]><roblox><Item class="Folder"/></roblox>'), /entities/);
});

test("enforces the RBXMX Instance budget", () => {
  assert.throws(() => parseRbxmx(fixture, { maxInstances: 1 }), /Instance limit/);
});
