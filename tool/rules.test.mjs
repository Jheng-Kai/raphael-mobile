import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { arbs, digest, json, read, root, tracked } from "./desktop.mjs";
import { trackedHits } from "./desktop/repo-clean.mjs";
import { stripFiles } from "./desktop/strip-comments.mjs";
import { generated, screenIssues, sources, unused, wordIssues } from "./rules.mjs";

test("code holds no comment", () => {
  const results = stripFiles(sources());
  assert.deepEqual(results.filter(({ error, found }) => error || found.length).map(({ path, error, found }) => path + ": " + (error ?? found.join("; "))), []);
});

test("no tracked file holds a mark of history", () => {
  assert.deepEqual(trackedHits(), []);
});

test("code files stay within 2000 lines", () => {
  assert.deepEqual(sources().filter(path => read(path).split("\n").length > 2001), []);
});

test("what comes from the desktop is not edited here", () => {
  assert.equal(digest(), json("tool/desktop.json").digest, "Change it on the desktop, then run node tool/sync.mjs");
});

test("every language has every word with the same placeholders", () => {
  assert.deepEqual(wordIssues(), []);
});

test("the system asks for permission in every language", () => {
  const { strings } = json("ios/Runner/InfoPlist.xcstrings");
  const asked = [...read("ios/Runner/Info.plist").matchAll(/<key>(\w+UsageDescription)<\/key>\s*<string>([^<]+)</g)];
  assert.deepEqual(Object.keys(strings).sort(), asked.map(([, key]) => key).sort());
  const names = { zh_TW: "zh-Hant", zh_CN: "zh-Hans" };
  const locales = arbs().map(path => json(path)["@@locale"]).filter(locale => !["zh", "pt"].includes(locale)).map(locale => names[locale] ?? locale.replace("_", "-"));
  for (const [, key, english] of asked) {
    assert.deepEqual(Object.keys(strings[key].localizations).sort(), locales.toSorted(), key);
    assert.equal(strings[key].localizations.en.stringUnit.value, english);
  }
});

test("Chinese words write the name Raphael in Latin letters", () => {
  for (const locale of ["zh", "zh_TW", "zh_CN"]) assert.doesNotMatch(read(`lib/l10n/app_${locale}.arb`), /拉斐[爾尔]/);
});

test("no word, icon or asset is left unused", () => {
  assert.deepEqual(unused(), []);
});

test("literal labels, loose tokens, fixed text sizes and foreign icons are found", () => {
  const check = text => screenIssues("lib/chat.dart", text).map(issue => issue.split(" ")[1]);
  assert.deepEqual(check("Text('Hello'); TextSpan(text: \"Word\"); Tooltip(message: 'Tip');"), ["literal", "literal", "literal"]);
  assert.deepEqual(check("Semantics(label: 'Name'); Text(\n'''Hi $name'''); Text(ok ? 'Yes' : 'No');"), Array(4).fill("literal"));
  assert.deepEqual(check("Text(words.send); Text('$count'); Icon(Lucide.add, key: Key('add')); Icon(Icons.circle);"), []);
  assert.deepEqual(check("Color(0xff445566); Colors.red; TextStyle(fontSize: 12); Radius.circular(4);"), Array(4).fill("token"));
  assert.deepEqual(check("Text(value, textScaler: TextScaler.noScaling); Icon(Icons.add);"), ["accessibility", "icon"]);
  assert.deepEqual(screenIssues("ios/View.swift", 'DispatchQueue(label: "app.network"); Button(label: "Save")'), ["ios/View.swift:1 literal"]);
  assert.deepEqual(screenIssues("android/View.kt", 'Text(text = "Welcome")'), ["android/View.kt:1 literal"]);
});

test("screens use the shared words, tokens and icons", () => {
  const screens = sources().filter(path => /^lib\/.*\.dart$|\.(?:swift|kt)$/.test(path));
  assert.deepEqual(screens.flatMap(path => screenIssues(path, read(path))), []);
});

test("data knows nothing of the screens, and one file speaks to the link", () => {
  const imports = path => [...read(path).matchAll(/^import '([^']+)'/gm)].map(match => match[1]);
  const dart = tracked().filter(path => /^lib\/.*\.dart$/.test(path) && !generated(path));
  assert.deepEqual(dart.filter(path => path.startsWith("lib/data/") && imports(path).some(name => /^(?:\.\.\/)+(?:ui|app)\//.test(name))), []);
  assert.deepEqual(dart.filter(path => imports(path).some(name => name.includes("src/rust/"))), ["lib/data/services/phone_link.dart"]);
});

test("every rule has its own ID and names tests that exist", () => {
  const rows = read(".agents/product/RULES.md").split("\n").filter(line => line.startsWith("| R-")).map(line => line.split("|").map(cell => cell.trim()));
  const ids = rows.map(row => row[1]);
  assert.equal(new Set(ids).size, ids.length);
  for (const [, id, , , , severity, evidence] of rows) {
    assert.match(severity, /^(?:critical|hard|normal)$/, id);
    for (const name of evidence.split(/;\s+/)) {
      const [path, title] = name.split("::");
      assert.ok(existsSync(join(root, path)), id + " names " + path);
      const text = read(path).replaceAll("\\'", "'");
      assert.ok(title && text.includes(title), id + " names " + name);
    }
  }
});
