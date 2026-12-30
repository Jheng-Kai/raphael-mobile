import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { artwork } from "./artwork.mjs";
import { arbs, digest, json, root } from "./desktop.mjs";

const desktop = resolve(process.argv[2] ?? join(root, "../Raphael"));
const git = (...args) => execFileSync("git", ["-C", desktop, ...args], { encoding: "utf8" }).trim();
const text = path => readFileSync(join(desktop, path), "utf8").replaceAll("\r\n", "\n");
const languages = "import json, runpy, sys; m = runpy.run_path(sys.argv[1]); print(json.dumps({'limit': m['MAX_LANGUAGES'], 'groups': m['language_groups']()['groups']}))";

function write(path, content) {
  mkdirSync(dirname(join(root, path)), { recursive: true });
  writeFileSync(join(root, path), content);
}

if (git("status", "--porcelain", "--untracked-files=no")) throw new Error("Commit the desktop's changes first: " + desktop);

const link = "app/src-tauri/link/";
rmSync(join(root, "rust/link"), { recursive: true, force: true });
for (const path of git("ls-files", link).split("\n")) write("rust/link/" + path.slice(link.length), text(path));
for (const name of ["publish-check.mjs", "publish-gate.mjs", "repo-clean.mjs", "strip-comments.mjs", "strip_comments.py"]) {
  write("tool/desktop/" + name, text("app/scripts/" + name));
}

for (const [path, content] of Object.entries(await artwork(desktop))) write(path, content);
const speech = execFileSync("python", ["-I", "-B", "-c", languages, join(desktop, "core/src/raphael_core/languages.py")], { encoding: "utf8" });
write("assets/speech.json", JSON.stringify(JSON.parse(speech)) + "\n");

const { readCatalogs } = await import(pathToFileURL(join(desktop, "app/scripts/look/native/catalogs.mjs")));
const catalogs = readCatalogs(join(desktop, "app/src/main/i18n"));
const names = json("tool/words.json");
for (const path of arbs()) {
  const words = json(path);
  const locale = { zh: "zh-TW", pt: "pt-BR" }[words["@@locale"]] ?? words["@@locale"].replace("_", "-");
  for (const [name, key] of Object.entries(names)) {
    if (!catalogs[locale][key]) throw new Error(`The desktop has no ${locale} words for ${key}`);
    words[name] = catalogs[locale][key];
  }
  write(path, JSON.stringify(words, null, 2) + "\n");
}

const icons = json("tool/icons.json");
const lucide = "app/node_modules/lucide-static/";
const points = JSON.parse(text(lucide + "font/codepoints.json"));
const code = name => {
  if (!points[name]) throw new Error("The desktop has no icon " + name);
  return points[name];
};
write("lib/app/lucide.dart", "import 'package:flutter/widgets.dart';\n\nabstract final class Lucide {\n" +
  Object.entries(icons).map(([name, icon]) => `  static const ${name} = IconData(0x${code(icon).toString(16)}, fontFamily: 'Lucide');\n`).join("") + "}\n");
write("assets/licenses/lucide.txt", text(lucide + "LICENSE"));
const flutter = JSON.parse(execFileSync("flutter --version --machine", { encoding: "utf8", shell: true })).flutterRoot;
const system = { win32: "windows", darwin: "darwin" }[process.platform] ?? "linux";
execFileSync(join(flutter, "bin/cache/artifacts/engine", system + "-x64", "font-subset"),
  [join(root, "fonts/lucide.ttf"), join(desktop, lucide, "font/lucide.ttf")], { input: Object.values(icons).map(code).join(" ") });

execFileSync("uv", ["run", "--no-project", "--isolated", "--with", "pillow==12.3.0", "python", join(root, "tool/brand.py"), desktop], { stdio: "inherit" });
write("tool/desktop.json", JSON.stringify({ revision: git("rev-parse", "HEAD"), digest: digest() }, null, 2) + "\n");
