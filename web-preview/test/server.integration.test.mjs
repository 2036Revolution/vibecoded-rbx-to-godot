import test from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { createServer } from "node:net";
import { fileURLToPath } from "node:url";
import { RobloxFile, CoreInstance, DataType, Vector3 } from "rbxm-parser";

async function unusedPort() {
  const server = createServer();
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  const port = server.address().port;
  await new Promise(resolve => server.close(resolve));
  return port;
}

test("preview HTTP service serves the viewer and imports an RBXM model", async () => {
  const port = await unusedPort();
  const serverPath = fileURLToPath(new URL("../server.mjs", import.meta.url));
  const child = spawn(process.execPath, [serverPath], {
    env: { ...process.env, HOST: "127.0.0.1", PORT: String(port) },
    stdio: ["ignore", "pipe", "pipe"]
  });
  let logs = "";
  child.stdout.on("data", chunk => { logs += chunk.toString(); });
  child.stderr.on("data", chunk => { logs += chunk.toString(); });

  const base = "http://127.0.0.1:" + port;
  try {
    let ready = false;
    for (let attempt = 0; attempt < 60; attempt++) {
      if (child.exitCode !== null) throw new Error("Preview server exited early: " + logs);
      try {
        const response = await fetch(base + "/health");
        if (response.ok) { ready = true; break; }
      } catch {}
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    assert.equal(ready, true, "preview server should start");

    const page = await fetch(base + "/");
    assert.equal(page.status, 200);
    assert.match(await page.text(), /Model Preview/);

    const three = await fetch(base + "/three.module.js");
    assert.equal(three.status, 200);
    assert.match(await three.text(), /REVISION/);

    const geometry = await fetch(base + "/preview-geometry.mjs");
    assert.equal(geometry.status, 200);

    const file = new RobloxFile();
    const root = new CoreInstance(false, "Model");
    root.Name = "PreviewFixture";
    file.AddRoot(root);
    const part = new CoreInstance(false, "Part");
    part.Name = "PreviewBlock";
    part.SetProp("Size", DataType.Vector3, new Vector3(4, 1, 2));
    part.Parent = root;

    const imported = await fetch(base + "/api/import", {
      method: "POST",
      headers: { "content-type": "application/octet-stream", "x-file-name": encodeURIComponent("preview fixture.rbxm") },
      body: file.WriteToBuffer()
    });
    const importedText = await imported.text();
    assert.equal(imported.status, 200, importedText);
    const result = JSON.parse(importedText);
    assert.equal(result.filename, "preview fixture.rbxm");
    assert.equal(result.instanceCount, 2);
    assert.equal(result.instances[1].className, "Part");
    assert.deepEqual(result.instances[1].properties.Size.value, { X: 4, Y: 1, Z: 2 });

    const xml = Buffer.from('<?xml version="1.0"?><roblox version="4"><Item class="Folder" referent="RBX0"><Properties><string name="Name">XMLFolder</string></Properties></Item></roblox>');
    const importedXml = await fetch(base + "/api/import", {
      method: "POST",
      headers: { "content-type": "application/octet-stream", "x-file-name": "model.rbxmx" },
      body: xml
    });
    assert.equal(importedXml.status, 200);
    const xmlResult = await importedXml.json();
    assert.equal(xmlResult.format, "RBXMX");
    assert.equal(xmlResult.instances[0].name, "XMLFolder");
  } finally {
    child.kill("SIGTERM");
    await new Promise(resolve => {
      if (child.exitCode !== null) return resolve();
      child.once("exit", resolve);
      setTimeout(resolve, 2000).unref();
    });
  }
}, { timeout: 20000 });
