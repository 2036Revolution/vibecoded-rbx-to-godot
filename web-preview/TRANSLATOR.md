# Luau → GDScript Translator

A small, offline, browser-based experiment. Open `index.html` in a browser, or visit the GitHub Pages site and choose **Luau → GDScript Translator**.

- No AI API, account, API key, or network request is used by the translator.
- Input stays in the browser and is not uploaded.
- The original input is never modified.
- Green lines are direct syntax mappings; yellow lines are approximate; red lines are copied unchanged because no explicit mapping is defined.
- The translator is intentionally limited and is not a complete Luau parser or a reliable compiler.
- The repository's compatibility and API documentation are the reference, but only explicitly coded rules are applied. Documentation does not cause the tool to invent an implementation.

Currently recognized patterns include simple `while ... do`, `if ... then`, `elseif ... then`, `else`, `end`, basic function declarations, local variable declarations, comments, and a few simple statements. Unsupported Roblox APIs such as `task.wait`, `game`, `workspace`, and `Instance` are left unchanged and marked red.

Review every output line. A red line may not be valid GDScript.
