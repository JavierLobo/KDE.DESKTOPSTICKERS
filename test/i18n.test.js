// test/i18n.test.js
const assert = require("assert");
const fs = require("fs");
const path = require("path");

const dir = path.join(__dirname, "..", "src", "i18n");
const load = (f) => JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"));
const es = load("es.json");

function run(name, fn) {
  try {
    fn();
    console.log("PASS", name);
  } catch (e) {
    console.error("FAIL", name, "-", e.message);
    process.exitCode = 1;
  }
}

fs.readdirSync(dir).filter((f) => f.endsWith(".json")).forEach((f) => {
  run(`${f} has the same keys as es.json`, () => {
    assert.deepStrictEqual(Object.keys(load(f)).sort(), Object.keys(es).sort());
  });
});

run("es.json has the new toolbar keys", () => {
  ["undo", "redo", "indent", "outdent", "clearFormat", "callout", "footnote", "date"].forEach((k) => {
    assert.ok(es["MarkdownToolbar." + k], "missing MarkdownToolbar." + k);
  });
});
