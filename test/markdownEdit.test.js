// test/markdownEdit.test.js
const assert = require("assert");
const path = require("path");
const { loadPragmaLibrary } = require("./loadPragmaLibrary.js");

const Edit = loadPragmaLibrary(path.join(__dirname, "..", "src", "code", "markdownEdit.js"));

function run(name, fn) {
  try {
    fn();
    console.log("PASS", name);
  } catch (e) {
    console.error("FAIL", name, "-", e.message);
    process.exitCode = 1;
  }
}

function apply(text, e) {
  const out = text.slice(0, e.start) + e.replacement + text.slice(e.end);
  return { text: out, sel: out.slice(e.selStart, e.selEnd), cursor: e.selStart };
}

// [input, selStart, selEnd, style, expected text, expected selection]
[
  ["hola", 0, 4, "bold", "**hola**", "hola"],
  ["**hola**", 2, 6, "bold", "hola", "hola"],
  ["**hola**", 0, 8, "bold", "hola", "hola"],
  ["**hola**", 2, 6, "italic", "***hola***", "hola"],
  ["***hola***", 3, 7, "italic", "**hola**", "hola"],
  ["***hola***", 3, 7, "bold", "*hola*", "hola"],
  ["<u>hola</u>", 3, 7, "underline", "hola", "hola"],
  ["~~hola~~", 0, 8, "strike", "hola", "hola"],
  ["`hola`", 1, 5, "code", "hola", "hola"],
  ["di hola ya", 2, 8, "bold", "di **hola** ya", "hola"],
  ["**palabra**", 4, 6, "bold", "palabra", "palabra"],
  ["* uno\n* dos", 2, 5, "italic", "* *uno*\n* dos", "uno"],
  ["", 0, 0, "bold", "****", ""],
  ["****", 2, 2, "bold", "", ""],
].forEach(([input, a, b, style, text, sel]) => {
  run(`toggle ${style} ${JSON.stringify(input)} [${a},${b}]`, () => {
    const r = apply(input, Edit.toggleInline(input, a, b, style));
    assert.strictEqual(r.text, text);
    assert.strictEqual(r.sel, sel);
  });
});

run("clearFormat removes every style in the selection", () => {
  const s = "a **b** <u>~~c~~</u> `d`";
  assert.strictEqual(apply(s, Edit.clearFormat(s, 0, s.length)).text, "a b c d");
});

run("callout quotes the selected lines", () => {
  const s = "uno\ndos";
  assert.strictEqual(apply(s, Edit.insertCallout(s, 0, 7, "TIP")).text, "> [!TIP]\n> uno\n> dos");
});

run("callout on an empty note leaves the cursor in the body", () => {
  const r = apply("", Edit.insertCallout("", 0, 0, "NOTE"));
  assert.strictEqual(r.text, "> [!NOTE]\n> ");
  assert.strictEqual(r.cursor, r.text.length);
});

run("callout replaces the type of an existing callout", () => {
  const s = "> [!TIP]\n> x";
  assert.strictEqual(apply(s, Edit.insertCallout(s, 0, s.length, "WARNING")).text, "> [!WARNING]\n> x");
});

run("footnote adds reference and definition", () => {
  const r = apply("hola mundo", Edit.insertFootnote("hola mundo", 4));
  assert.strictEqual(r.text, "hola[^1] mundo\n\n[^1]: ");
  assert.strictEqual(r.cursor, r.text.length);
});

run("footnote takes the next free number", () => {
  const s = "a[^1]\n\n[^1]: uno";
  assert.strictEqual(apply(s, Edit.insertFootnote(s, 0)).text, "[^2]a[^1]\n\n[^1]: uno\n[^2]: ");
});

// Selections that reach into or around an existing span must never leave
// nested or broken markers behind.
[
  ["a **b** c", 0, 9, "bold", "**a b c**"],
  ["**ab** cd", 3, 8, "bold", "**ab c**d"],
  ["- item", 0, 6, "bold", "- **item**"],
  ["**a** `x*y*`", 2, 3, "bold", "a `x*y*`"],
].forEach(([input, a, b, style, text]) => {
  run(`toggle ${style} ${JSON.stringify(input)} [${a},${b}]`, () => {
    assert.strictEqual(apply(input, Edit.toggleInline(input, a, b, style)).text, text);
  });
});

// -- Multi-line selections: one pair of markers per line, after its prefix.
const whole = (s, style) => apply(s, Edit.toggleInline(s, 0, s.length, style)).text;
[
  ["- uno\n- dos", "bold", "- **uno**\n- **dos**"],
  ["- [ ] a\n- [ ] b", "strike", "- [ ] ~~a~~\n- [ ] ~~b~~"],
  ["uno\n\ndos", "bold", "**uno**\n\n**dos**"],
  ["# T\ntexto", "italic", "# *T*\n*texto*"],
  ["| a | b |\n| --- | --- |\n| c |  |", "bold", "| **a** | **b** |\n| --- | --- |\n| **c** |  |"],
  ["  - a", "bold", "  - **a**"],
  ["1) x", "bold", "1) **x**"],
  ["> - x", "bold", "> - **x**"],
  ["a\n```\nb\n```", "bold", "**a**\n```\nb\n```"],
  ["- **uno**\n- **dos**", "bold", "- uno\n- dos"],
  ["**uno**\ndos", "bold", "**uno**\n**dos**"],
].forEach(([input, style, text]) => {
  run(`multi-line ${style} ${JSON.stringify(input)}`, () => assert.strictEqual(whole(input, style), text));
});

// -- Mixed styles: whatever is produced, the app's own parser must show no
// stray markers, and both styles must survive.
const Parser = loadPragmaLibrary(path.join(__dirname, "..", "src", "code", "markdownParser.js"));
function inspect(md) {
  const seen = { text: "", types: new Set() };
  (function walk(r) {
    if (Array.isArray(r)) return r.forEach(walk);
    if (!r || typeof r !== "object") return;
    if (r.type) seen.types.add(r.type);
    if (r.type === "text") seen.text += r.text;
    Object.values(r).forEach(walk);
  })(Parser.parseInline(md, { refs: {} }));
  return seen;
}
[
  ["hola **mundo**", 0, 14, "italic", "hola mundo"],
  ["**hola** mundo", 0, 14, "italic", "hola mundo"],
  ["hola *mundo*", 0, 12, "bold", "hola mundo"],
  ["*a* b *c*", 0, 9, "bold", "a b c"],
  ["**ab** cd", 3, 8, "italic", "ab cd"],
  ["**hola mundo**", 7, 12, "italic", "hola mundo"],
].forEach(([input, a, b, style, plain]) => {
  run(`mixed ${style} ${JSON.stringify(input)} [${a},${b}]`, () => {
    const out = apply(input, Edit.toggleInline(input, a, b, style)).text;
    const seen = inspect(out);
    assert.strictEqual(seen.text, plain, out);
    assert.ok(seen.types.has("strong") && seen.types.has("em"), out + " -> " + [...seen.types]);
  });
});

run("pressing italic again on a mixed result undoes it", () => {
  const first = apply("hola **mundo**", Edit.toggleInline("hola **mundo**", 0, 14, "italic"));
  const a = first.cursor, b = a + first.sel.length;
  assert.strictEqual(apply(first.text, Edit.toggleInline(first.text, a, b, "italic")).text, "hola **mundo**");
});

run("underscores inside a word are not emphasis", () => {
  assert.strictEqual(whole("snake_case_name", "italic"), "*snake_case_name*");
});
