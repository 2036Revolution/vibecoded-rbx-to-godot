(() => {
  const source = document.getElementById("source");
  const output = document.getElementById("output");
  const summary = document.getElementById("summary");

  function mapCondition(expression) {
    return expression.replace(/\bnil\b/g, "null").replace(/~=/g, "!=");
  }

  function translateLine(raw, depth, stack) {
    const indentMatch = raw.match(/^\s*/);
    const body = raw.slice(indentMatch[0].length);
    const pad = "    ".repeat(Math.max(0, depth));
    if (body.trim() === "") return { code: "", status: "green", change: false };

    if (/^end\s*$/.test(body)) {
      if (stack.length === 0) return { code: raw, status: "red", note: "Unmatched end" };
      stack.pop();
      return { code: "", status: "green", change: true, closeBlock: true };
    }
    if (/^else\s*$/.test(body)) {
      if (stack.at(-1) !== "if") return { code: raw, status: "red", note: "No matching if block" };
      return { code: "    ".repeat(Math.max(0, depth - 1)) + "else:", status: "green", change: true, dedent: true };
    }
    let m = body.match(/^elseif\s+(.+)\s+then\s*$/);
    if (m) {
      if (stack.at(-1) !== "if") return { code: raw, status: "red", note: "No matching if block" };
      const approximate = /\bnil\b|~=/.test(m[1]);
      return { code: "    ".repeat(Math.max(0, depth - 1)) + "elif " + mapCondition(m[1]) + ":", status: approximate ? "yellow" : "green", change: true, dedent: true };
    }
    m = body.match(/^while\s+(.+)\s+do\s*$/);
    if (m) {
      stack.push("while");
      const approximate = /\bnil\b|~=/.test(m[1]);
      return { code: pad + "while " + mapCondition(m[1]) + ":", status: approximate ? "yellow" : "green", change: true, openBlock: true };
    }
    m = body.match(/^if\s+(.+)\s+then\s*$/);
    if (m) {
      stack.push("if");
      const approximate = /\bnil\b|~=/.test(m[1]);
      return { code: pad + "if " + mapCondition(m[1]) + ":", status: approximate ? "yellow" : "green", change: true, openBlock: true };
    }
    m = body.match(/^local\s+function\s+([A-Za-z_][\w]*)\s*\((.*)\)\s*$/);
    if (m) {
      stack.push("func");
      return { code: pad + "func " + m[1] + "(" + m[2] + "):", status: "yellow", change: true, openBlock: true, note: "Function scope and typing may differ" };
    }
    m = body.match(/^function\s+([A-Za-z_][\w]*)\s*\((.*)\)\s*$/);
    if (m) {
      stack.push("func");
      return { code: pad + "func " + m[1] + "(" + m[2] + "):", status: "yellow", change: true, openBlock: true, note: "Function scope and typing may differ" };
    }
    m = body.match(/^local\s+([A-Za-z_][\w]*)(\s*=\s*.*)?$/);
    if (m) return { code: pad + "var " + m[1] + (m[2] || ""), status: "yellow", change: true, note: "Local variable scope may differ" };
    if (/^--/.test(body)) return { code: pad + "#" + body.slice(2), status: "green", change: true };
    if (/^(return\b|break\s*$|continue\s*$)/.test(body) || /^print\s*\(/.test(body)) {
      const approximate = /\bnil\b|~=/.test(body);
      return { code: pad + body.replace(/\bnil\b/g, "null").replace(/~=/g, "!="), status: approximate ? "yellow" : "green", change: approximate };
    }
    if (/^else\b/.test(body) || /^elseif\b/.test(body) || /^while\b/.test(body) || /^if\b/.test(body) || /^function\b/.test(body) || /^local\b/.test(body) || /\btask\./.test(body) || /\b(game|workspace|script|Instance|Vector[23]|CFrame|UDim2|Color3)\b/.test(body)) {
      return { code: raw, status: "red", change: false, note: "No direct mapping is defined for this line" };
    }
    if (/^nil\s*$/.test(body)) return { code: pad + "null", status: "green", change: true };
    return { code: raw, status: "red", change: false, note: "No direct mapping is defined for this line" };
  }

  function run() {
    const lines = source.value.replace(/\r\n?/g, "\n").split("\n");
    const stack = [];
    let depth = 0;
    const results = [];
    for (const line of lines) {
      const result = translateLine(line, depth, stack);
      results.push(result);
      if (result.openBlock) depth += 1;
      if (result.dedent || result.closeBlock) depth = Math.max(0, depth - 1);
    }
    const translated = results.map(item => item.code).join("\n");
    output.replaceChildren();
    results.forEach((item, index) => {
      const row = document.createElement("div");
      row.className = "line " + item.status;
      const number = document.createElement("span");
      number.className = "number";
      number.textContent = String(index + 1);
      const code = document.createElement("span");
      code.className = "code";
      code.textContent = item.code || " ";
      row.title = item.note || (item.change ? "Translated" : "Unchanged");
      row.append(number, code);
      output.append(row);
    });
    const counts = results.reduce((acc, item) => (acc[item.status]++, acc), { green: 0, yellow: 0, red: 0 });
    summary.textContent = counts.green + " direct · " + counts.yellow + " approximate · " + counts.red + " untranslated" + (stack.length ? " · Warning: unclosed block" : "");
    return translated;
  }

  document.getElementById("translate").addEventListener("click", run);
  document.getElementById("copy").addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(run());
      summary.textContent += " · Copied";
    } catch {
      summary.textContent += " · Clipboard unavailable; select the output to copy.";
    }
  });
  document.getElementById("clear").addEventListener("click", () => {
    source.value = "";
    run();
  });
  source.addEventListener("input", run);
  run();
})();