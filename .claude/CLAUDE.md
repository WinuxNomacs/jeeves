# CLAUDE.md (this repo)

Jeeves (`jeeves`, display name Jeeves) is a Claude Code plugin that versions the user's global Claude Code
preferences (`~/.claude/CLAUDE.md`, rules, skills, agents, commands, output styles, and memories as a per-device backup) in a
separate **data repo** (each user's own, a private git repo). This repo is the plugin code only; it holds no
preferences.

## Purpose (the user's, 2026-11-18)

Jeeves exists to improve Claude Code's operational knowledge over time, across many separate sessions and
devices: `/jeeves:update` keeps the global and project CLAUDE.md (and the skills they point to) meaningful
and effective for the current and future models that read and maintain them. Backing up settings is
secondary. Weigh every change against that. What Jeeves writes must only ever improve how Claude works,
never hinder it (2026-11-19): it captures the intent of what the user asks and fits it to the whole ruleset,
or says which rule already covers it, without asking the user to approve wording (a later run may refine it).

## Start of every session here

Check `new.md` and `upcoming-changes.md` (phases) as the global rules describe. The SessionStart hook has
already snapshotted the data repo when the plugin is installed.

**Development happens on the user's Linux machine; the Mac is for macOS-only work** (the user's decision,
2026-12-09): the Mac has the plugin installed as a normal user would, and gets a development setup only when
work needs a real Mac (a macOS-specific test or change GitHub's macOS CI cannot cover). Then, before that work,
walk the user through the README's "Working on Jeeves" there: a clone, the clone listed in
`~/.claude/jeeves/dev-checkouts`, and `claude plugin list` showing `jeeves@inline` from it (the
`settings.json` edit is a global setting: show it and wait for their yes); otherwise edits would not be the
code that runs, and the release check would warn at every session start.

## Layout

- `.claude-plugin/plugin.json` — manifest (`userConfig.data_repo`); `.claude-plugin/marketplace.json` — the repo
  is its own marketplace; its plugin entry is pinned to the last release's tag and commit (a `github` source),
  so installs get only signed releases. `MANIFEST`, `MANIFEST.sig`, `release-key.pub` — the signed release.
- `hooks/hooks.json` — SessionStart → `jeeves-snapshot --hook` and `jeeves-auto --session-start`; PostToolUse
  `Write|Edit` → `jeeves-hook-edit`; Stop → `jeeves-auto --hook-stop`. With `JEEVES_AUTO_CHILD=1` (a
  background run's own session) every hook does nothing.
- `scripts/` — the commands, not on the PATH (moved out of `bin/` in 2.1.0: the user's decision 2026-12-07,
  for security and claude.ai; `scripts/` is the documented convention). Skills run each as
  `"${CLAUDE_PLUGIN_ROOT}/scripts/jeeves-<name>"`, alone in a Bash call, and their `allowed-tools` name that
  path (filled in there too: checked headless 2026-12-07); hooks use the same path. Names keep `jeeves-`.
  `jeeves-snapshot` (`~/.claude` → data repo, commits on its `main`), `jeeves-apply` (data repo → `~/.claude`),
  `jeeves-hook-edit` (snapshots after an edit to `~/.claude/CLAUDE.md`), `jeeves-status` (read-only: what is
  out of sync, with hashes), `jeeves-scan` (secrets in the outgoing commits), `jeeves-risk` (lines in the outgoing commits that could plant instructions or code; `jeeves-apply` holds incoming skills, agents, commands and output styles until accepted), `jeeves-restore` (a host's
  backup → `~/.claude`), `jeeves-init` (new data repo), `jeeves-allow` (whether `settings.json` holds the allow rules for the data repo's `home/`, which setup and
  update offer once per device; remembers a no), `jeeves-check` (read-only facts for setup: tools,
  GitHub sign-in, age, data repo folder), `jeeves-github` (find or create the data repo on GitHub through
  `gh`), `jeeves-cleanup` (folds old history into one root commit and force-pushes with a lease; `--auto`
  runs from the session-start snapshot per `jeeves.conf`; `--all` after encrypting), `jeeves-encrypt`
  (encryption on, unlock, lock, passphrase), `jeeves-crypt` (git's filter, textconv and merge driver for an
  encrypted data repo: git's long-running filter process, `internal/crypt/`), `jeeves-memories`
  (the memories the session review has not reviewed yet, and the shared record `hosts/.memory-review`),
  `jeeves-git` (git commands that only read, in the data repo), `jeeves-commit`, `jeeves-merge`, `jeeves-revert`
  and `jeeves-push` (the data repo's history, changed on the skills' behalf: `internal/version/`; each
  checks what it is given, and the push runs the secrets and risk checks first), `jeeves-update-check` (once a day from the session-start hook: a newer release
  than this one in the marketplace pin on GitHub's `main`, read with curl, gets a one-line notice; not the
  newest tag, which comes before its pin; tests turn it off), `jeeves-auto` (background updates, off by default, per device: the Stop hook starts
  a detached `run` when due; the run gives a headless `claude -p` only a private temp folder, under
  `dontAsk` with no shell, web or MCP tools, then checks its edit, merges, scans and pushes itself; state in
  `~/.claude/jeeves/auto/`; the plan and its failure list are in `upcoming-changes.md`), `jeeves-version` (read-only: the version, the plugin folder and how it is loaded: `internal/about/`), `jeeves-verify` (the plugin's files against its signed `MANIFEST`,
  the release key recorded at setup in `~/.claude/jeeves/allowed_signers`; standalone, sources nothing).
- `skills/` — `update` (`/jeeves:update`: when the user runs it, a review of the session and of every
  device's unreviewed memories: it decides on its own what to save to the global and project CLAUDE.md,
  prunes them, asks only on a conflict with a rule the user set, and reports each change with its revert;
  then sync, or a change to a shared file, then push), `jeeves` (`/jeeves <request>`, the short form: it
  hands the request to `update`; alone, it asks: a rule idea, review and sync, the rules review, or undo;
  named after the plugin, so the bare `/jeeves` reaches it), `review` (`/jeeves:review`: with the user, the
  rules that hold results back, the user's firm ones included; rewords them once the user agrees; reads
  every memory through `jeeves-memories list --all`), `setup`, `restore`,
  `cleanup` (`/jeeves:cleanup`: history cleanup and its `jeeves.conf` settings), `autoupdate`
  (`/jeeves:autoupdate`: background updates on or off; `update`'s "Auto mode" section is what the background
  session follows), `encryption` (`/jeeves:encryption`: by the state, turn
  on, unlock, change the passphrase, lock), `version` (`/jeeves:version`: `jeeves-version`'s three lines; `/jeeves`
  answers a version question the same way). Every skill but `update` is one only the user starts
  (`disable-model-invocation`), and the Skill tool refuses to start such a skill from another: `encryption`'s
  and `restore`'s steps are in a `steps.md` beside them, which they read through `${CLAUDE_SKILL_DIR}` and
  setup through `${CLAUDE_PLUGIN_ROOT}` (filled in in skill text; Read opened files under a `--plugin-dir` plugin without a
  prompt, 2026-11-20, but under an installed plugin's cache folder it asks, or is denied in `claude -p`:
  seen in the upgrade smoke test, 2026-12-07); `/jeeves` tells the user to type `/jeeves:review`. A file read with
  the Read tool gets no substitution, so `${user_config.data_repo}` stays in the skill itself.
  They get the data repo from `${user_config.data_repo}` (substituted into skill text; the Bash tool sees no
  plugin variables), passed once as `jeeves-status --data-repo "..."`, which records it in
  `~/.claude/jeeves/data-repo`; every later command is bare (`jeeves-git` for git), never after a `cd` into
  the data repo or a `JEEVES_DATA=` prefix: an allow rule does not match past either, so each would prompt
  in the default permission mode (tested headless with `claude -p --permission-mode default --allowedTools`).
  Such a `claude -p` session runs the installed plugin's hooks with the real `data_repo` option: never give
  it a scratch `CLAUDE_HOME` or `JEEVES_HOST` (one test did, and its session-start snapshot committed the
  scratch `CLAUDE.md` into the real data repo); point only `PATH` at a worktree's `scripts/`.
- Shared files (`home/`, synced) vs per-device memories (`hosts/<host>/`, backup only): the lists are in
  `internal/lib/tracked.go`, with what is never shared inside a shared folder (dependency and cache folders,
  OS files: `Excluded`; a binary file or one over 1 MiB: `Unshareable`, left out on both sides so it never
  reads as a deletion). Knowledge files only (the user's decision, 2026-11-20): settings and
  keybindings are not backed up; copies a version before 2.0 left in `hosts/<host>/` are kept as they are.
- `scripts/launch.sh` — the launcher every wrapper beside it sources: it finds `dist/jeeves-<os>-<arch>[.exe]`
  and `exec`s it with the command (a signal sent to the caller's PID reaches the program; the lock PID,
  `JEEVES_LOCK_PID`, is the shell's `$$`, which exec keeps and Git Bash's `kill -0` knows); with no build for
  the machine, or one that cannot start, it says where Jeeves runs and exits 1. It starts no process of its
  own (each costs tens of milliseconds in Git Bash).
- `tests/run.sh` — tests; each runs against a scratch `~/.claude`, data repo and bare remote. It holds the
  helpers and the run list, and sources the tests by area (`tests/sync.sh`, `encryption.sh`, `auto.sh`): every
  file stays under the plugin directory's 256 KiB limit (`.claude/skills/release/limits.sh`, run by a test and
  release step 4).
- The Go program (`upcoming-changes.md` "Go port"): `go.mod`, `cmd/jeeves/` (one program, a subcommand per
  `scripts/` wrapper), `internal/lib/` (shared code: finding the data repo, tracked paths, hashes, the sync
  record, copies, locks, age, key stores, passphrase dialogs), `internal/<command>/`, `internal/proc/`
  (starting and stopping supervised processes: the worker, its children, a background run's child in its
  own process group or, on Windows, a kill-on-close job object), `internal/worker/` (the machine's worker:
  `cmd/jeeves` sends the commands that change the data repo or `~/.claude`, `worker.Queued`, through it; a
  child it runs, `JEEVES_IN_WORKER=1`, runs them directly; the tests set `JEEVES_WORKER_IDLE=1`, and
  `JEEVES_NO_WORKER=1` runs a command in the caller). The tests inject copy failures through
  `JEEVES_TEST_COPY_HOOK` (a program run instead of each copy, with `cp -p`'s arguments). `dist/` is
  committed: after any Go change, rebuild it with `bash .claude/skills/release/build-go.sh` (needs the Go
  version `go.mod` names) and commit the builds with the change; `--check` (CI, release step 4) fails when
  `dist/` is not a build of the source. `go test ./...` beside the suite. `jeeves-verify` stays bash (it
  checks the builds). On Windows, Git Bash hands the program Windows-form paths; it converts them back with
  `cygpath` (about 150 ms a call there) only where a path is printed or recorded.
- `SECURITY.md` — how to report a vulnerability (GitHub's private reporting) and what is in scope.
- `docs/plan-history.md` — the plan's early decisions and pre-Go-port phases, moved out of
  `upcoming-changes.md` (2026-12-09) to keep it under 256 KiB; move older sections there again when it nears it.
- `.claude/skills/release/` — the release procedure (a skill for working on the repo, not shipped as one).
- `.claude/skills/upgrade-smoke/` — the upgrade smoke test (`/upgrade-smoke`, only on the user's word): real
  Claude Code sessions on a scratch install through an upgrade, with a guard on the real `~/.claude`.
- This file is `.claude/CLAUDE.md`, for working on the repo; Claude Code loads it here as project context.
  At the root it would be shipped with the plugin to no effect, and `claude plugin validate --strict` fails.

## Working on the plugin

- To develop, load the checkout over the installed copy: `"env": {"CLAUDE_CODE_PLUGIN_DIRS": "<checkout>"}`
  in that device's `~/.claude/settings.json` (or `claude --plugin-dir <checkout>` for one session), and list
  the checkout in `~/.claude/jeeves/dev-checkouts` so `jeeves-verify` leaves it alone. It loads in place:
  `/reload-plugins` picks up edits. Hook scripts are live as soon as a file is saved, so run `bash -n` on a
  changed script before saving it over the working copy, and keep `main` working. Loaded that way the plugin
  gets no plugin options: skills pass the literal `${user_config.data_repo}`, which the scripts ignore in
  favour of the recorded data repo (checked headless, 2026-11-19). Such a session, running a skill step that
  passes it, drops the `--data-repo "${user_config.data_repo}"` argument: the unfilled literal in a Bash
  command trips Claude Code's safety check, which denies the command (2026-11-20). A session that dropped
  only the value ran a bare `--data-repo`, which until 2.0.1 removed the record: this device then went 9
  days without a snapshot (found 2026-12-01); a `--data-repo` that names nothing now counts as none. After first adding the env, start a new
  session: when `/reload-plugins` swapped the installed copy for the inline one, the VS Code panel's command
  menu showed no Jeeves commands, while a fresh session listed them all (2026-11-19).
- Work on a branch, a release branch included, in a `git worktree`, and keep the checkout a development setup
  loads on `main`: every session on that device runs the checkout as it is, so switching its branch changes what
  they run.
- To run a `scripts/` command by hand against scratch folders, `export CLAUDE_HOME=<scratch>/.claude
  JEEVES_DATA=<scratch>/data` (and `JEEVES_HOST=<name>` to act as another host) first; never put `env ...`
  in a variable and run `$VAR cmd`, which zsh (the macOS shell) does not split.
- To check a change to skill text, have an agent follow the skill against scratch folders (those variables
  exported, the worktree's `scripts/` on the PATH) with a made-up session and memories that hit each case; it
  finds unclear passages the tests can't. For text that only directs decisions, an agent that reads the
  skill and applies it to sample requests, running nothing, is quicker and finds the same kind of gaps.
  Some tests grep skill text, so rewording a skill can fail them.
- **Releases follow `.claude/skills/release/SKILL.md`** (`/release`): readiness, the review for bugs,
  interaction breakdowns and secret leaks, the checks, the release branch, CI, the merge, and the tag on the
  user's word.
- After changing a manifest or `hooks.json`: `claude plugin validate --strict .claude-plugin/plugin.json` and
  `claude plugin validate .claude-plugin/marketplace.json`; `claude plugin validate .` checks only the
  marketplace when the folder holds both (2026-11-20).
- The README's "What Jeeves runs, sends and changes" is the plugin's disclosure for the Anthropic directory,
  whose security scan rejects behaviour it does not describe: a change that adds or moves a network call, a
  push, a write outside the data repo, an install or a permission change updates that section on the same
  branch, checked against the code.
- Rehearse an upgrade in a scratch `CLAUDE_CONFIG_DIR`, with `CLAUDE_CODE_PLUGIN_DIRS` unset (inherited from
  the development setup, it loads the checkout as a second `jeeves`, and the install "failed to load", its
  `--config` not applied; seen 2026-11-19): `claude plugin marketplace add WinuxNomacs/jeeves`
  and `claude plugin install jeeves@jeeves --config data_repo=<scratch>` (the published version); after the
  new tag's pin is pushed, `claude plugin marketplace update jeeves` and `claude plugin update jeeves@jeeves`,
  then check `<scratch>/plugins/cache/jeeves/jeeves/<version>/` and run its `scripts/jeeves-verify --trust` and
  `scripts/jeeves-verify` with `CLAUDE_HOME=<scratch>` (Claude Code adds an `.in_use/` folder there; verify skips it). For scripts, also run the last tag's commands
  (a `git worktree` of it) against a scratch data repo, then the new ones on the state it wrote.

## Rules for the code

- Shell code (the launcher, `jeeves-verify`, the tests, the release scripts) is portable bash: macOS bash 3.2, Git Bash, Linux. Run the tests under Windows Git Bash too when a change
  could differ there (from WSL: copy the tree to a `C:` folder and run `bash.exe -lc tests/run.sh`). There the
  suite takes about two hours (CI's Windows job, about 17 minutes); stopping the WSL command leaves the Windows
  processes running, so end them by the PID of their top `bash.exe` (`taskkill /PID <pid> /T /F`). No
  GNU-only flags (no `sed -i`, no `\|` in sed), no `timeout`, no `date -d` or `date -r` (missing or different
  on macOS; format dates with git), no associative arrays, no `set -u`, no `jq`.
  No `mkdir` as a lock: uutils coreutils (Ubuntu 26.04's default) lets two processes create the same folder
  at once; the Go lock (`internal/lib/lock.go`) creates its file exclusively instead.
- When a test's own git command writes files (switch, merge, checkout), give it `-c core.autocrlf=false`, as
  the program's `Repo.Git` does: Git for Windows would write CRLF and the program would see a dirty repo.
- Hooks must never block a session: hook mode always exits 0 and prints only what needs attention.
- Data integrity: check every copy (`lib.CopyFile`, `lib.CopySettled`) and stop with nothing recorded when
  one fails; a sync record (`Repo.SetBase`) holds the hash of what was copied and committed, never of the disk file
  read again later; nothing reaches `~/.claude` from a data repo that is not on a clean `main`.
- The scripts never push, with three exceptions: `jeeves-push`, which the skills run, pushes `main` (never
  forced) after `jeeves-scan` and `jeeves-risk` pass over what it sends; `jeeves-cleanup` force-pushes the data repo's `main`, always
  with a lease (`--force-with-lease=main:<the origin/main it checked>`), after `jeeves-scan`, and puts `main`
  back if the push fails; `jeeves-auto run` (background updates, which the user turned on) pushes the commit
  it checked with `jeeves-scan` and `jeeves-risk` (`<sha>:refs/heads/main`, never forced). Otherwise they contact the remote only for `fetch` + fast-forward in `snapshot`,
  and only the skills (through `jeeves-push`, or the cleanup's lease push) and a background run push.
- Never copy secrets: `.credentials.json`, `~/.claude.json`, transcripts, history.
- Every git command in the data repo runs with no hooks and no fsmonitor (`core.hooksPath=` `Repo.NoHooksDir`,
  a folder that never exists): a hook would see the loaded key. Tests that need a hook (a failing commit or
  push) point `JEEVES_TEST_HOOKS` at it. A check that reads git's output pins what the user's config could
  change (`--no-renames`, `--text`, the diff prefixes; `-z` for names) and fails closed when git fails.
- Encryption: a passphrase never goes through the chat or a command line (a dialog, or `--terminal` in the
  user's own terminal; to age only as `AGE_PASSPHRASE` of that one process); the key goes to stores on
  stdin. Plain text must never reach a commit: the filter is required, a failure stops git, and
  `jeeves-scan` checks what a push sends. age is built in (`filippo.io/age`); the tests' cross-checks with
  the age command line need age 1.3+ on the PATH (skipped
  without it; the workflow installs a pinned age and fails if they are skipped); for Windows, unzip the
  release's Windows archive next to the copied tree and put it on the PATH. Tests inject a failing
  encryption with `JEEVES_TEST_CRYPT_FAIL` (text whose files fail to encrypt; `*` for all). A secrets scan fails while the
  file `JEEVES_TEST_SCAN_FAIL` names exists (a fake `claude` creates it mid-run).
- Tests: `tests/run.sh` (or `tests/run.sh <a word from the test's name>`; check how many ran). To see a new
  check fail on the old code, put back only the file under test (`git show HEAD:<file> > <file>`), never
  `git stash`, which stashes the tests too.

## Pushing and pulling (overrides the global "never push" rule, for this repo only)

The repo is public (`WinuxNomacs/jeeves`) and is the plugin's marketplace. Claude may pull from `origin` and
push branches to it whenever the work needs it, and push `main` after a merge whose full test suite passed,
without asking each time. A push to `main` reaches no install: the marketplace entry is pinned to the last
release's tag and commit, and moves (one commit on `main`, release step 9) only after the user's tag. A
release is a `release/X.Y.Z` branch (version, `CHANGELOG.md`, the signed `MANIFEST`), merged like any other. Still never force-push or rewrite pushed history.
A tag marks a release and starts the test workflow, so Claude tags and pushes a tag only when the user says
so for that release. Tags are annotated:
`git tag -a vX.Y.Z -m "Jeeves X.Y.Z"` (a plain `git tag` fails here with "no tag message").

The only workflow, `.github/workflows/test.yml`, runs on a pushed tag or by hand (Actions tab, or
`gh workflow run tests`), never on a push or pull request; Actions minutes are free on a public repo, but ask
before adding a trigger or a workflow. Never submit the plugin to Anthropic's directory unless the user
directly asks for it.
