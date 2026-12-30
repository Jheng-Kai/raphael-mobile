import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { join, resolve } from "node:path";

export const root = resolve(import.meta.dirname, "..");
export const read = path => readFileSync(join(root, path), "utf8");
export const json = path => JSON.parse(read(path));
export const tracked = () => execFileSync("git", ["ls-files", "-z", "--cached", "--others", "--exclude-standard"], { cwd: root, encoding: "utf8", maxBuffer: 1 << 28 })
  .split("\0").filter(Boolean).sort();

export const arbs = () => tracked().filter(path => /^lib\/l10n\/app_\w+\.arb$/.test(path));
const native = /^(?:android\/app\/src\/main\/res\/(?:mipmap|drawable|values)[\w-]*\/(?:ic_|launch)[\w.]+|ios\/Runner\/Assets\.xcassets\/.+)$/;
export const copied = path => /^(?:rust\/link|tool\/desktop|assets|fonts)\//.test(path) || path === "lib/app/lucide.dart" || native.test(path);

export function digest() {
  const names = Object.keys(json("tool/words.json"));
  const hash = createHash("sha256");
  for (const path of tracked().filter(copied)) hash.update(path + "\0").update(readFileSync(join(root, path)));
  for (const path of arbs()) {
    const words = json(path);
    hash.update(path + "\0" + JSON.stringify(names.map(name => words[name])));
  }
  return hash.digest("hex");
}
