---
name: upgrade-smoke
description: Smoke-test a Jeeves upgrade with real Claude Code sessions on a scratch install, from the published release to a candidate (pushed release branch). Only on the user's word; uses plan usage.
disable-model-invocation: true
---

# Upgrade smoke test

Real Claude Code sessions on a scratch install, through the upgrade installs will get: the published
release, state written by it, then the candidate through the marketplace, as release step 9 pins it.
`rehearse.sh` (release step 5) stays: it drives the commands with no Claude Code. Run this only when the
user asks (their decision, 2026-12-07); it uses their plan usage. The proving run on 2.0.2 to 2.0.3
(2026-12-07): 19 headless sessions, 2.7 million tokens (mostly cache reads), plus each background run about
124,000; each session's tokens are printed, add them up in the report.

Everything runs through `smoke.sh <dir> <command>` beside this file. `<dir>` is a new folder (the session's
scratchpad works); the steps below write it as `$S`, with `SM=.claude/skills/upgrade-smoke/smoke.sh`.

## Isolation

Each claude and Jeeves command runs under `env -i` with a scratch `HOME` and `CLAUDE_CONFIG_DIR` per device
(`a`, `b`), `JEEVES_HOST=smoke-a|b`, a file key store in the scratch home and a scratch passphrase program.
Nothing of the calling session reaches it (its `CLAUDE_CODE_PLUGIN_DIRS`, which would load this checkout,
its messaging socket), and the real plugins are not loaded, so the repo's rule against a scratch
`CLAUDE_HOME` or `JEEVES_HOST` for a headless session (which guards the real installed plugin's hooks) is
met by construction. Jeeves takes the Claude folder from `CLAUDE_CONFIG_DIR` and keeps its worker queue
there, so the scratch devices have their own workers.

The guard checks it: `init` records the real Jeeves state, and `$SM $S guard` compares; run it after every
step. A guard failure (exit 9) stops everything: report it, touch nothing more.

## Steps

1. **Scratch devices** at the published release's pin (the merge commit that pinned it, e.g. `e3c1979` for
   2.0.2), with the Claude Code the user runs (in VS Code:
   `~/.vscode-server/extensions/anthropic.claude-code-<version>-linux-x64/resources/native-binary/claude`):

   ```bash
   $SM $S init <pin commit> <claude binary>
   $SM $S install a && $SM $S install b && $SM $S guard
   ```

2. **Sign-in:** print `$SM $S login-cmd`'s first line (device a; b runs commands only) for the user to run
   in their own terminal (the VS Code terminal works), then `/login` (it prints a URL to open, since `env -i`
   clears the browser settings) and `/exit`. Never handle the credentials. Then `$SM $S signed-in a`.

3. **State from the old release:** `$SM $S state` (encrypted data repo unlocked on both devices, an incoming
   skill from b held on a, background updates left off: the interval counts per session, so each new headless
   session would start a run); then one background run, which `auto-once` turns on for, starts through a
   short session's Stop hook, waits for, and turns off again: `$SM $S auto-once old-auto`. Repeat it on the candidate (`new-auto`) in step 7.

4. **Baselines on the old release,** one per skill a user starts, each named `old-<skill>`:
   `$SM $S run a old-update 40 "/jeeves:update <a rule to add>"`, and likewise `/jeeves:autoupdate`,
   `/jeeves:cleanup --dry-run 30`, `/jeeves:review`, `/jeeves`, `/jeeves:encryption`, `/jeeves:setup`,
   `/jeeves:restore` (a skill that stops at a question has done its part). Then open a session that stays
   open through the update and give it one skill: `$SM $S open a held`, `$SM $S say held "/jeeves:update"`.

5. **The upgrade:** push the candidate branch, then pin and update device a only (b stays on the old
   release: mixed devices):

   ```bash
   $SM $S pin <release branch> <its commit sha>
   $SM $S update a && $SM $S check a [--no-bin]
   ```

   `--no-bin` once the commands have left `bin/`. `check` runs a snapshot first, then covers: `jeeves-verify` passes on the cache
   folder, the builds are executable, git's filter in the encrypted data repo runs the new version's
   `jeeves-crypt` (rewritten by the first command), `git log -p` runs.

   A second candidate commit with the same version (a fix after this step) is not fetched: Claude Code
   reuses its cached `<version>` folder, and `jeeves-verify` passes on the old files. Pin the old release,
   `update a`, delete `home-a/.claude/plugins/cache/jeeves/jeeves/<version>/`, then pin the new commit and
   `update a` (seen 2026-12-08).

6. **Under the open session:** `$SM $S say held "/jeeves:update"` again, then `$SM $S close held`: the old
   session keeps working (Claude Code keeps the old cache folder while it is in use).

7. **New sessions on the candidate:** the same runs as step 4, named `new-<skill>`; for each,
   `$SM $S compare old-<skill> new-<skill>`. Judge the output:
   - **A new denial of a Jeeves command run alone** (`<cmd>/jeeves-...` with its arguments): the
     candidate's allow rules do not match. A release blocker.
   - A new denial of a command the session chained itself (`...; ...`, `&&`) or of a Read outside the
     project: the model's choice varies between runs; run the pair once more before calling it.
   - A denial both versions share is not this release's; record it in `upcoming-changes.md` if new.
   - "gone" lines: denials the candidate no longer has.

   Also check, from the scratch files: the session-start hook committed (`$SM $S J a jeeves-git log -3`),
   the edit hook snapshotted after an edit to the scratch `CLAUDE.md`, a background run ended (`jeeves-auto
   status`).

8. **Mixed devices:** `$SM $S J b jeeves-snapshot` on the old release reads what the candidate pushed, and
   `$SM $S J a jeeves-snapshot` the reverse.

9. **Rollback:** `$SM $S pin <old tag> <its commit sha>`, `$SM $S update a` (`claude plugin update` goes
   back down, seen 2026-12-07), then `$SM $S check a` and one `run` of `/jeeves:update`.

10. **This device's dev setup** (after the candidate is merged; read only): a fresh `claude -p` in this
    checkout with the inline load lists the Jeeves commands and runs `/jeeves` to its first question with
    no denial.

11. **Windows:** give the user the commands for their live check (a fresh session, `/jeeves:update`, the
    denials it shows), and ask for the result.

12. **Cleanup,** also after a failure: `$SM $S cleanup` stops the scratch sessions, workers and background
    runs (each by its PID, after checking its environment names the scratch config), runs the guard, and
    removes `$S` (the scratch sign-in with it).

## Report

Per step: passed or the failure with its output; the compare results; the new denials judged; the tokens
the sessions used (sum of the printed figures); the manual items left (Windows). Record findings that
need a change in `upcoming-changes.md`.
