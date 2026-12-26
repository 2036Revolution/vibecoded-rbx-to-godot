import { show3DPreview } from "./viewport.js";
import { parseRbxmx } from "../src/parse-rbxmx.mjs";
import { decode } from "./vendor/rbxBinaryParser.js";

const fileInput = document.querySelector("#model-file");
const message = document.querySelector("#message");
const progressWrap = document.querySelector("#progress-wrap");
const progress = document.querySelector("#upload-progress");
const progressLabel = document.querySelector("#progress-label");
const summary = document.querySelector("#model-summary");
const workspace = document.querySelector("#workspace");
const tree = document.querySelector("#tree");
const properties = document.querySelector("#properties");
const selectedHeading = document.querySelector("#selected-heading");
const MAX_FILE_BYTES = 256 * 1024 * 1024;
const MAX_INSTANCES = 200000;
let model = null;

document.querySelector("#service-status").textContent = "Browser-only mode";
document.querySelector("#service-status").classList.add("online");

function setMessage(text, error = false) {
  message.textContent = text;
  message.classList.toggle("error", error);
}
function displayValue(value) {
  return value && typeof value === "object" ? JSON.stringify(value, null, 2) : String(value ?? "null");
}
function normalizeValue(value, ids, seen = new WeakSet(), depth = 0) {
  if (value == null || ["string", "boolean"].includes(typeof value)) return value;
  if (typeof value === "number") return Number.isFinite(value) ? value : String(value);
  if (typeof value === "bigint") return value.toString();
  if (typeof value !== "object") return String(value);
  const ref = ids.get(value);
  if (ref) return { $instanceRef: ref };
  if (depth >= 12) return "[Maximum value depth reached]";
  if (seen.has(value)) return "[Circular reference]";
  seen.add(value);
  let result;
  if (Array.isArray(value)) {
    result = value.slice(0, 1000).map(item => normalizeValue(item, ids, seen, depth + 1));
  } else {
    result = {};
    for (const [key, child] of Object.entries(value).slice(0, 1000)) {
      if (typeof child !== "function") result[key] = normalizeValue(child, ids, seen, depth + 1);
    }
  }
  seen.delete(value);
  return result;
}
function serializeBinaryRoots(roots) {
  if (!Array.isArray(roots) || roots.length === 0) throw new Error("The binary parser did not find any model Instances.");
  const nodes = [];
  const ids = new Map();
  const stack = roots.map(instance => ({ instance, parentId: null })).reverse();
  while (stack.length) {
    const { instance, parentId } = stack.pop();
    if (!instance || typeof instance !== "object") continue;
    if (ids.has(instance)) continue;
    if (nodes.length >= MAX_INSTANCES) throw new Error("Model exceeds the browser preview limit of " + MAX_INSTANCES.toLocaleString() + " Instances.");
    const id = "i" + (nodes.length + 1);
    ids.set(instance, id);
    const children = Array.isArray(instance.Children) ? instance.Children : [];
    nodes.push({ instance, id, parentId, children });
    for (let index = children.length - 1; index >= 0; index--) {
      stack.push({ instance: children[index], parentId: id });
    }
  }
  const instances = nodes.map(({ instance, id, parentId, children }) => {
    const className = String(instance.ClassName || "Unknown");
    const name = String(instance.Name || className);
    const props = {};
    for (const [key, value] of Object.entries(instance)) {
      if (key === "ClassName" || key === "Children" || key === "Name" || typeof value === "function") continue;
      props[key] = {
        type: value?.constructor?.name || (value === null ? "null" : typeof value),
        value: normalizeValue(value, ids)
      };
    }
    return {
      id, parentId, className, name, isService: false,
      childIds: children.map(child => ids.get(child)).filter(Boolean),
      properties: props
    };
  });
  return {
    format: "RBXM", rootIds: roots.map(root => ids.get(root)).filter(Boolean),
    instanceCount: instances.length, metadata: {}, instances,
    scriptsExecuted: false,
    warnings: [
      "Luau scripts are never executed by this browser preview.",
      "Binary files are decoded using the browser build of rbxBinaryParser.",
      "Unsupported binary property types may be omitted by the upstream decoder."
    ]
  };
}
function selectInstance(id) {
  const item = model.instances.find(entry => entry.id === id);
  if (!item) return;
  tree.querySelectorAll("button[data-id]").forEach(button => {
    const active = button.dataset.id === id;
    button.classList.toggle("selected", active);
    button.setAttribute("aria-selected", String(active));
  });
  selectedHeading.textContent = item.className + " · " + item.name;
  properties.replaceChildren();
  const entries = Object.entries(item.properties || {}).sort(([a], [b]) => a.localeCompare(b));
  if (!entries.length) {
    const p = document.createElement("p"); p.className = "empty"; p.textContent = "No stored properties."; properties.append(p); return;
  }
  for (const [key, value] of entries) {
    const row = document.createElement("div"); row.className = "property-row";
    const term = document.createElement("dt"); term.textContent = key;
    const detail = document.createElement("dd"); detail.textContent = displayValue(value.value);
    detail.title = "RBXM data type: " + value.type; row.append(term, detail); properties.append(row);
  }
}
function buildTree() {
  const byId = new Map(model.instances.map(item => [item.id, item]));
  function makeBranch(id, depth = 0) {
    const item = byId.get(id); if (!item) return null;
    const wrapper = document.createElement("div"); wrapper.className = "tree-item";
    wrapper.style.setProperty("--depth", String(depth));
    const row = document.createElement("div"); row.className = "tree-row";
    const toggle = document.createElement("button"); toggle.type = "button"; toggle.className = "tree-toggle";
    toggle.textContent = item.childIds.length ? "▸" : "·"; toggle.disabled = item.childIds.length === 0;
    toggle.setAttribute("aria-label", item.childIds.length ? "Expand children" : "No children");
    const button = document.createElement("button"); button.type = "button"; button.className = "tree-node";
    button.dataset.id = item.id; button.setAttribute("role", "treeitem"); button.setAttribute("aria-selected", "false");
    const label = document.createElement("span"); label.className = "node-label"; label.textContent = item.name || item.className;
    const type = document.createElement("span"); type.className = "node-type"; type.textContent = item.className;
    button.append(label, type); button.addEventListener("click", () => selectInstance(item.id)); row.append(toggle, button); wrapper.append(row);
    const children = document.createElement("div"); children.className = "tree-children"; children.hidden = true;
    let renderedChildren = 0;
    function renderMoreChildren() {
      const nextIds = item.childIds.slice(renderedChildren, renderedChildren + 200);
      for (const childId of nextIds) { const child = makeBranch(childId, depth + 1); if (child) children.append(child); }
      renderedChildren += nextIds.length;
      children.querySelector(".tree-load-more")?.remove();
      if (renderedChildren < item.childIds.length) {
        const more = document.createElement("button"); more.type = "button"; more.className = "tree-load-more";
        more.textContent = "Load next 200 (" + (item.childIds.length - renderedChildren).toLocaleString() + " remaining)";
        more.addEventListener("click", renderMoreChildren); children.append(more);
      }
    }
    toggle.addEventListener("click", () => {
      if (children.hidden) {
        if (renderedChildren === 0) renderMoreChildren();
        children.hidden = false; toggle.textContent = "▾"; toggle.setAttribute("aria-expanded", "true");
      } else {
        children.hidden = true; toggle.textContent = "▸"; toggle.setAttribute("aria-expanded", "false");
      }
    });
    wrapper.append(children); return wrapper;
  }
  tree.replaceChildren();
  for (const id of model.rootIds) { const node = makeBranch(id); if (node) tree.append(node); }
  document.querySelector("#tree-count").textContent = model.instanceCount.toLocaleString();
  if (model.rootIds.length) selectInstance(model.rootIds[0]);
}
function showModel(data, filename) {
  model = data; data.filename = filename;
  document.querySelector("#summary-file").textContent = filename;
  document.querySelector("#summary-count").textContent = data.instanceCount.toLocaleString();
  document.querySelector("#summary-format").textContent = data.format;
  summary.hidden = false; workspace.hidden = false;
  buildTree(); show3DPreview(document.querySelector("#viewport"), data);
  setMessage("Imported " + data.instanceCount.toLocaleString() + " Instances. " + (data.warnings || []).join(" "));
}
fileInput.addEventListener("change", async () => {
  const file = fileInput.files?.[0]; if (!file) return;
  const extension = file.name.toLowerCase().split(".").pop();
  if (!["rbxm", "rbxmx"].includes(extension)) { setMessage("Choose an .rbxm or .rbxmx model file.", true); fileInput.value = ""; return; }
  if (file.size > MAX_FILE_BYTES) { setMessage("File exceeds the 256 MiB browser preview limit.", true); fileInput.value = ""; return; }
  if (file.size === 0) { setMessage("The selected file is empty.", true); fileInput.value = ""; return; }
  progressWrap.hidden = false; progress.value = 0; progressLabel.textContent = "Reading file…";
  setMessage("Reading " + file.name + " in this browser…"); summary.hidden = true; workspace.hidden = true;
  try {
    const buffer = await file.arrayBuffer();
    progress.value = 35; progressLabel.textContent = "Parsing locally…";
    let data;
    if (extension === "rbxm") {
      if (buffer.byteLength < 32) throw new Error("File is too small to be a valid binary RBXM model.");
      const roots = decode(buffer);
      data = serializeBinaryRoots(roots);
    } else {
      const xml = new TextDecoder("utf-8", { fatal: true }).decode(buffer);
      data = parseRbxmx(xml, { maxInstances: MAX_INSTANCES });
    }
    progress.value = 100; progressLabel.textContent = "Building preview…";
    showModel(data, file.name);
  } catch (error) {
    console.error("Model import failed:", error);
    setMessage(error?.message || "The browser could not parse this model.", true);
  } finally {
    progressWrap.hidden = true;
  }
});
