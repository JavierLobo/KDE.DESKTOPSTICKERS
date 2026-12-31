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
