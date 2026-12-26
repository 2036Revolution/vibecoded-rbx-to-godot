const MAX_DEPTH = 12;
const MAX_ITEMS = 1000;
function valueToJson(value, ids, depth = 0, seen = new WeakSet()) {
  if (value == null) return null;
  if (["string","boolean"].includes(typeof value)) return value;
  if (typeof value === "number") return Number.isFinite(value) ? value : String(value);
  if (typeof value === "bigint") return value.toString();
  if (typeof value !== "object") return String(value);
  const ref = ids.get(value);
  if (ref) return { $instanceRef: ref };
  if (depth >= MAX_DEPTH) return "[Maximum serialization depth reached]";
  if (seen.has(value)) return "[Circular reference]";
  seen.add(value);
  if (Array.isArray(value)) {
    const out = value.slice(0, MAX_ITEMS).map(v => valueToJson(v, ids, depth + 1, seen));
    seen.delete(value);
    return out;
  }
  const out = {};
  for (const [key, child] of Object.entries(value).slice(0, MAX_ITEMS)) {
    if (typeof child !== "function") out[key] = valueToJson(child, ids, depth + 1, seen);
  }
  seen.delete(value);
  return out;
}
function collect(roots, maxInstances) {
  const nodes = [], ids = new Map();
  const stack = roots.map(instance => ({ instance, parentId: null })).reverse();
  while (stack.length) {
    const { instance, parentId } = stack.pop();
    if (nodes.length >= maxInstances) throw Object.assign(new Error("Model exceeds configured Instance limit (" + maxInstances + ")."), { statusCode: 413 });
    const id = "i" + (nodes.length + 1);
    ids.set(instance, id);
    const children = Array.from(instance.Children ?? []);
    nodes.push({ instance, id, parentId, children });
    for (let i = children.length - 1; i >= 0; i--) stack.push({ instance: children[i], parentId: id });
  }
  return { nodes, ids };
}
export function serializeRobloxFile(file, { maxInstances = 200000 } = {}) {
  if (!file || !Array.isArray(file.Roots) || file.Roots.length === 0) {
    throw Object.assign(new Error("The uploaded file did not contain a readable Roblox model."), { statusCode: 422 });
  }
  const { nodes, ids } = collect(file.Roots, maxInstances);
  const instances = nodes.map(({ instance, id, parentId, children }) => {
    const properties = {};
    for (const [name, entry] of instance.Props ?? []) properties[name] = { type: entry.type, value: valueToJson(entry.value, ids) };
    return { id, parentId, className: instance.ClassName || "Unknown", name: instance.Name || "", isService: Boolean(instance.IsService), childIds: children.map(child => ids.get(child)).filter(Boolean), properties };
  });
  return {
    format: "RBXM",
    rootIds: file.Roots.map(root => ids.get(root)).filter(Boolean),
    instanceCount: instances.length,
    metadata: Object.fromEntries(file.Metadata ?? []),
    instances,
    scriptsExecuted: false,
    warnings: ["Luau scripts are not executed during import.", "Unsupported RBXM property types may be omitted by the upstream parser."]
  };
}
