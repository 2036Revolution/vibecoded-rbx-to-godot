import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import vm from "node:vm";

const source = await readFile(new URL("../public/translator.js", import.meta.url), "utf8");
const context = vm.createContext({});
vm.runInContext(source, context);
const translate = context.LuauTranslator.translate;

test("translates while true do/end and preserves body indentation", () => {
  const result = translate('while true do\n    print("Hello")\nend');
  assert.equal(result.code, 'while true:\n    print("Hello")\n');
  assert.equal(result.counts.green, 3);
});

test("translates if/elseif/else/end blocks", () => {
  const result = translate("if score ~= nil then\n    print(score)\nelseif score == 0 then\n    print(0)\nelse\n    print(1)\nend");
  assert.match(result.code, /^if score != null:/);
  assert.match(result.code, /elif score == 0:/);
  assert.match(result.code, /else:/);
  assert.equal(result.counts.red, 0);
});

test("translates local declarations but flags approximation", () => {
  const result = translate("local count = 3");
  assert.equal(result.code, "var count = 3");
  assert.equal(result.lines[0].status, "yellow");
});

test("does not alter strings or translate unsupported Roblox APIs", () => {
  const result = translate('print("nil ~= ..")\ntask.wait(1)');
  assert.equal(result.code, 'print("nil ~= ..")\ntask.wait(1)');
  assert.equal(result.lines[0].status, "green");
  assert.equal(result.lines[1].status, "red");
});

test("leaves unsupported loops unchanged and reports them", () => {
  const result = translate("for i = 1, 5 do\n    print(i)\nend");
  assert.equal(result.lines[0].status, "red");
  assert.match(result.lines[0].note, /not yet mapped/);
});

test("translates comments and flags unclosed blocks", () => {
  const result = translate("-- hello\nwhile true do");
  assert.equal(result.lines[0].code, "# hello");
  assert.match(result.lines.at(-1).note, /Unclosed while/);
});


test("maps task.wait with an explicit duration to an approximate Godot timer", () => {
  const result = translate("while true do\\n    task.wait(1)\\nend");
  assert.equal(result.code, "while true:\\n    await get_tree().create_timer(1).timeout\\n");
  assert.equal(result.lines[1].status, "yellow");
  assert.match(result.lines[1].note, /not identical to Roblox task.wait/);
});

test("explains why game:Destroy has no safe direct Godot mapping", () => {
  const result = translate("game:Destroy()");
  assert.equal(result.code, "game:Destroy()");
  assert.equal(result.lines[0].status, "red");
  assert.match(result.lines[0].note, /Roblox's DataModel/);
});
