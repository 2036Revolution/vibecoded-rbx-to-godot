import { createServer } from "node:http";
import { basename, extname } from "node:path";
import { readFile } from "node:fs/promises";
import { RobloxFile } from "rbxm-parser";
import { serializeRobloxFile } from "./src/serialize-model.mjs";
import { parseRbxmx } from "./src/parse-rbxmx.mjs";

const HOST = process.env.HOST || "127.0.0.1";
const PORT = Number.parseInt(process.env.PORT || "8787", 10);
const MAX_UPLOAD_BYTES = Number.parseInt(process.env.MAX_UPLOAD_BYTES || String(256 * 1024 * 1024), 10);
const MAX_INSTANCES = Number.parseInt(process.env.MAX_INSTANCES || "200000", 10);
const WEB_ROOT = new URL("./public/", import.meta.url);

function json(res, status, data) {
  res.writeHead(status, { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", "x-content-type-options": "nosniff" });
  res.end(JSON.stringify(data));
}
function cleanName(value) {
  let decoded = String(value || "model.rbxm");
  try { decoded = decodeURIComponent(decoded); } catch { /* retain the literal header value */ }
  return basename(decoded.replace(/[\r\n"]/g, "_")).slice(0, 180) || "model.rbxm";
}
async function readBody(req) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_UPLOAD_BYTES) throw Object.assign(new Error("Upload exceeds configured byte limit."), { statusCode: 413 });
    chunks.push(chunk);
  }
  return Buffer.concat(chunks, size);
}
async function staticFile(pathname, res) {
  const files = {
    "/": { url: new URL("index.html", WEB_ROOT), type: "text/html; charset=utf-8" },
    "/translator.html": { url: new URL("translator.html", WEB_ROOT), type: "text/html; charset=utf-8" },
    "/translator.js": { url: new URL("translator.js", WEB_ROOT), type: "text/javascript; charset=utf-8" },
    "/app.js": { url: new URL("app.js", WEB_ROOT), type: "text/javascript; charset=utf-8" },
    "/styles.css": { url: new URL("styles.css", WEB_ROOT), type: "text/css; charset=utf-8" },
    "/viewport.js": { url: new URL("viewport.js", WEB_ROOT), type: "text/javascript; charset=utf-8" },
    "/preview-geometry.mjs": { url: new URL("./src/preview-geometry.mjs", import.meta.url), type: "text/javascript; charset=utf-8" },
    "/three.module.js": { url: new URL("./node_modules/three/build/three.module.js", import.meta.url), type: "text/javascript; charset=utf-8" },
  };
  const file = files[pathname];
  if (!file) return false;
  const body = await readFile(file.url);
  const type = file.type;
  res.writeHead(200, {
    "content-type": type, "cache-control": "no-cache", "x-content-type-options": "nosniff",
    "content-security-policy": "default-src 'self'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'"
  });
  res.end(body);
  return true;
}
const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url || "/", "http://" + (req.headers.host || "localhost"));
    if (req.method === "GET" && url.pathname === "/health") return json(res, 200, { ok: true, service: "rbx-godot-web-preview", parser: "rbxm-parser@1.1.4" });
    if (req.method === "POST" && url.pathname === "/api/import") {
      const filename = cleanName(req.headers["x-file-name"]);
      const extension = extname(filename).toLowerCase();
      if (![".rbxm", ".rbxmx"].includes(extension)) return json(res, 415, { error: "Only .rbxm and .rbxmx model files are supported." });
      if (String(req.headers["content-type"] || "").split(";")[0].trim() !== "application/octet-stream") return json(res, 415, { error: "Send the model as application/octet-stream." });
      if (Number(req.headers["content-length"] || 0) > MAX_UPLOAD_BYTES) return json(res, 413, { error: "Upload exceeds configured byte limit." });
      const bytes = await readBody(req);
      if (bytes.length === 0) return json(res, 422, { error: "The uploaded model file is empty." });
      let model;
      if (extension === ".rbxm") {
        if (bytes.length < 48) return json(res, 422, { error: "File is too small to be a valid RBXM model." });
        let file;
        try { file = RobloxFile.ReadFromBuffer(bytes); }
        catch (error) {
          console.error("RBXM parser rejected upload:", error);
          return json(res, 422, { error: "Parser could not read this model. It may be damaged or use unsupported data." });
        }
        if (!file) return json(res, 422, { error: "This is not a readable binary RBXM model." });
        model = serializeRobloxFile(file, { maxInstances: MAX_INSTANCES });
      } else {
        let xml;
        try { xml = new TextDecoder("utf-8", { fatal: true }).decode(bytes); }
        catch { return json(res, 422, { error: "RBXMX files must contain valid UTF-8 XML." }); }
        model = parseRbxmx(xml, { maxInstances: MAX_INSTANCES });
      }
      model.filename = filename;
      return json(res, 200, model);
    }
    if (req.method === "GET" && await staticFile(url.pathname, res)) return;
    return json(res, 404, { error: "Not found." });
  } catch (error) {
    console.error("Preview request failed:", error);
    if (!res.headersSent) json(res, error.statusCode || 500, { error: error.statusCode ? error.message : "Internal preview service error." });
    else res.destroy();
  }
});
server.listen(PORT, HOST, () => console.log("Preview service at http://" + HOST + ":" + PORT + " (upload limit " + MAX_UPLOAD_BYTES + " bytes)"));
function shutdown() { server.close(() => process.exit(0)); setTimeout(() => process.exit(1), 5000).unref(); }
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
