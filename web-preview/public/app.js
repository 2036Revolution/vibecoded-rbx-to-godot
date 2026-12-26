import { show3DPreview } from "/viewport.js";
const statusEl = document.querySelector("#service-status");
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
let model = null;

async function checkService() {
  try { const response = await fetch("/health"); if (!response.ok) throw new Error(); statusEl.textContent = "Service online"; statusEl.classList.add("online"); }
  catch { statusEl.textContent = "Service unavailable"; statusEl.classList.remove("online"); }
}
function setMessage(text, error = false) { message.textContent = text; message.classList.toggle("error", error); }
function displayValue(value) { return value && typeof value === "object" ? JSON.stringify(value, null, 2) : String(value ?? "null"); }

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
  if (!entries.length) { const p = document.createElement("p"); p.className = "empty"; p.textContent = "No stored properties."; properties.append(p); return; }
  for (const [key, value] of entries) {
    const row = document.createElement("div"); row.className = "property-row";
    const term = document.createElement("dt"); term.textContent = key;
    const detail = document.createElement("dd"); detail.textContent = displayValue(value.value); detail.title = "RBXM data type: " + value.type;
    row.append(term, detail); properties.append(row);
  }
}
function buildTree() {
  const byId = new Map(model.instances.map(item => [item.id, item]));
  function makeBranch(id, depth = 0) {
    const item = byId.get(id);
    if (!item) return null;
    const wrapper = document.createElement("div");
    wrapper.className = "tree-item";
    wrapper.style.setProperty("--depth", String(depth));

    const row = document.createElement("div");
    row.className = "tree-row";
    const toggle = document.createElement("button");
    toggle.type = "button";
    toggle.className = "tree-toggle";
    toggle.textContent = item.childIds.length ? "▸" : "·";
    toggle.disabled = item.childIds.length === 0;
    toggle.setAttribute("aria-label", item.childIds.length ? "Expand children" : "No children");

    const button = document.createElement("button");
    button.type = "button";
    button.className = "tree-node";
    button.dataset.id = item.id;
    button.setAttribute("role", "treeitem");
    button.setAttribute("aria-selected", "false");
    const label = document.createElement("span");
    label.className = "node-label";
    label.textContent = item.name || item.className;
    const type = document.createElement("span");
    type.className = "node-type";
    type.textContent = item.className;
    button.append(label, type);
    button.addEventListener("click", () => selectInstance(item.id));
    row.append(toggle, button);
    wrapper.append(row);

    const children = document.createElement("div");
    children.className = "tree-children";
    children.hidden = true;
    let renderedChildren = 0;
    function renderMoreChildren() {
      const nextIds = item.childIds.slice(renderedChildren, renderedChildren + 200);
      for (const childId of nextIds) {
        const child = makeBranch(childId, depth + 1);
        if (child) children.append(child);
      }
      renderedChildren += nextIds.length;
      const previousMore = children.querySelector(".tree-load-more");
      if (previousMore) previousMore.remove();
      if (renderedChildren < item.childIds.length) {
        const more = document.createElement("button");
        more.type = "button";
        more.className = "tree-load-more";
        more.textContent = "Load next 200 (" + (item.childIds.length - renderedChildren).toLocaleString() + " remaining)";
        more.addEventListener("click", renderMoreChildren);
        children.append(more);
      }
    }
    toggle.addEventListener("click", () => {
      if (children.hidden) {
        if (renderedChildren === 0) renderMoreChildren();
        children.hidden = false;
        toggle.textContent = "▾";
        toggle.setAttribute("aria-expanded", "true");
      } else {
        children.hidden = true;
        toggle.textContent = "▸";
        toggle.setAttribute("aria-expanded", "false");
      }
    });
    wrapper.append(children);
    return wrapper;
  }

  tree.replaceChildren();
  for (const id of model.rootIds) {
    const node = makeBranch(id);
    if (node) tree.append(node);
  }
  document.querySelector("#tree-count").textContent = model.instanceCount.toLocaleString();
  if (model.rootIds.length) selectInstance(model.rootIds[0]);
}
function showModel(data) {
  model = data;
  document.querySelector("#summary-file").textContent = data.filename;
  document.querySelector("#summary-count").textContent = data.instanceCount.toLocaleString();
  document.querySelector("#summary-format").textContent = data.format;
  summary.hidden = false; workspace.hidden = false; buildTree(); show3DPreview(document.querySelector("#viewport"), data);
  setMessage("Imported " + data.instanceCount.toLocaleString() + " Instances. " + (data.warnings || []).join(" "));
}
fileInput.addEventListener("change", () => {
  const file = fileInput.files?.[0]; if (!file) return;
  const extension = file.name.toLowerCase().split(".").pop();
  if (!["rbxm", "rbxmx"].includes(extension)) { setMessage("Choose an .rbxm or .rbxmx model file.", true); fileInput.value = ""; return; }
  progressWrap.hidden = false; progress.value = 0; progressLabel.textContent = "Uploading…";
  setMessage("Preparing " + file.name + "…"); summary.hidden = true; workspace.hidden = true;
  const xhr = new XMLHttpRequest(); xhr.open("POST", "/api/import"); xhr.setRequestHeader("Content-Type", "application/octet-stream"); xhr.setRequestHeader("X-File-Name", encodeURIComponent(file.name));
  xhr.upload.addEventListener("progress", event => { if (!event.lengthComputable) return; const percent = Math.round(event.loaded / event.total * 100); progress.value = percent; progressLabel.textContent = "Uploading… " + percent + "%"; });
  xhr.addEventListener("load", () => {
    progressWrap.hidden = true; let result;
    try { result = JSON.parse(xhr.responseText); } catch { setMessage("The preview service returned an invalid response.", true); return; }
    if (xhr.status < 200 || xhr.status >= 300) { setMessage(result.error || "Import failed.", true); return; }
    showModel(result);
  });
  xhr.addEventListener("error", () => { progressWrap.hidden = true; setMessage("Upload failed. Check that the preview service is running.", true); });
  xhr.send(file);
});
checkService();
