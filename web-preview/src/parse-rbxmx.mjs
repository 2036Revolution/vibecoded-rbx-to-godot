import { XMLParser, XMLValidator } from "fast-xml-parser";

const MAX_XML_DEPTH = 512;
const MAX_PROPERTIES_PER_INSTANCE = 5000;

const asArray = value => value == null ? [] : Array.isArray(value) ? value : [value];
const textOf = value => {
  if (value == null) return "";
  if (typeof value !== "object") return String(value);
  if (value["#text"] != null) return String(value["#text"]);
  if (value["#cdata"] != null) return String(value["#cdata"]);
  return "";
};
const numberOf = value => {
  const number = Number(textOf(value));
  return Number.isFinite(number) ? number : 0;
};
const vector2 = value => ({ X: numberOf(value?.X), Y: numberOf(value?.Y) });
const vector3 = value => ({ X: numberOf(value?.X), Y: numberOf(value?.Y), Z: numberOf(value?.Z) });

function genericXmlValue(value, depth = 0) {
  if (depth > 16) return "[Maximum XML property depth reached]";
  if (value == null || typeof value !== "object") return value ?? "";
  if (Array.isArray(value)) return value.slice(0, 1000).map(item => genericXmlValue(item, depth + 1));
  const result = {};
  for (const [key, child] of Object.entries(value).slice(0, 1000)) {
    if (key === "#text" || key === "#cdata") result.text = String(child);
    else result[key] = genericXmlValue(child, depth + 1);
  }
  return result;
}

function propertyValue(type, node, referents) {
  const raw = textOf(node);
  switch (type.toLowerCase()) {
    case "string":
    case "protectedstring":
    case "binarystring":
    case "sharedstring":
    case "content":
    case "uniqueid":
      return raw;
    case "bool":
      return raw.toLowerCase() === "true" || raw === "1";
    case "int":
    case "int32":
    case "token":
    case "brickcolor":
      return Number.parseInt(raw, 10) || 0;
    case "int64":
      return raw || "0";
    case "float":
    case "double":
      return Number.parseFloat(raw) || 0;
    case "vector2":
      return vector2(node);
    case "vector3":
    case "vector3int16":
      return vector3(node);
    case "color3uint8": {
      // Stored as one packed 0xAARRGGBB number, not as R/G/B elements.
      const packed = Number.parseInt(raw, 10);
      if (Number.isFinite(packed)) return { R: ((packed >>> 16) & 255) / 255, G: ((packed >>> 8) & 255) / 255, B: (packed & 255) / 255 };
      return { R: numberOf(node?.R), G: numberOf(node?.G), B: numberOf(node?.B) };
    }
    case "color3":
      return { R: numberOf(node?.R), G: numberOf(node?.G), B: numberOf(node?.B) };
    case "coordinateframe":
    case "cframe":
      return {
        Position: vector3(node),
        Orientation: ["R00","R01","R02","R10","R11","R12","R20","R21","R22"].map(key => node?.[key] == null ? (key[1] === key[2] ? 1 : 0) : numberOf(node[key]))
      };
    case "ref": {
      const target = referents.get(raw);
      return target ? { $instanceRef: target } : raw === "null" || raw === "" ? null : { $unresolvedRef: raw };
    }
    case "udim":
      return { Scale: numberOf(node?.S), Offset: numberOf(node?.O) };
    case "udim2":
      return { X: { Scale: numberOf(node?.XS), Offset: numberOf(node?.XO) }, Y: { Scale: numberOf(node?.YS), Offset: numberOf(node?.YO) } };
    case "numberrange":
      return { Min: numberOf(node?.Min), Max: numberOf(node?.Max) };
    case "rect":
      return { Min: vector2(node?.min || node?.Min), Max: vector2(node?.max || node?.Max) };
    case "enum":
    case "enumitem":
      return raw || genericXmlValue(node);
    default:
      return genericXmlValue(node);
  }
}

export function parseRbxmx(xml, { maxInstances = 200000 } = {}) {
  if (typeof xml !== "string" || xml.length === 0) {
    throw Object.assign(new Error("The RBXMX file is empty."), { statusCode: 422 });
  }
  if (/<!DOCTYPE|<!ENTITY/i.test(xml)) {
    throw Object.assign(new Error("Document type declarations and custom XML entities are not accepted."), { statusCode: 422 });
  }

  const validation = XMLValidator.validate(xml, { allowBooleanAttributes: false });
  if (validation !== true) {
    throw Object.assign(new Error("The RBXMX XML is malformed near " + (validation.err?.line ?? "an unknown line") + "."), { statusCode: 422 });
  }

  let document;
  try {
    const parser = new XMLParser({
      ignoreAttributes: false,
      attributeNamePrefix: "@_",
      textNodeName: "#text",
      cdataPropName: "#cdata",
      parseTagValue: false,
      trimValues: true,
      allowBooleanAttributes: false,
      processEntities: true
    });
    document = parser.parse(xml);
  } catch {
    throw Object.assign(new Error("The RBXMX XML could not be parsed."), { statusCode: 422 });
  }

  const roblox = document?.roblox;
  if (!roblox || !Array.isArray(asArray(roblox.Item)) || asArray(roblox.Item).length === 0) {
    throw Object.assign(new Error("This XML does not contain a Roblox model."), { statusCode: 422 });
  }

  const records = [];
  const referents = new Map();
  function collect(item, parentId, depth) {
    if (depth > MAX_XML_DEPTH) throw Object.assign(new Error("The RBXMX hierarchy is too deeply nested."), { statusCode: 422 });
    if (records.length >= maxInstances) throw Object.assign(new Error("Model exceeds configured Instance limit (" + maxInstances + ")."), { statusCode: 413 });
    if (!item || typeof item !== "object" || !item["@_class"]) throw Object.assign(new Error("An RBXMX Item is missing its class attribute."), { statusCode: 422 });

    const id = "i" + (records.length + 1);
    const record = {
      id,
      parentId,
      className: String(item["@_class"]),
      name: String(item.Properties?.string && asArray(item.Properties.string).find(p => p?.["@_name"] === "Name") ? textOf(asArray(item.Properties.string).find(p => p?.["@_name"] === "Name")) : item["@_class"]),
      isService: false,
      childIds: [],
      properties: {},
      _xml: item
    };
    records.push(record);

    const referent = item["@_referent"];
    if (referent && referent !== "null") {
      if (referents.has(referent)) throw Object.assign(new Error("Duplicate RBXMX referent identifier."), { statusCode: 422 });
      referents.set(referent, id);
    }

    for (const child of asArray(item.Item)) {
      const childRecord = collect(child, id, depth + 1);
      record.childIds.push(childRecord.id);
    }
    return record;
  }

  const rootItems = asArray(roblox.Item);
  const roots = rootItems.map(item => collect(item, null, 0));

  for (const record of records) {
    const propertyGroups = record._xml.Properties || {};
    let propertyCount = 0;
    for (const [type, group] of Object.entries(propertyGroups)) {
      if (type.startsWith("@_")) continue;
      for (const property of asArray(group)) {
        const name = property?.["@_name"];
        if (!name) continue;
        if (++propertyCount > MAX_PROPERTIES_PER_INSTANCE) {
          throw Object.assign(new Error("An Instance contains too many serialized properties."), { statusCode: 422 });
        }
        record.properties[name] = { type, value: propertyValue(type, property, referents) };
      }
    }
    delete record._xml;
  }

  const metadata = {};
  for (const meta of asArray(roblox.Meta)) {
    if (meta?.["@_name"]) metadata[meta["@_name"]] = textOf(meta);
  }

  return {
    format: "RBXMX",
    rootIds: roots.map(root => root.id),
    instanceCount: records.length,
    metadata,
    instances: records,
    scriptsExecuted: false,
    warnings: [
      "Luau scripts are not executed during import.",
      "Unknown XML property types are retained as structured raw values.",
      "Only a subset of Roblox XML property types is normalized for preview."
    ]
  };
}
