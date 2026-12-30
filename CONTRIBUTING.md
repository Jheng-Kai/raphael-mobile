# Contributing to Raphael for phones

Bug reports, fixes and better translations are welcome. For a new feature or a change in how something works, open an
issue first, so the design is agreed before the code is written.

A vulnerability is reported privately, as [SECURITY.md](SECURITY.md) describes, never in an issue or a pull request.

## Reporting a bug

Say what happened and what you expected, the fewest steps that trigger it, the phone and its system version, and the
version of Raphael on your computer. Leave out keys, passwords and private messages.

A problem that also happens in the desktop app belongs in the
[desktop repository](https://github.com/Jheng-Kai/Raphael/issues). So does a change to the link between phone and
computer, the slimes, the icons and the shared words, which are written there and copied here.

## Sending a change

1. Set up the project as in [Build it](README.md#build-it).
2. Read [AGENTS.md](AGENTS.md): how the code and the words are written, and which checks a change calls for.
3. Run `node tool/verify.mjs`.
4. Open a pull request with one logical change, and fill in the template. The title follows
   `type(scope): summary`, for example `fix(cards): keep an answered card at its message`.

A pull request merges only when CI is green on its exact commit.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
