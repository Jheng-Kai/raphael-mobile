import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { compileFunction } from "node:vm";
import ts from "typescript-6";

export async function artwork(desktop) {
  const main = join(desktop, "app/src/main");
  const text = path => readFileSync(path, "utf8").replaceAll("\r\n", "\n");
  const source = name => text(join(main, name));
  const { motionSource } = await import(pathToFileURL(join(desktop, "app/scripts/slime-cels.mjs")));

  function values(file, names, inputs = {}) {
    const code = source(file + ".ts").replace(/^import .*;\n/gm, "");
    const { outputText } = ts.transpileModule(code + "\nexport { " + names + " };", {
      compilerOptions: { target: ts.ScriptTarget.ESNext, module: ts.ModuleKind.CommonJS },
    });
    const result = {};
    compileFunction(outputText, ["exports", ...Object.keys(inputs)])(result, ...Object.values(inputs));
    return result;
  }

  function slimes() {
    const { CHARACTERS, COLORS, BODY, DEFAULT_COLORS, OLD_COLORS, FACE_SCALE, RAPHAEL_COLOR } =
      values("slime", "CHARACTERS, COLORS, BODY, DEFAULT_COLORS, OLD_COLORS, FACE_SCALE");
    const { ownerBubble, accentPair } = values("owner-bubble", "accentPair");
    const colors = color => ({ color, bubble: ownerBubble(color), accent: accentPair(color) });
    const { STARTERS, starterTemplate } = values("member-templates", "STARTERS", { t: key => key });
    const suggestions = STARTERS.map(([, face], index) => {
      const { name, role, instructions } = starterTemplate(index);
      return { name, role, instructions, avatar: "slime:" + face };
    });
    const { LEGACY_SLIME_IDS } = values("slime-ids", "");
    const { EYES } = values("slime-eyes", "");
    const { BLINK, BLINK_MS } = values("slime-blink", "BLINK, BLINK_MS");
    const css = source("slime.css");
    const { frames, LOOPS } = values("slime-motion", "frames", { source: motionSource(css) });
    const viewBox = source("slime.ts").match(/<svg class="slime" viewBox="([^"]+)"/)[1];
    const svg = content => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${viewBox}">${content}</svg>`;
    function clean(markup, color) {
      const skip = [];
      return markup.replaceAll("var(--slime-color)", color).replace(/<\/?g\b[^>]*>/g, tag => {
        if (tag.startsWith("</")) return skip.pop() ? "" : tag;
        skip.push(tag.includes('class="slime-'));
        return skip.at(-1) ? "" : tag;
      });
    }
    const faces = {};
    for (const [id, { color, back = "", marks = "", masked }] of Object.entries(CHARACTERS)) {
      let eyes;
      const front = marks.replace(/<g class="slime-own-eyes">(.*?)<\/g>/, (_, paths) => {
        const transform = marks.match(/^<g transform="([^"]+)">/)?.[1];
        eyes = svg(transform ? `<g transform="${transform}">${paths}</g>` : paths);
        return "";
      });
      if (!!masked !== !!eyes) throw new Error("Missing mask for " + id);
      faces["slime:" + id] = { ...colors(color), back: clean(back, color), front: clean(front, color), eyes };
    }
    for (const [id, color] of Object.entries(COLORS)) faces["slime:color:" + id] = colors(color);
    const widths = css.split("@supports")[0].split("\n").filter(line => line.includes("--eye-w:"));
    const eyes = Object.fromEntries(Object.entries(EYES).map(([state, { path, middle, reach }]) => {
      const width = (widths.find(line => line.includes(`[data-eyes="${state}"]`)) ?? widths[0]).match(/--eye-w: ([\d.]+)/)[1];
      return [state, { middle, reach, svg: svg(`<path transform="${FACE_SCALE}" d="${path}" fill="none" stroke="#fff" stroke-width="${width}" stroke-linecap="round"/>`) }];
    }));
    const aliases = Object.fromEntries([...LEGACY_SLIME_IDS].map(([id, name]) => ["slime:" + id, "slime:" + name]));
    for (const [id, name] of Object.entries(OLD_COLORS)) aliases["slime:" + id] = "slime:color:" + name;
    return {
      suggestions, viewBox, body: BODY, faces, aliases, defaults: DEFAULT_COLORS.map(id => "slime:color:" + id),
      raphael: { image: "assets/raphael.png", ...colors(RAPHAEL_COLOR) }, eyes,
      blink: { ms: BLINK_MS, frames: BLINK.map(({ offset, scale }) => ({ at: offset, scale: scale.split(" ").map(Number) })) },
      working: { ms: LOOPS.working.body * 1000, frames: frames.get("slime-working-body") },
      hop: { ms: Number(css.match(/animation: slime-done-body ([.\d]+)s/)[1]) * 1000, frames: frames.get("slime-done-body") },
    };
  }

  function providers() {
    const { CLIS } = values("cli-list", "");
    const { MARKS, MAKERS } = values("provider-marks", "MARKS, MAKERS");
    const aliases = { ...MAKERS, ...MARKS };
    for (const cli of CLIS) aliases["cli:" + cli.id] = MARKS[cli.mark] ?? cli.mark;
    const presets = text(join(desktop, "core/src/raphael_core/brain/providers/presets.py"));
    const keys = [...presets.matchAll(/^    (?:preset)?\("([\w-]+)",/gm)].map(m => aliases[m[1]] ?? m[1]);
    const mono = source("service-icons.ts").split("\n");
    const images = {};
    for (const id of new Set([...keys, ...Object.values(aliases)])) {
      for (const suffix of ["", ".dark"]) {
        const file = join(main, "service-logos", id + suffix);
        if (existsSync(file + ".svg")) images[id + suffix] = text(file + ".svg");
        else if (existsSync(file + ".png")) images[id + suffix] = readFileSync(file + ".png").toString("base64");
      }
      const icon = !images[id] && mono.find(line => line.trimStart().startsWith(id + ": { title:"))?.match(/path: "([^"]+)"/);
      if (icon) images[id] = `<svg viewBox="0 0 24 24"><path fill="currentColor" d="${icon[1]}"/></svg>`;
    }
    return { aliases, images };
  }

  const emoji = join(desktop, "app/node_modules/emojibase-data");
  function reactions() {
    const { sectionsOf } = values("emoji-data", "");
    const dictionary = (locale, file) => JSON.parse(text(join(emoji, locale, file + ".json")));
    const locales = [...source("emoji-data.ts").matchAll(/^  "?([\w-]+)"?: .*?emojibase-data\/(.*?)\/compact\.json/gm)];
    return Object.fromEntries(locales.map(([, locale, folder]) => [locale,
      sectionsOf(dictionary(folder, "compact"), dictionary(folder, "messages")).map(group =>
        [group.name, group.emoji.map(({ char, name }) => [char, name])]),
    ]));
  }

  const portrait = source("brand.ts").match(/src="(\/brand\/[^"]+\.png)"/)[1];
  return {
    "assets/slimes.json": JSON.stringify(slimes()) + "\n",
    "assets/providers.json": JSON.stringify(providers()) + "\n",
    "assets/reactions.json": JSON.stringify(reactions()) + "\n",
    "assets/raphael.png": readFileSync(join(desktop, "app/public", portrait)),
    "assets/licenses/emojibase-data.txt": text(join(emoji, "LICENSE")),
  };
}
