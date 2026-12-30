# Working in Raphael for phones

The phone app is a thin client of the owner's own computer. The computer's half and the protocol live in the
[desktop repository](https://github.com/Jheng-Kai/Raphael).

- Use English for code and everything published. The words on screen and the translated READMEs (`README.zh-TW.md`,
  `README.zh-CN.md`) are in their own language, and a change to `README.md` changes both translations in the same
  pull request.
- Code carries no comments and no docstrings, only tool directives and license notices: names, tests and the
  product rules say what it does. A known limit is named in the pull request.
- Write as if this repository were public. Commit messages, pull requests and every added line describe the product
  and the change only, never the conversation a change came from or anyone's machine, accounts or data. Follow
  [open-pr](.agents/skills/open-pr/SKILL.md) for every commit, push and pull request.
- Never edit what comes from the desktop: `rust/link/`, `tool/desktop/`, `assets/`, `fonts/`, `lib/app/lucide.dart`,
  the launcher pictures and the shared words. Change it there, merge it, then run `node tool/sync.mjs <desktop checkout>`.
- Words only the phone has are written in `lib/l10n/*.arb`, in all fifteen languages at once.
- The bindings in `lib/src/rust/` and `rust/src/frb_generated.rs` are generated and never edited by hand.
- Put deterministic steps in `tool/`. A failure seen twice becomes a rule test.
- Preserve unrelated work and formatting. Report incomplete checks plainly.

## Check a change

`node tool/verify.mjs` is the one check, here and in CI: the rule tests, the published text, analysis, the unit and
widget tests, and Rust formatting and lints. Add only what the change calls for:

| The change touches | Also run |
| --- | --- |
| Android code, resources or Gradle | `node tool/verify.mjs android` |
| iOS code, resources, a native package, the link or its bindings | `node tool/verify.mjs ios` on a Mac, or CI by hand with its `ios` box ticked |
| What a person sees or touches | a test build on a phone, checked by a maintainer |

A passing build or test suite alone never proves what a person sees. A pull request says which checks ran with their
exits and what was not run. It merges only on CI green on its exact commit.

Follow the [product rules](.agents/product/RULES.md) and the [architecture](.agents/product/ARCHITECTURE.md), and keep
the [feature map](.agents/skills/verify-phone/SKILL.md) current when behavior or navigation changes.
