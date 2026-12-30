import { spawnSync } from "node:child_process";
import { root } from "./desktop.mjs";

const published = spawnSync("git", ["rev-parse", "--verify", "--quiet", "origin/main"], { cwd: root }).status === 0;
const suites = {
  checks: [
    "node --test tool/rules.test.mjs",
    "node tool/desktop/publish-check.mjs --tree",
    ...(published ? ["node tool/desktop/publish-check.mjs --range origin/main"] : []),
    "flutter analyze --fatal-infos --fatal-warnings --no-pub",
    "flutter test --no-pub",
    "cargo fmt --manifest-path rust/Cargo.toml -- --check",
    "cargo clippy --manifest-path rust/Cargo.toml --locked --all-targets -- -D warnings",
  ],
  android: ["flutter build apk --debug --no-pub"],
  ios: ["python3 integration_test/run.py", "flutter build ios --release --no-codesign --no-pub"],
};
const run = command => {
  console.log("\n> " + command);
  return spawnSync(command, { cwd: root, shell: true, stdio: "inherit" }).status === 0;
};

const suite = suites[process.argv[2] ?? "checks"];
if (!suite) throw new Error("Choose one of: " + Object.keys(suites).join(", "));
const setup = ["flutter pub get --enforce-lockfile", "flutter gen-l10n"];
const failed = setup.every(run) ? suite.filter(command => !run(command)) : setup;
console.log("\n" + (failed.length ? "Failed:\n" + failed.join("\n") : "All checks passed"));
process.exitCode = failed.length ? 1 : 0;
