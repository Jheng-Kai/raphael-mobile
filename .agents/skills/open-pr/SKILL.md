---
name: open-pr
description: Publish work to this repository - review, commit, bring the branch up to date, push, open the pull request from the template, watch CI, merge and clean up - with every published word kept to "What public text holds". Use for every commit, push, pull request, comment, issue and release note, and whenever a pull request is asked for.
---

# open-pr

A commit message, a pull request, a comment and every added line are written as if anyone could read them: history
stays when a repository changes hands or opens up, and an edited body keeps its earlier versions. The text is right
the first time, and `tool/desktop/publish-check.mjs` checks it before it leaves (see Guards).

## What public text holds

- **English only**, in every message, title, body, comment and note. A word on screen is named by its key
  (`waitingForApproval`) or described in English ("the wait for approval").
- **The product and the change.** The problem as the product's behavior, what changes, why this way, how it was
  verified and what was not. A reader who never saw the conversation behind it understands the change from the text
  alone.
- **Never anything of the conversation a change came from**, quoted, translated or retold: not the words of the people
  it was made for, not who asked, wanted, reported or decided what, not when they did, not that it was done on someone's
  word, and not the instructions an agent was given. Write the problem as behavior instead: "An answered card stays at
  its message."
- **Never anything personal**: the names of someone's members, rooms or contacts; their accounts, plans, balances,
  keys, usage or messages; their machine, phone, folders, files, drives or test builds; screenshots of their data; chat
  transcripts; session notes; links into private trackers or notes.
- **Public credit only.** A public issue is linked (`Fixes #123`, `Refs #123`). A private report gets no credit line.
- **Synthetic examples.** Fixtures, samples and docs use made-up data (`example.com`, `/Users/<name>`), never data
  copied from someone's machine or account.
- **Evidence without identity.** Commands, exits and counts, and the platform ("iOS 26 simulator"), never a user name,
  a home folder or a device name.
- Anything private that was published anyway: edit it out at once and tell a maintainer which revisions now sit in
  the edit history and which commits hold it.

## Commit messages

- Subject: `type(scope): summary`, at most 72 characters, imperative mood, no full stop. Types: `feat`, `fix`, `perf`,
  `refactor`, `docs`, `test`, `chore`, `ci`, `build`. The scope is the area (`conversation`, `pairing`, `cards`,
  `link`, `ios`, `android`). Example: `fix(cards): keep an answered card at its message`.
- Body, after a blank line, wrapped at 72: the problem, what the change does and why it is better than the
  alternatives; numbers for performance. Rule IDs (`R-MOBILE-02`) and trailers (`Fixes #123`) at the end.
- No CI skip marker, no emoji, no `@` mentions, no AI attribution or co-author trailers.
- One logical change per commit and per pull request: no fix mixed with a refactor or a feature.

## Steps

1. **Branch.** Work on a task branch in its own worktree (`.worktrees/<name>`), cut from `origin/main`; never commit on
   `main`.
2. **Review what is staged.** Stage by path, never `git add -A`. Read `git diff --cached` in full: no secret, no
   personal data, no file that is not this change's.
3. **Commit** with a message by the rules above; the `commit-msg` hook checks it.
4. **Bring the branch up to date**: `git fetch origin`, then `git merge origin/main`; resolve conflicts on the branch
   and rerun the checks. Never rebase or force-push a pushed branch.
5. **Verify**: `node tool/verify.mjs`, and what the table in AGENTS.md adds.
6. **Push**: `git push -u origin <branch>`; the `pre-push` hook checks every commit message and added line.
7. **Open the pull request.** Write the body from `.github/pull_request_template.md` into a file outside the
   repository, run `node tool/desktop/publish-check.mjs --text <file>`, then
   `gh pr create --base main --title "<title>" --body-file <file>`. Check the stored title with
   `gh pr view <number> --json title --jq .title`: inside double quotes a shell drops `$name`, backticks and `"`.
8. **CI.** Record the head: `gh pr view <number> --json headRefOid --jq .headRefOid`. The iPhone build runs only by
   hand, because its minutes are scarce: `gh workflow run ci.yml --ref <branch> -f ios=true`, or
   `node tool/verify.mjs ios` on a Mac. A red check is read with `gh run view <run id> --log-failed`, fixed on the
   branch, pushed, and watched again.
9. **Merge** only when every check is green on the recorded head:
   `gh pr merge <number> --merge --match-head-commit <head>`.
10. **Clean up** from the main checkout: `git worktree remove .worktrees/<name>`, `git branch -D <branch>` and
    `git pull --ff-only`.

A change that needs the computer's half lands there first. Then `node tool/sync.mjs <desktop checkout>` brings the new
link, contract and words here.

## Guards

All of them run `tool/desktop/publish-check.mjs`. It is written and tested in the desktop repository.

- **Git hooks**, for every agent and every person: `.githooks/commit-msg` checks a message, `.githooks/pre-push` checks
  the branch. Turn them on once per clone: `git config core.hooksPath .githooks`.
- **Claude Code**: `tool/desktop/publish-gate.mjs` as a `PreToolUse` hook on the shell tools refuses a `gh` command, a
  `git commit` or a `git push` whose text breaks the rules. Wire it in `.claude/settings.local.json`
  (`"matcher": "Bash|PowerShell"`, `node tool/desktop/publish-gate.mjs` from the project folder).
- **CI**: `.github/workflows/publish.yml` checks the pull request's title and body when it is opened or edited, and the
  branch's commit messages and added lines. `node tool/verify.mjs` reads the whole tree.

A rule that keeps refusing honest product text is fixed in the checker with a test, never skipped with `--no-verify`.
