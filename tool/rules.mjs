import { arbs, json, read, tracked } from "./desktop.mjs";
import { languageOf, segments } from "./desktop/strip-comments.mjs";

export const generated = path => path === "ios/Runner.xcodeproj/project.pbxproj" || path === "rust/src/frb_generated.rs" || path.startsWith("lib/src/rust/");
export const sources = () => tracked().filter(path => languageOf(path) && !generated(path));

const display = /(?:\b(?:Text|SelectableText|TextSpan|Text\.rich|TextField|Button|setText|setTitle)\s*\(|\b(?:text|title|label|labelText|hintText|errorText|helperText|placeholder|tooltip|message|semanticLabel|semanticsLabel|barrierLabel|hint|counterText|cancelText|confirmText|contentDescription|accessibilityLabel)\s*[:=])\s*$/;
const tokens = "lib/app/theme.dart";

export function screenIssues(path, text) {
  const issues = [];
  let code = "";
  const issue = (index, rule) => issues.push(path + ":" + text.slice(0, index).split("\n").length + " " + rule);
  for (const { kind, start, end } of segments(languageOf(path), text)) {
    const part = text.slice(start, end);
    if (kind === "code") { code += part; continue; }
    const prefix = code.replace(/\br$/, "");
    const words = part.replace(/\$\{[^}]*\}|\$\w+|\\[nrt]/g, "");
    const queueName = path.endsWith(".swift") && /\bDispatchQueue\s*\(\s*label:\s*$/.test(prefix);
    if (kind === "string" && !queueName && /[\p{L}\p{N}]/u.test(words) &&
        (display.test(prefix) || (/[?:+]\s*$/.test(prefix) && display.test(prefix.replace(/[^()]*[?:+]\s*$/, ""))))) {
      issue(start, "literal");
    }
    code += part.replace(/[^\n]/g, " ");
  }
  const find = (rule, pattern) => { for (const match of code.matchAll(pattern)) issue(match.index, rule); };
  if (path.endsWith(".dart") && path !== tokens) {
    find("token", /\b(?:Color(?:\.from\w+)?\s*\(\s*(?:0x|\d)|(?:Cupertino)?Colors\.(?!transparent\b)\w+|fontSize\s*:\s*\d|(?:BorderRadius|Radius)\.circular\s*\(\s*\d)/g);
  }
  find("accessibility", /\b(?:textScaler\s*:\s*TextScaler\.noScaling|MaterialTapTargetSize\.shrinkWrap|MediaQuery\.withNoTextScaling)\b/g);
  find("icon", /\bIcons\.(?!(?:circle|favorite|navigation_rounded|stop_rounded|stop_circle_rounded)\b)\w+/g);
  return issues;
}

const slots = text => [...new Set([...text.matchAll(/\{(\w+)\}/g)].map(match => match[1]))].sort().join();

export function wordIssues() {
  const issues = [];
  const files = Object.fromEntries(arbs().map(path => [json(path)["@@locale"], json(path)]));
  const names = Object.keys(files.en).filter(name => !name.startsWith("@"));
  for (const [locale, words] of Object.entries(files)) {
    const own = Object.keys(words).filter(name => !name.startsWith("@"));
    for (const name of new Set([...names, ...own])) {
      if (!words[name]?.trim() || !files.en[name]) issues.push(locale + " " + name + " is missing");
      else if (slots(words[name]) !== slots(files.en[name])) issues.push(locale + " " + name + " has other placeholders");
    }
  }
  for (const [base, region] of [["zh", "zh_TW"], ["pt", "pt_BR"]]) {
    for (const name of names) if (files[base][name] !== files[region][name]) issues.push(base + " " + name + " differs from " + region);
  }
  return issues;
}

export function unused() {
  const code = tracked().filter(path => /^lib\/.*\.dart$/.test(path) && !generated(path)).map(read).join("\n");
  const names = Object.keys(json("lib/l10n/app_en.arb")).filter(name => !name.startsWith("@"));
  const assets = tracked().filter(path => path.startsWith("assets/"));
  const artwork = read("assets/slimes.json");
  return [
    ...names.filter(name => !new RegExp(`\\b${name}\\b`).test(code)),
    ...Object.keys(json("tool/icons.json")).filter(name => !new RegExp(`\\bLucide\\.${name}\\b`).test(code)),
    ...assets.filter(path => !code.includes(path) && !artwork.includes(path)),
  ];
}
