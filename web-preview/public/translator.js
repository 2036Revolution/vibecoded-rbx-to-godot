(() => {
  "use strict";

  function replaceOutsideStrings(text, replacements) {
    let out = "", quote = "", escaped = false, comment = false;
    for (let i = 0; i < text.length; i++) {
      const ch = text[i], next = text[i + 1];
      if (comment) { out += text.slice(i); break; }
      if (quote) {
        out += ch;
        if (escaped) escaped = false;
        else if (ch === "\\") escaped = true;
        else if (ch === quote) quote = "";
        continue;
      }
      if (ch === "'" || ch === '"') { quote = ch; out += ch; continue; }
      if (ch === "-" && next === "-") { comment = true; out += text.slice(i); break; }
      let matched = false;
      for (const [from, to] of replacements) {
        if (text.startsWith(from, i)) {
          const word = /^[A-Za-z_]/.test(from[0]);
          const before = i === 0 ? "" : text[i - 1];
          const after = text[i + from.length] || "";
          if (!word || (!/[A-Za-z0-9_]/.test(before) && !/[A-Za-z0-9_]/.test(after))) {
            out += to; i += from.length - 1; matched = true; break;
          }
        }
      }
      if (!matched) out += ch;
    }
    return out;
  }

  function convertExpression(text) {
    return replaceOutsideStrings(text, [["~=", "!="], ["..", "+"], ["nil", "null"]]);
  }

  function translate(sourceText) {
    const lines = String(sourceText).replace(/\r\n?/g, "\n").split("\n");
    const output = [], statuses = [], stack = [];
    let depth = 0;
    const add = (code, status, note = "") => {
      output.push(code);
      statuses.push({ line: output.length, code, status, note });
    };

    for (const raw of lines) {
      const leading = raw.match(/^\s*/)[0];
      const body = raw.slice(leading.length);
      const trimmed = body.trim();
      const pad = "    ".repeat(Math.max(0, depth));
      if (!trimmed) { add("", "green", "Blank line"); continue; }
      if (/^--/.test(trimmed)) {
        add(pad + "#" + trimmed.slice(2), "green", "Lua comment converted to GDScript comment");
        continue;
      }

      let match;
      if ((match = trimmed.match(/^while\s+(.+?)\s+do\s*$/))) {
        add(pad + "while " + convertExpression(match[1]) + ":", "green", "while/do converted to GDScript while");
        stack.push("while"); depth++; continue;
      }
      if ((match = trimmed.match(/^if\s+(.+?)\s+then\s*$/))) {
        add(pad + "if " + convertExpression(match[1]) + ":", "green", "if/then converted to GDScript if");
        stack.push("if"); depth++; continue;
      }
      if ((match = trimmed.match(/^elseif\s+(.+?)\s+then\s*$/))) {
        if (stack.at(-1) !== "if") { add(raw, "red", "No matching if block; left unchanged"); continue; }
        depth = Math.max(0, depth - 1);
        add("    ".repeat(depth) + "elif " + convertExpression(match[1]) + ":", "green", "elseif/then converted to elif");
        depth++; continue;
      }
      if (trimmed === "else") {
        if (stack.at(-1) !== "if") { add(raw, "red", "No matching if block; left unchanged"); continue; }
        depth = Math.max(0, depth - 1);
        add("    ".repeat(depth) + "else:", "green", "else converted to GDScript syntax");
        depth++; continue;
      }
      if (trimmed === "end") {
        if (!stack.length) { add(raw, "red", "Unmatched end; left unchanged"); continue; }
        stack.pop(); depth = Math.max(0, depth - 1);
        add("", "green", "Lua end closes the previous block");
        continue;
      }
      if ((match = trimmed.match(/^local\s+function\s+([A-Za-z_]\w*)\s*\((.*)\)\s*$/)) ||
          (match = trimmed.match(/^function\s+([A-Za-z_]\w*)\s*\((.*)\)\s*$/))) {
        add(pad + "func " + match[1] + "(" + match[2] + "):", "yellow", "Function scope, typing, and return behavior may differ");
        stack.push("function"); depth++; continue;
      }
      if (/^function\s+[^ (]+:/.test(trimmed)) {
        add(raw, "red", "Method declaration syntax needs manual review; not guessed"); continue;
      }
      if ((match = trimmed.match(/^local\s+(.+)$/))) {
        const converted = convertExpression(match[1]);
        add(pad + "var " + converted, "yellow", "local becomes var; scope and inferred typing may differ");
        continue;
      }
      if ((match = trimmed.match(/^task\.wait\(\s*(.*?)\s*\)\s*$/))) {
        if (!match[1]) {
          add(pad + "await get_tree().process_frame", "yellow",
            "Approximation: yields until the next Godot process frame; Roblox task.wait() resumes on Roblox's scheduler");
        } else {
          add(pad + "await get_tree().create_timer(" + convertExpression(match[1]) + ").timeout", "yellow",
            "Converted to a Godot one-shot timer; this is not identical to Roblox task.wait because timing and scheduling may differ. Requires a Node script with SceneTree access");
        }
        continue;
      }
      if ((match = trimmed.match(/^([A-Za-z_]\w*)\s*:\s*Destroy\s*\(\s*\)\s*$/)) && match[1] !== "game") {
        add(pad + match[1] + ".queue_free()", "yellow",
          "Approximation based on Godot Node.queue_free(); only valid when this variable refers to a Godot Node. Roblox Instance:Destroy() has additional engine-specific behavior");
        continue;
      }
      if (/^game\s*:\s*Destroy\s*\(\s*\)\s*$/.test(trimmed)) {
        add(raw, "red", "game is Roblox's DataModel, not the Godot SceneTree or a Node; no safe direct equivalent is assumed");
        continue;
      }
      if (/^repeat\b/.test(trimmed) || /^until\b/.test(trimmed)) {
        add(raw, "red", "repeat/until needs a control-flow rewrite and is intentionally not guessed"); continue;
      }
      if (/^for\b/.test(trimmed)) {
        add(raw, "red", "Luau for-loop form is not yet mapped; left unchanged"); continue;
      }

      const hasUnsupportedRobloxApi = /\b(?:task|game|workspace|script|Instance|Vector2|Vector3|CFrame|Color3|UDim2|Players|RunService)\b/.test(trimmed);
      const transformed = convertExpression(trimmed);
      const hasSyntaxChange = transformed !== trimmed;
      const looksLikeGdscriptAlready = /^(?:print|push_warning|push_error|assert|return|break|continue|pass)\b/.test(transformed) ||
        /^[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*\s*(?:=|\+=|-=|\*=|\/=|\.=)/.test(transformed) ||
        /^[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*\s*\(/.test(transformed) ||
        /^(?:true|false|null|-?\d+(?:\.\d+)?|["'])/.test(transformed);
      if (hasUnsupportedRobloxApi) {
        add(raw, "red", "Roblox API has no verified mapping in this translator; line left unchanged");
      } else if (looksLikeGdscriptAlready || hasSyntaxChange) {
        add(pad + transformed, hasSyntaxChange ? "yellow" : "green",
          hasSyntaxChange ? "Luau expression operator/value converted; review semantic differences" : "Already valid-looking GDScript syntax; kept unchanged");
      } else {
        add(raw, "red", "No documented direct mapping for this line; left unchanged");
      }
    }

    if (stack.length) {
      const open = stack[stack.length - 1];
      statuses.push({ line: statuses.length + 1, code: "", status: "red", note: "Unclosed " + open + " block" });
    }
    return {
      code: output.join("\n"),
      lines: statuses,
      counts: statuses.reduce((a, x) => (a[x.status]++, a), { green: 0, yellow: 0, red: 0 })
    };
  }

  globalThis.LuauTranslator = { translate };
  if (typeof document === "undefined") return;

  const source = document.getElementById("source");
  const output = document.getElementById("output");
  const summary = document.getElementById("summary");
  function render() {
    const result = translate(source.value);
    output.replaceChildren();
    result.lines.forEach((item, index) => {
      const row = document.createElement("div");
      row.className = "line " + item.status;
      const number = document.createElement("span");
      number.className = "number";
      number.textContent = String(index + 1);
      const code = document.createElement("span");
      code.className = "code";
      code.textContent = item.code || " ";
      row.title = item.note;
      row.append(number, code);
      output.append(row);
    });
    summary.textContent = result.counts.green + " direct · " + result.counts.yellow + " approximate · " + result.counts.red + " untranslated";
    return result.code;
  }
  document.getElementById("translate").addEventListener("click", render);
  document.getElementById("copy").addEventListener("click", async () => {
    try { await navigator.clipboard.writeText(render()); summary.textContent += " · Copied"; }
    catch { summary.textContent += " · Clipboard unavailable; select output to copy."; }
  });
  document.getElementById("clear").addEventListener("click", () => { source.value = ""; render(); });
  source.addEventListener("input", render);
  render();
})();