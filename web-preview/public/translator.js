(() => {
  const source = document.getElementById("source");
  const output = document.getElementById("output");
  const summary = document.getElementById("summary");
  const esc = (s) => s.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;").replaceAll("'", "&#39;");

  function mapCondition(expression) {\n    return expression.replace(/\\bnil\\b/g, "null").replace(/~=/g, "!=");\n  }\n\n  function translateLine(raw, depth, stack) {
    const indentMatch = raw.match(/^\s*/);
    const body = raw.slice(indentMatch[0].length);
    const pad = "    ".repeat(Math.max(0, depth));
    if (body.trim() === "") return { code: "", status: "green", depth, change: false };

    if (/^end\s*$/.test(body)) {
      if (stack.length === 0) return { code: raw, status: "red", depth, change: false, note: "Unmatched end" };
      stack.pop();
      return { code: "", status: "green", depth: Math.max(0, depth - 1), change: true };
    }
    if (/^else\s*$/.test(body)) {
      if (stack.length === 0) return { code: raw, status: "red", depth, change: false, note: "Unmatched else" };
      return { code: "    ".repeat(Math.max(0, depth - 1)) + "else:", status: "green", depth: Math.max(0, depth - 1), change: true };
    }
    let m = body.match(/^elseif\s+(.+)\s+then\s*$/);
    if (m) {
      if (stack.length === 0) return { code: raw, status: "red", depth, change: false, note: "Unmatched elseif" };
      return { code: "    ".repeat(Math.max(0, depth - 1)) + "elif " + mapCondition(m[1]) + ":", status: /\\bnil\\b|~=/.test(m[1]) ? "yellow" : "green", depth: Math.max(0, depth - 1), change: true };
    }
    m = body.match(/^while\s+(.+)\s+do\s*$/);
    if (m) {
      stack.push("while");
      return { code: pad + "while " + mapCondition(m[1]) + ":", status: /\\bnil\\b|~=/.test(m[1]) ? "yellow" : "green", depth, change: true, nextDepth: depth + 1 };
    }
    m = body.match(/^if\s+(.+)\s+then\s*$/);
    if (m) {
      stack.push("if");
      return { code: pad + "if " + mapCondition(m[1]) + ":", status: /\\bnil\\b|~=/.test(m[1]) ? "yellow" : "green", depth, change: true, nextDepth: depth + 1 };
    }
    m = body.match(/^local\s+function\s+([A-Za-z_][\w]*)\s*\((.*)\)\s*$/);
    if (m) {
      stack.push("func");
      return { code: pad + "func " + m[1] + "(" + m[2] + "):", status: "yellow", depth, change: true, nextDepth: depth + 1, note: "Function scope/typing may differ" };
    }
    m = body.match(/^function\s+([A-Za-z_][\w]*)\s*\((.*)\)\s*$/);
    if (m) {
      stack.push("func");
      return { code: pad + "func " + m[1] + "(" + m[2] + "):", status: "yellow", depth, change: true, nextDepth: depth + 1, note: "Function scope/typing may differ" };
    }
    m = body.match(/^local\s+([A-Za-z_][\w]*)(\s*=\s*.*)?$/);
    if (m) return { code: pad + "var " + m[1] + (m[2] || ""), status: "yellow", depth, change: true, note: "Local variable scope may differ" };
    if (/^--/.test(body)) return { code: pad + "#" + body.slice(2), status: "green", depth, change: true };
    if (/^(return\b|break\s*$|continue\s*$|pass\s*$)/.test(body) || /^print\s*\(/.test(body)) {
      return { code: pad + body.replace(/\bnil\b/g, "null").replace(/~/=/g, "!="), status: body.includes("nil") || body.includes("~=") ? "yellow" : "green", depth, change: body.includes("nil") || body.includes("~=") };
    }
    if (/^else\b/.test(body) || /^elseif\b/.test(body) || /^while\b/.test(body) || /^if\b/.test(body) || /^function\b/.test(body) || /^local\b/.test(body) || /\btask\./.test(body) || /\b(game|workspace|script|Instance|Vector[23]|CFrame|UDim2|Color3)\b/.test(body)) {
      return { code: raw, status: "red", depth, change: false, note: "No direct mapping is defined for this line" };
    }
    if (/^nil\s*$/.test(body)) return { code: pad + "null", status: "green", depth, change: true };
    return { code: raw, status: "red", depth, change: false, note: "No direct mapping is defined for this line" };
  }

  function run() {
    const lines = source.value.replace(/\r\n?/g, "\n").split("\n");
    const stack = [];
    let depth = 0;
    const results = [];
    for (const line of lines) {
      const result = translateLine(line, depth, stack);
      results.push(result);
      if (Number.isInteger(result.nextDepth)) depth = result.nextDepth;
      else if (result.note === "Unmatched end" || result.note === "Unmatched else" || result.note === "Unmatched elseif") { /* keep current depth */ }
      else if (/^end\s*$/.test(line.trimStart())) depth = Math.max(0, depth - 1);
      else if (/^(else|elseif)\b/.test(line.trimStart())) depth = Math.max(0, depth - 1);
    }
    const translated = results.map(x => x.code).join("\n");
    output.replaceChildren();
    results.forEach((item, index) => {
      const row = document.createElement("div");
      row.className = "line " + item.status;
      const num = document.createElement("span");
      num.className = "number";
      num.textContent = String(index + 1);
      const code = document.createElement("span");
      code.className = "code";
      code.textContent = item.code || " ";
      row.title = item.note || (item.change ? "Translated" : "Unchanged");
      row.append(num, code);
      output.append(row);
    });
    const counts = results.reduce((a, x) => (a[x.status]++, a), { green: 0, yellow: 0, red: 0 });
    summary.textContent = counts.green + " direct · " + counts.yellow + " approximate · " + counts.red + " untranslated" + (stack.length ? " · Warning: unclosed block" : "");
    return translated;
  }
  document.getElementById("translate").addEventListener("click", run);
  document.getElementById("copy").addEventListener("click", async () => {
    try { await navigator.clipboard.writeText(run()); summary.textContent += " · Copied"; }
    catch { summary.textContent += " · Clipboard unavailable; select the output to copy."; }
  });
  document.getElementById("clear").addEventListener("click", () => { source.value = ""; run(); });
  source.addEventListener("input", run);
  run();
})();