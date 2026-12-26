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

test("does not alter strings or guess unsupported Roblox APIs", () => {
  const result = translate('print("nil ~= ..")\ngame:GetService("Players")');
  assert.equal(result.code, 'print("nil ~= ..")\ngame:GetService("Players")');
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
  const result = translate("while true do\n    task.wait(1)\nend");
  assert.equal(result.code, "while true:\n    await get_tree().create_timer(1).timeout\n");
  assert.equal(result.lines[1].status, "yellow");
  assert.match(result.lines[1].note, /not identical to Roblox task.wait/);
});

test("explains why game:Destroy has no safe direct Godot mapping", () => {
  const result = translate("game:Destroy()");
  assert.equal(result.code, "game:Destroy()");
  assert.equal(result.lines[0].status, "red");
  assert.match(result.lines[0].note, /Roblox's DataModel/);
});


test("maps task.wait duration using the documented SceneTree timer pattern", () => {
  const result = translate("task.wait(1)");
  assert.equal(result.code, "await get_tree().create_timer(1).timeout");
  assert.equal(result.lines[0].status, "yellow");
  assert.match(result.lines[0].note, /not identical to Roblox task.wait/);
});

test("maps object Destroy only as an approximate Node queue_free call", () => {
  const result = translate("part:Destroy()");
  assert.equal(result.code, "part.queue_free()");
  assert.equal(result.lines[0].status, "yellow");
  assert.match(result.lines[0].note, /only valid when this variable refers to a Godot Node/);
});

test("does not map game:Destroy to queue_free", () => {
  const result = translate("game:Destroy()");
  assert.equal(result.code, "game:Destroy()");
  assert.equal(result.lines[0].status, "red");
});


test("maps task.wait() without a duration to a next-process-frame yield", () => {
  const result = translate("task.wait()");
  assert.equal(result.code, "await get_tree().process_frame");
  assert.equal(result.lines[0].status, "yellow");
  assert.match(result.lines[0].note, /next Godot process frame/);
});

test("maps task.wait with a duration as a supported approximate timer, not an unsupported API", () => {
  const result = translate("task.wait(5)");
  assert.equal(result.code, "await get_tree().create_timer(5).timeout");
  assert.notEqual(result.lines[0].status, "red");
  assert.match(result.lines[0].note, /one-shot timer/);
});
