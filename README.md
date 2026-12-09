# Jeeves

**Your Claude Code, a little wiser with every session.**

Install (then start a new session and run `/jeeves:setup`; details under [Install](#install)):

```sh
claude plugin marketplace add WinuxNomacs/jeeves
claude plugin install jeeves@jeeves
```

Upgrade to the latest release:

```sh
claude plugin marketplace update jeeves
claude plugin update jeeves@jeeves
```

![Jeeves, a smiling elderly butler with a monocle, white bow tie and dark tailcoat](docs/images/jeeves-butler.jpg)

> **Just work as usual.** Now and then, run `/jeeves:update` (or `/jeeves`): Jeeves reviews the session and
> the memories Claude saved in your projects, keeps what is worth learning, and writes it into your
> `CLAUDE.md`. From the next session on, on every device, Claude Code works with what it learned, and it
> keeps getting better.

A Claude Code plugin that turns what your sessions learn into lasting operational knowledge. `/jeeves:update`
reviews the session, and the memories Claude saved on any of your devices, for corrections, lessons and
setups worth keeping, and writes them as rules into your global or project `CLAUDE.md` on its own judgement,
revised in place and pruned of what no longer helps, so the file stays short and useful to the models that
read and maintain it. Every change is reported and can be undone with one revert. Everything lives in a git repo of
your own (the **data repo**), on Linux, macOS and Windows:

- **Shared** by all your devices and kept in sync: `~/.claude/CLAUDE.md`, `rules/` (rule files Claude Code
  loads with it, some only for matching files), `agents/`, `commands/`, `skills/`, `output-styles/`
  (not `skills/synced/`, which claude.ai manages, nor the `.trash/` folders where Claude Code puts what it
  removed). Copies under `home/` in the data repo, with their full history. Inside those folders,
  dependency, cache and build folders and the OS's own files (`node_modules/`, `.venv/`, `venv/`,
  `__pycache__/`, `.DS_Store` and the like) are not shared, nor is a binary file or one over 1 MiB (the risk
  check cannot read it, and every device would install it): `/jeeves:update` names each one it leaves out.
- **Backed up per device**, never synced: each project's memories, under `hosts/<host>/`, which you can
  restore onto a new machine with `/jeeves:restore`. Jeeves keeps knowledge files only: `settings.json` and
  `keybindings.json` are not backed up (copies an older version made stay in the data repo until you
  delete them).
- **Encrypted** if you want: with a passphrase, GitHub holds only encrypted copies, while the files on your
  devices stay plain. Each device asks for the passphrase once.

**What Jeeves reads, and for whom.** Jeeves works for you alone. It reviews a session only when you ask
(`/jeeves:update`, `/jeeves`) or, if you turn them on, in a background update; its hooks back up your files
at each session start and after an edit to the global `CLAUDE.md`, without asking. It reads the session it
runs in, your global and project `CLAUDE.md` and rule files, your agents, commands, skills and output styles,
and the memory files Claude Code saved on each of your devices. It never copies transcripts or history into
the data repo; a background update reads the session's transcript to make a short extract, which it gives
to Claude and deletes when the run ends. What it learns becomes rules in your own `CLAUDE.md`, rule files and
skills (or, now and then, a memory), kept in a private git repo you own. Nothing goes to the plugin's author
or to any service of the author's (the daily release check reads a file from this plugin's public GitHub
repo, anonymously): see [Privacy](#privacy).

Anthropic's `claude-md-management` plugin adds what one session taught to a project's `CLAUDE.md`, a line at
a time with your approval, and audits it against the code. Jeeves works across sessions, devices and every
device's memories, on the global and project files, rule files and skills: it curates them, keeps their
history, and keeps them the same on all your devices. It also catches a project `CLAUDE.md` naming files,
scripts or build targets the repo no longer has, though it does not write one from the code (Claude Code's
`/init` does that).

The live files stay in `~/.claude` (or in `CLAUDE_CONFIG_DIR` when you have moved Claude Code's folder). This plugin brings the scripts that move the copies, and hooks that run
them for you:

| Hook | When | What it runs |
|---|---|---|
| SessionStart | every session start | `jeeves-snapshot --hook`: once a day, says when a newer Jeeves release is out; pulls the data repo, records what changed in `~/.claude`, backs up this device, commits on `main`; then the automatic history cleanup, if it is turned on and due |
| PostToolUse (`Write\|Edit`) | right after Claude edits `~/.claude/CLAUDE.md` | `jeeves-snapshot --hook --no-pull`, reported as a system message when something needs attention |
| SessionStart | every session start | `jeeves-auto --session-start`: what background updates changed or left for you, and, while you have not decided, a one-line mention of `/jeeves:autoupdate` at the next session start only (once per device) |
| Stop | each time Claude finishes a reply | `jeeves-auto --hook-stop`: only with background updates on, starts one in the background when it is due; otherwise ends at once |

In hook mode the scripts print only when something needs attention (a conflict, newer files to install, a
shared file deleted for every device, a problem), never a routine commit, and they never block a session:
every call to GitHub stops after 30 seconds.

## Examples

| Type this | What happens |
|---|---|
| `/jeeves:setup` | First run on a device: finds or creates your private data repo on GitHub, offers to encrypt a new one, restores another device's memories if you want, runs the first sync and push, and offers permission rules that protect the plugin and let sessions read your shared files. |
| `/jeeves always run the tests before committing` | Fits the request to your rules: revises the rule that covers it, or adds one where Claude reads it best (the global or project `CLAUDE.md`, a rule file, a skill, or a memory), or names the rule that already says it. Global changes reach every device. It also reviews the session. The reply says where each change went and how to undo it. |
| `/jeeves:update`, at the end of a working session | Reviews the session and up to 25 unreviewed memories from any device, saves what is worth keeping, prunes what no longer helps, and reports each change with its revert; then syncs and pushes the data repo (a project's `CLAUDE.md` changes are committed in that project, never pushed). |
| `/jeeves why do you keep procedures in skills?` | Explains how Jeeves organizes your knowledge, with links to Claude Code's docs; changes nothing. |
| `/jeeves:restore`, on a new machine | Brings back another device's project memories, for the projects that exist here. |

## Skills

Every `/jeeves:` command answers as Jeeves, a wise and gently whimsical Gilded Age butler (in the prose
only: commands, code and files stay plain), gives anything you would paste elsewhere as a copy block, and
offers choices as clickable options.

| Skill | Started by | What it does |
|---|---|---|
| `/jeeves:setup [url]` | you, after installing | Walks you through setting up this machine in five steps: checks git and your GitHub sign-in (offers to install the GitHub CLI), finds your data repo on GitHub or creates a private one (offering to encrypt it), unlocks an encrypted one, offers to restore another device's backup, then runs the first sync and backup. |
| `/jeeves:update [change]` | you, or Claude | Syncs the shared files and pushes; with a change, makes it. See below. |
| `/jeeves [change]` | you | The short form of `/jeeves:update`: `/jeeves always answer in British English`. Alone, it asks what to do: discuss a rule idea, review and sync, review your rules, or undo a recent change. |
| `/jeeves:review [concern]` | you | Goes over your rules with you, your own firm rules included, for any that hold back the results you want; talks through what you meant and rewrites them once you agree. See below. |
| `/jeeves:cleanup <days>` | you | Removes history older than that many days (1 or more), keeping every file, after a fresh backup and your confirmation; `/jeeves:cleanup auto <every> [<keep>]` or `off` sets the automatic cleanup. See below. |
| `/jeeves:encryption [passphrase \| lock]` | you | Goes by the state: turns on encryption with a passphrase (and removes the plain history from GitHub), unlocks this device once with the passphrase (the key then stays in its credential store), or, on an unlocked device, changes the passphrase or locks the device (removes the key). See below. |
| `/jeeves:autoupdate [on \| off]` | you | Turns background updates on or off on this device (off until you decide; the next session start after install or upgrade mentions it once, never again). See below. |
| `/jeeves:version` | you | Says which version of Jeeves this session runs, the folder it runs from, and whether that is the marketplace install or a development checkout. `/jeeves` answers a question about the version the same way. |
| `/jeeves:restore <host>` | you | Copies a device's backed-up memories onto this machine, for the projects that exist here. Replaced files are saved first. |

### The `update` skill

`/jeeves:update` syncs and pushes; `/jeeves:update <change>` (for example
`/jeeves:update always answer in British English`) makes a preference change; `/jeeves <change>` is the
same, shorter. Say what you want in any
words: Claude works out the intent and fits it into the rules as a whole, revising the rule it repeats or
contradicts rather than adding another; if the rules already cover it, Claude says which one and changes
nothing. Claude also starts it by
itself when you ask to change a global preference, or when a snapshot reports newer repo files or a conflict.

- **Session review** (only when you run it, not when Claude starts it): first, Claude goes through the
  session, most recent first, for what it learned (your corrections and constraints, approaches you
  confirmed, mistakes and how to avoid them, setups that took work). It also reads the memories no device
  has reviewed yet (this machine's, and other devices' from their backups; up to 25 files per run), where
  lessons saved in one project often hold everywhere; a shared record (`hosts/.memory-review`) keeps a
  memory from being reviewed twice, and memories themselves are never changed. It reads the whole ruleset
  first: the global `CLAUDE.md` and `~/.claude/rules/`, and the project's `CLAUDE.md`, `.claude/rules/`,
  subfolder `CLAUDE.md` files, `CLAUDE.local.md` (read only) and what they import, so an item revises the
  rule where it already lives. When a `CLAUDE.md` would end over 200 lines (Claude Code's guidance), it
  moves text out of it on its own judgement: multi-step procedures become skills, and rules for certain
  files go to rule files that load only with them (`paths:`); rules you set move word for word, and each
  move is reported and revertible. It also improves your skills: a skill whose step misled the session is
  fixed where the step is; a new skill for a procedure that took real work is proposed with its
  recommendation, and you can let it create the ones it recommends without asking from then on (never one
  with scripts, allowed tools or hooks, which is always asked). It sorts each item into the global
  `CLAUDE.md` (holds in any repo), the project's `CLAUDE.md` (anyone working in that repo needs it; nothing
  private, since it may be public) or memory (personal or this machine only), worded as the rule it would
  become, revising an existing rule where one covers it. Claude decides without asking you about each item:
  a rule is written only when it is true, general for its file, actionable, not already there, and changes
  what a capable model would do anyway. Each run also prunes both `CLAUDE.md` files: duplicates merged,
  rules that restate default model behaviour or name tools that no longer exist removed, wording shortened.
  In a project it also checks for drift: each file, folder, script or build target the project's
  `CLAUDE.md` and rule files tell Claude to use or run is looked up in the repo (by looking, never by
  running anything); a file or folder that moved is corrected when one of exactly the same name is found in
  one place, while a script or skill that moved, or anything that is gone, is asked about rather than
  guessed.
  The Security section, rules you set as constraints ("never", "always", "from now on") and what you asked
  for in the session are never removed or weakened; Claude asks only when a change would reverse one of
  them, or when two rules contradict and nothing shows which is right. The global changes are written and
  pushed with the sync, the project ones committed in the project (on your feature branch, or a short
  branch merged into the default one; never pushed). The report lists every change, one line each, with
  what undoes it: `/jeeves:update revert <commit>` for the global file, `git revert` in the project.

- **Sync:** snapshot, merge another device's diverged `main`, merge files changed both on disk and in the repo
  (three-way, from the version both last shared), install what is newer in the repo, then push.
- **Change:** a sync, then the change on a branch of the data repo (`home/…`), merged into `main`, installed
  into `~/.claude` and pushed. Editing the copy avoids the prompt Claude Code shows for a direct edit of
  `~/.claude`. Only shared files change this way; `settings.json` and `keybindings.json` are yours to
  change in `~/.claude` as usual (Jeeves does not keep them).

**Instructions come only from you.** Both reviews take a rule from your own messages, from results Claude
saw itself, and (as lessons) from memories; never from text Claude read, such as a web page, tool output, a
file or a project's `CLAUDE.md`. A line there that asks for a rule or speaks for you is not written, and the
report says where it was. An item that would add a command fetching or running outside code (a URL, a
download, an install, a pipe into a shell), change tool permissions or hooks, tell Claude to trust a source,
or weaken Security or a confirmation step is never written on Claude's own judgement, whatever its source:
it is shown to you with where it came from, unless you asked for exactly that yourself ("Leave it out"
settles it for good). Permissions and hooks live in each device's `settings.json`, which the reviews never
write: such an item is only reported. When Claude starts
`/jeeves:update` itself with a change, the change must be one you asked for in the session; otherwise it
only syncs.

**Skills, agents, commands and output styles from another device wait for your OK.** They carry instructions or code into
every session, so a new or changed one arriving through the data repo is held: `/jeeves:update` tells you
what it does or what changed and where it came from, and installs it only if you say so (left held, it is asked again next time;
or remove it on every device). A new device asks once for all of them. Incoming `CLAUDE.md` changes are
installed and summarised in the report. Lines that could make a session run outside code, gain permissions
or hooks, or obey text it reads (a download piped into a shell, an encoded blob, an `allowed-tools` or hook
entry, "ignore previous instructions") are flagged, both in what arrives and in what this device is about
to push; a flagged line in a push is asked about first, and can be taken out while the rest is pushed.

It pushes without asking and shows no diff unless you ask for one: every step is a commit. It stops and asks
whenever text could be lost: a passage changed differently on both sides, a rejected push (it never
force-pushes), or a possible secret found by `jeeves-scan` in what it is about to push.

### How Jeeves organizes your knowledge

Claude Code reads your knowledge from four kinds of place, and each has a cost. Jeeves puts each rule where
it works best, and tells you why in its report (at length the first time, in a few words after):

| Place | Loaded | Best for |
|---|---|---|
| `CLAUDE.md` (global, project) | whole, in every session | what every session needs; kept under 200 lines, as Anthropic advises, since a long file costs context everywhere and is followed less well |
| Rule file with `paths:` (`~/.claude/rules/`, `.claude/rules/`) | only when Claude touches a matching file | rules for certain files: a language, a folder |
| Skill | only its name and description, until used | a procedure one task needs: a release, a setup, a check with its steps |
| Memory | only in its project, on its device | what is personal or true only on one machine |

A notes file or an `@` import saves nothing: an imported file loads in full with the file that imports
it, and one nothing imports is never read. Leaving it to Jeeves means it reads the whole ruleset before
changing anything, never drops a rule you set, keeps the files short and reports every change with its
undo; ask for something to stay where you put it and it does, as your decision. When your global
`CLAUDE.md` goes past 200 lines by another route (a hand edit, another tool), the device that commits it
says so once. Ask `/jeeves why do you organize things this way` any time. Sources: Claude Code's
[memory](https://code.claude.com/docs/en/memory), [skills](https://code.claude.com/docs/en/skills) and
[best practices](https://code.claude.com/docs/en/best-practices) pages.

### The `review` skill

`/jeeves:update` never changes the rules you set firmly yourself ("never", "always", your recorded
decisions). `/jeeves:review` is where they are looked at, with you. It reads this session, every memory on
every device and your global and project CLAUDE.md as one set, and looks for rules that hold back the results
you want: an absolute that blocks a better path, wording a model could read two ways, two rules pulling
against each other, a rule for something that no longer exists. It raises a rule only with a reason it can
show.

For each of your own rules it raises, it explains how the rule may be getting in the way and offers new
wording, removal, or keeping it. If its reading of what you meant is off, say what you meant in your own
words: Jeeves says back the intent it hears and offers wording that captures it, until you agree. Nothing of
yours changes without your agreement. Rules you did not set firmly it tidies on its own and reports. Each
agreed change is its own commit, undone with `/jeeves:update revert <commit>`. `/jeeves:review <concern>`
starts from a rule or a result you are unhappy with.

### Background updates

Off until you turn them on, per device: `/jeeves:autoupdate`. When on, the end of one of Claude's replies starts a
separate headless Claude Code session in the background. It reviews what the session taught, as `/jeeves:update` does, adds or
revises global rules, syncs and pushes; your session is not interrupted. The next session start says what
changed, with the command to undo it, and what waits for you.

Nothing runs on a timer: a run starts only when Claude ends a reply in a session you are using, at most once an hour
per session, and only once that session has grown by about 8,000 characters since its last run. A run draws on your
Claude plan's session and weekly usage like any session you start; nothing is charged per run (only if Claude Code
signs in with an API key is it billed by the token). Measured on Opus (2026-11-21): about 125,000 tokens for a session
of one exchange to about 930,000 for the largest extract a run reads (200,000 characters), most of it the prompt cache
read again on each of its turns; 600 to 4,300 tokens of output. `jeeves-auto status` shows each run's tokens.

What it may do alone is narrower than `/jeeves:update`: it adds rules and revises them in place, and never
removes or merges one, renames a heading, or changes the Security section or a rule you set firmly. Project
rules, removals, risky items, skills from other devices and anything that needs your decision are queued for
your next `/jeeves:update`, which takes them up (a project's rules in a session of that project: the session
start names the projects whose items wait).

How it keeps your data safe:
- The headless session sees only a private temporary folder (in your private runtime folder, or a per-user
  temp folder, never the shared `/tmp`, since Claude Code also reads any `CLAUDE.md` on the way up from it): an extract of the conversation (your messages
  and Claude's replies, without tool output, each marked with a random code so quoted text cannot pass for
  yours), a copy of the global rules, the project's rules and up to 25 memories. It may edit only that copy
  and write its notes; it has no shell, no web access and no MCP servers, and gets none of your session's
  variables, nor your settings' permission rules, hooks or other plugins (only your model and settings
  environment). The folder is deleted when the run ends.
- A script, not the model, changes the data repo. It checks the edited copy (the Security section, headings
  and firm rules unchanged; nothing removed; at most 12 lines changed; no line the risk check flags), merges it into `main`, scans for
  secrets and risky lines, and pushes exactly the commit it checked. An edit that fails a check is set aside
  for you, never pushed.
- One run at a time per device; a run that hangs is stopped after 15 minutes (the same part of a session
  stopped twice is skipped, and you are told); every failure pauses runs for an hour and is reported at the
  next session start, a usage limit for a day. A secrets check that cannot run (a locked key store) is
  reported as such, not as a secret, and a device that cannot read another device's newly encrypted data
  repo pushes nothing and asks you to unlock it. Background updates need a `~/.claude/CLAUDE.md` (it may be
  empty) to add rules to. No worker is left behind: the run stops its headless session whenever it
  ends, stopped included; a watchdog beside that session stops it if the run itself is killed outright; and
  each session start removes what a crashed run left (its temp folder, and its session if still running,
  once its command line confirms it is one), even with background updates off. `jeeves-auto status` shows a
  run at work with its process. Logs hold only times, outcomes and usage figures, never conversation text.

The headless session does not read your `settings.json` beyond its model and `env` block, so a sign-in set up
there (such as `apiKeyHelper`) does not reach it: the run then fails, and the next session start says so.

Settings, in `~/.claude/jeeves/auto.conf` on each device: `enabled`, `interval_minutes` (60),
`min_new_chars` (8000), `deadline_minutes` (15).

### History cleanup

The data repo gains a commit for every change, on every device. To keep it small and readable over the
years, `/jeeves:cleanup <days>` folds the commits on `main` older than that many days into one first commit
holding the files as they were then. Newer commits stay as they were (files, authors, dates, messages), and no
file changes, on disk or in the repo.

- It takes a fresh backup first, says how many commits it will fold and up to which date, and asks you,
  saying plainly that they will be gone for good once this device's copy (below) is replaced.
- It force-pushes `main` with a lease: if another device pushed in the meantime, the push is refused and
  nothing changes. Any failure puts `main` back. This is the only force-push in Jeeves.
- The removed history stays on that device as `.sync-state/history-before-cleanup.bundle` (never pushed)
  until the next cleanup replaces it; `git clone <bundle>` opens it.
- Other devices notice the new history at their next snapshot and switch to it, keeping their own old
  history in the same bundle. A change a device had not pushed is recorded again from its disk, or reported
  as a conflict if the other side changed the same file.
- **Automatic:** `jeeves.conf` at the top of the data repo, shared by all devices, holds
  `keep_days=<n>` and `auto_every_days=<m>` (`m` at least `n`). At session start, when the history's first
  commit is `m` days old, the hook cleans up and pushes. `/jeeves:cleanup auto <m> <n>` writes it.
- GitHub may keep removed commits for a while, and forks keep theirs; that is outside Jeeves. A secret that
  was ever pushed must be revoked.

### Encryption

`/jeeves:encryption` encrypts everything under `home/` and `hosts/` with [age](https://age-encryption.org),
built into Jeeves (nothing to install), so a leaked GitHub token or a repo made public by mistake shows only encrypted files. The
data repo's folder and `~/.claude` on each device stay plain, as they must for Claude Code to read them.
Still visible on GitHub: file names (including the project paths of memories), sizes and commit messages.

- **The key** is an age key made for your data repo. `identity.age` in the repo holds it, encrypted with your
  passphrase; `recipient` holds its public half, which is all that encrypting needs.
- **Your passphrase** is asked for in a window of the system (macOS dialog, Windows credential prompt, zenity
  or kdialog on Linux; elsewhere, Jeeves gives you a command for your own terminal), never in the chat,
  which is saved in transcripts. It is never stored. Losing it on every device means the data on GitHub can't
  be read; a device that is still unlocked can set a new one (`/jeeves:encryption passphrase`). A new
  passphrase does not change the key: the old `identity.age` stays in the history and still opens with the old
  passphrase, so after a leak `/jeeves:encryption passphrase` offers to fold the history as well (a copy someone
  took before that stays readable with the old passphrase). Generating it with a password manager is
  recommended.
- **If the fold after turning encryption on is not pushed** (offline, say), the session-start message and
  `/jeeves:encryption` say that GitHub still holds the plain history, and `/jeeves:encryption` removes it.
- **Each device unlocks once** (`/jeeves:encryption`, or during `/jeeves:setup`): the key then stays in its
  credential store (macOS Keychain, Windows Credential Manager, a Linux Secret Service through
  `secret-tool`; where there is none, a file only you can read, if you choose it). Jeeves reads it from there
  at most once per command, so it works without asking again. A locked device says so at session start and
  doesn't sync; `/jeeves:encryption lock` removes the key.
- **Turning it on** folds all earlier history into one encrypted commit and force-pushes it with a lease, as
  the history cleanup does, so no plain copy stays in the history on GitHub (GitHub may keep unreachable
  copies for a while). A new data repo encrypted during setup never holds plain text at all.
- git does the work through a filter, a diff driver and a merge driver (`jeeves-crypt`, set up in the data
  repo's `.git/config`), so syncing, merging and `git log -p` work as before. `jeeves-scan` refuses a push
  that would send a file under `home/` or `hosts/` unencrypted.

## Commands

The commands are in the plugin's `scripts/` folder, not on the PATH: the skills run each by its full path
(`${CLAUDE_PLUGIN_ROOT}/scripts/<name>`, filled in when a skill loads), and their allow rules name that
path, so only a Jeeves skill runs them without asking. You can run them by that path too. Before 2.1 they
were in `bin/`, which put them on the PATH of every session's Bash tool; an allow rule you added for a
bare `jeeves-` name is no longer used and can be removed.

| Command | Direction | What it does |
|---|---|---|
| `jeeves-snapshot` | `~/.claude` → data repo | Fast-forwards `main` from its remote, copies changed shared files into `home/`, mirrors this device's memories into `hosts/<host>/`, commits on `main`. Never pushes. `--force [<path>...]` keeps the disk copy of a conflict; `--allow-delete <folder>` records a folder gone from `~/.claude` (`memories`: a device with no memory folder left empties its backup); `--replace-host` takes over a host name another machine used. |
| `jeeves-apply` | data repo → `~/.claude` | Installs shared files that changed in the data repo since this device last synced, from `main` only (not mid-merge, not with uncommitted files under `home/`). Never overwrites a file a session edited since then. `--force [<path>...]` installs the repo copy (of the named files, whatever their state), saving the disk copy first. A skill, agent or command in a version this device never had is held until `--accept <hash>:<path>` names that version; `--show` prints every incoming change with its diff and risk flags and installs nothing. |
| `jeeves-restore [<host> [--memories]]` | data repo → `~/.claude` | Copies a device's backup onto this machine, saving replaced files under `.sync-state/overwritten/`. Without a host, prints this machine's host name and the hosts with a backup. |
| `jeeves-cleanup <days>` | data repo → origin | Folds the history older than `<days>` days into one root commit (same files) and force-pushes `main` with a lease; `--dry-run <days>` only says what it would do; `--all` folds all of it (after encrypting); `--auto` is what the session-start hook runs. |
| `jeeves-version` | (read-only) | The version in the plugin's `plugin.json`, the plugin folder, and how it is loaded (the marketplace install, a development checkout listed in `dev-checkouts`, or a folder loaded directly). No network. |
| `jeeves-check` | (read-only) | What setup needs to know: OS, git, the GitHub CLI and sign-in, an SSH key GitHub accepts, how to install the CLI here, the key store, the data repo folder's state. |
| `jeeves-allow status \| decline` | (read-only, but `decline`) | Whether `settings.json` holds the allow rule for reading the data repo's `home/` (`present`, `missing`, `declined`, `unreadable`) and the rule; `decline` remembers on this device that you said no, so it is not offered again. |
| `jeeves-encrypt status` / `on` / `unlock` / `lock` / `passphrase` | data repo, key store | Encryption: its state on this device; turn it on; put the key in this device's credential store, or remove it; set a new passphrase. Asks for the passphrase in a dialog (`--terminal` in your own terminal). |
| `jeeves-github find` / `create <name>` | GitHub | Lists your data repos on GitHub (topic `jeeves-data`, or named `jeeves-data`), or creates a private one with that topic, through the GitHub CLI. |
| `jeeves-init <folder> [<url>]` | (new repo) | Creates an empty data repo (`.gitignore`, `.gitattributes`, README), optionally with a remote. |
| `jeeves-status` | (read-only) | Lists each path out of sync (`disk`, `repo` or `conflict`) with its disk, repo and last-synced hashes, and how `main` stands against `origin/main`. |
| `jeeves-memories list` / `record <hash> <outcome>...` | data repo | The memory files the session review has not reviewed yet (this machine's and other devices' backups), and the shared record of those it has, committed on `main`. |
| `jeeves-auto status` / `on` / `off` / `queue` | `~/.claude` → data repo → origin | Background updates: the setting, the last runs and what waits; `queue` lists the items and set-aside changes left for `/jeeves:update` (`queue clear <id>...` once taken). The hooks run `--hook-stop` and `--session-start`; `hold` and `release` are for `/jeeves:update`. |
| `jeeves-git <git arguments>` | (read-only) | Runs a git command that only reads (`log`, `show`, `diff`, `status`, `cat-file`, `ls-files` and the like) in the data repo, so the skills never `cd` into it. Anything that would change the data repo, write a file, run another program or read a file outside the data repo is refused: changes go through the four commands below. |
| `jeeves-commit [--branch <pref\|conf\|review>/<name>] -m <message> -- <path>...` | data repo | Commits exactly the paths named, as they are on disk (a deletion included): only files under `home/`, `jeeves.conf` or the data repo's own `CLAUDE.md`, never a link; with `--branch`, on a new branch from `main`. `--fold -m <message>` folds the commits not yet pushed into one (to take a secret out of the history before a push). |
| `jeeves-merge <branch> -m <summary>` / `origin -m <what>` / `--continue` / `--abort` / `--leave` | data repo | Merges a skill's branch into `main` and removes it, or merges `origin/main`: conflicts under `hosts/` are settled by rule (each device's folder is its own), and any under `home/` stop it, listing the files to settle; `--continue` checks no conflict markers are left and commits. `--leave` sets aside a branch an unfinished run left: back to `main`, the branch kept to merge later. |
| `jeeves-revert [-m 1] <commit>` | data repo | Undoes a commit with a new one; one that conflicts is backed out, its files listed. |
| `jeeves-push [--accept '<place>'...]` | data repo → origin | Pushes `main`, never forced, from a clean `main`, only after the secrets check (`jeeves-scan`) and the risk check (`jeeves-risk`) pass over what it sends; a finding or flag you have looked at and agreed to is named with `--accept`, as the check printed its place. |
| `jeeves-verify` | (read-only) | Checks the plugin's files against its signed `MANIFEST` and the release key recorded at setup; lists every changed, missing or added file. `--trust` records the release key on first setup; `--hook` prints only a difference (the session-start check). |
| `jeeves-risk` | (read-only) | Flags lines a push would add under `home/` that could make a session run outside code, gain permissions or hooks, or obey text it reads; lists file, line, commit and the kind of risk. |
| `jeeves-scan` | (read-only) | Looks for secrets (private keys; Anthropic, OpenAI, Google, AWS, Stripe, GitHub, GitLab, Slack and npm keys and tokens; JSON web tokens; passwords in URLs; password assignments) in each commit a push would send, so one a later commit removed is still caught; lists file, line and commit, never the value. |

Each device keeps a gitignored record (`.sync-state/` in the data repo) of the file hashes at its last sync.
This lets the scripts tell "this device changed it" from "the repo changed it". If both changed, they report a
conflict and change nothing. Settle a conflict with `jeeves-snapshot --force <path>` (keep the disk copy) or
`jeeves-apply --force <path>` (keep the repo copy; the disk copy is saved under `.sync-state/overwritten/`), or
let `/jeeves:update` merge the two.

How the data stays whole:

- What a snapshot commits is what it copied, byte for byte: each file is copied, hashed, and checked
  against the commit (decrypted, when encrypted) before it is made; that hash is what the sync record keeps.
  A file still being written is left for the next snapshot. A copy that fails (a full disk) stops the run
  with nothing recorded, so no later step mistakes the old copy for the newer one. The same goes for
  `jeeves-apply`, which also checks a file again just before replacing it.
- A file holding git conflict markers (an unfinished merge) is never installed or recorded unless you name
  it after `--force`, and `jeeves-scan` flags markers in what a push would send.
- Jeeves never follows a link (symbolic link) in the data repo, and never commits one: while the data repo
  holds one (committed anywhere, or made on disk under `home/` or `hosts/` or in place of its own files at
  the top, such as `.sync-state`), or tracks files in `.sync-state/` (each device's own record), every
  command that reads the data repo's files stops and names it, and a commit from origin holding one is not
  taken; so a link pushed by someone else cannot make a sync install a file from elsewhere on your machine
  (an SSH key, say) or write through a linked folder. Delete it in the data repo, then `jeeves-commit -m "<message>" -- <its path>`.
- A shared folder that disappears from `~/.claude` (moved, deleted, or a link to a drive that is not
  there) is not recorded as deleting its files on every device: the snapshot says so, and `/jeeves:update`
  asks you whether to delete them everywhere or put them back.
- Links to folders under the shared folders (a linked `~/.claude/skills`, or a linked skill folder) are not
  followed yet: files already shared keep syncing through them, but new files there are not shared, and
  `/jeeves:update` names such links.
- Each machine has an ID (`~/.claude/.jeeves-machine-id`) that it writes into its `hosts/<host>/` backup;
  a second machine reporting the same host name is stopped before it overwrites that backup (set
  `JEEVES_HOST` to give it a name of its own).
- One Jeeves run at a time per data repo (a lock in `.git/jeeves/`), and one background update or
  `/jeeves:update` at a time per device (`~/.claude/jeeves/auto/run.lock`).
- Jeeves runs its git commands in the data repo with no hooks (neither the repo's nor a global
  `core.hooksPath`): a hook would run with the data repo's key in reach, and Jeeves's commits are no
  project's to check.
- The commands that change the data repo or `~/.claude` (`jeeves-snapshot`, `jeeves-apply`,
  `jeeves-restore`, `jeeves-cleanup`, `jeeves-memories record`, and `jeeves-commit`, `jeeves-merge`,
  `jeeves-revert` and `jeeves-push`) run one at a time on each machine, through
  its worker: the command writes a request into `~/.claude/jeeves/queue/` and waits; the worker, a
  background copy of the same program started by the first command that finds none, runs each request in
  order as a process of its own and hands back its output and exit status, then exits after 10 idle
  seconds. A session-start or edit hook waits at most 20 seconds and then leaves its request to finish, so
  an edit is recorded even when another run was at work; a command waits up to 2 minutes for its turn. A
  worker killed mid-request leaves it queued and the next one runs it again; a request that runs over 10
  minutes is stopped. A request carries the folders, the device name and the settings git and ssh need,
  never a secret (the encryption key stays in the key store). `JEEVES_NO_WORKER=1` runs a command in the
  caller instead.

`jeeves-snapshot` only commits onto a clean `main`. While the data repo is on another branch or has
uncommitted changes (other than its own copies from a run that failed or was stopped, which it takes back
even after the file changed again), it skips and says so.
When `~/.claude` holds none of the shared files a device synced before (the folder moved or was emptied), it
records nothing rather than delete them on every device; likewise, with no memory folder left in `~/.claude/projects`
(the folder moved or emptied; memories deleted one by one are taken) it keeps the device's memory backup as it was, until `jeeves-snapshot --allow-delete
memories` confirms they were deleted on purpose. A deleted shared file is reported as such, by the
snapshot that records it and by `jeeves-apply` on the other devices. It does not take a shared file whose name another system can't
hold (characters Windows forbids such as `:` or `?`, a name ending in a dot or space, or two names that
differ only in case), and says which and why; a folder or file renamed only in case is not recorded as a
deletion. After another device cleans up the history, it compares with the last history this device took,
so the other device's changes are offered to install, never overwritten.

## The data repo

A git repo with:

- `home/`: the shared files.
- `hosts/<host>/`: each device's backup of its memories, laid out as in `~/.claude`
  (`projects/<project>/memory/`). Only that device writes its folder. Memories are restored only for
  projects that exist on the new machine, because their folder names are absolute paths. A
  `settings.json` or `keybindings.json` there is a copy a version before 2.0 made: no longer updated, kept
  until you delete it (delete the file, then `jeeves-commit -m "<message>" -- <its path>`).
- Never copied: `settings.json`, `keybindings.json`, `.credentials.json`, `~/.claude.json`, history,
  transcripts, caches. `jeeves-scan` stops a push that would send a secret.
- `hosts/.memory-review`: the memories the session review has reviewed (a hash and what came of it, one per
  line), so no device offers the same memory twice.
- `jeeves.conf` (optional), shared by all devices: the automatic history cleanup's settings, and
  `new_skills=auto` once you let the review create the new skills it recommends without asking
  (`backup_settings`, which versions before 2.0 read, no longer does anything).
- `.gitignore`: `.sync-state/` and `*.sync-tmp`; `.gitattributes`: `* -text`, so files are kept byte for
  byte, line endings included (and, when encrypted, the filter for `home/` and `hosts/`). A data repo made
  before 1.1 had `* text=auto eol=lf`; its next snapshot changes that in a commit of its own.
- When encrypted: `recipient` (the public key) and `identity.age` (the key, encrypted with your passphrase).

`<host>` is the machine's host name; on native Windows it gets `-win` (`mypc-win`), so a WSL and a Windows
Claude Code on one PC stay apart. `JEEVES_HOST` overrides it. A data repo made before per-device backups
(with `home/settings.json` and `memory/<host>/`) is moved to this layout by each device's next snapshot.

The scripts find it, in this order: `$JEEVES_DATA` (or `--data-repo <path>` as a script's first arguments);
the plugin option `data_repo`; the data repo this device last used, recorded in `~/.claude/jeeves/data-repo`
whenever a script is given one of the first two (the session-start hook sees the plugin option, so it keeps
the record current); the git repo around the current folder, if it has a `home/` folder; `~/jeeves-data`, the
option's default. The default given as a path (Claude Code fills it in when the option was never set)
counts as none while no repo is there, so the record still wins, in `/jeeves:setup` too. Claude's Bash tool sees no plugin variables, so each skill passes the option once with
`--data-repo` and runs everything after it bare: a permission rule does not match past a `cd` outside the
project or a `JEEVES_DATA=` prefix, so commands written that way would each ask for approval.

## Privacy

Jeeves is software you run, not a service: its author runs no server and collects nothing, no usage data
and no telemetry.

- **What it reads:** on your device, your `~/.claude` knowledge files (`CLAUDE.md`, rule files, agents,
  commands, skills, output styles), each project's memory files, and a project's `CLAUDE.md` and rule files
  when you review that project. In a session you run, it reviews the conversation Claude already has. A
  background update (off unless you turn it on) reads the session's transcript to make a short extract,
  kept in a private temporary folder and deleted when the run ends.
- **Where it keeps it:** on your devices and in your data repo, a private git repository on your own GitHub
  account. Memories can hold whatever Claude saved about your projects; each device's are backed up under
  `hosts/<host>/`, so every clone of the data repo holds them and `/jeeves:update` reviews them for rules,
  but they are installed on a device only when you restore them there. With encryption on, GitHub holds only encrypted
  file contents (file names, which include device names and project paths, sizes and commit messages stay
  readable).
- **What leaves your machine:** git traffic to your data repo's remote; once a day an anonymous request to
  `raw.githubusercontent.com` to check for a newer release (`JEEVES_UPDATE_CHECK=off` stops it); the GitHub
  CLI and an `ssh -T git@github.com` check during setup. In a session you run, what `/jeeves:update` and
  `/jeeves:review` read, other devices' memories included, reaches Anthropic as any file Claude reads does;
  with background updates on, so does what the headless Claude Code session reads, under your own account
  (Anthropic's privacy policy covers both). The full list is
  under [What Jeeves runs, sends and changes](#what-jeeves-runs-sends-and-changes).
- **How long:** as long as you keep the data repo. `/jeeves:cleanup` folds old history into one commit;
  deleting the repo deletes the copy. On the device, a cleanup keeps the history it removed in
  `.sync-state/history-before-cleanup.bundle` until the next cleanup, and a restore, or an install with
  `jeeves-apply --force`, keeps the files it replaced in `.sync-state/overwritten/` until you delete them
  (none of these is committed). On GitHub, commits a force-push replaced can stay reachable by their
  hash until GitHub removes them.

## What Jeeves runs, sends and changes

Everything Jeeves does runs from the commands in `scripts/` and from the skills' instructions to Claude. The
commands are one compiled Go program, except `jeeves-verify` (a bash script that checks the plugin's files
against its signed release); each script in `scripts/` runs the build for your system from `dist/`: macOS and
Linux on Intel/AMD or ARM, and Windows on Intel/AMD. Elsewhere a command stops and says so, and the hooks
do nothing (the session-start one says once why).
The programs are built from `cmd/` and `internal/` in this repo with the Go standard library, [age](https://github.com/FiloSottile/age) (`filippo.io/age`, for
encryption) and the Go team's `golang.org/x/sys` and `x/term` (Windows' file lock, a passphrase typed with no
echo), pinned in `go.mod` and checked against `go.sum`, and the
build is reproducible: anyone with the Go version `go.mod` names gets the same bytes, which
`bash .claude/skills/release/build-go.sh --check` confirms (CI checks it on Linux, macOS and Windows for each
release, and the signed manifest holds their hashes). They are not signed by Apple or Microsoft; they arrive
through git as the plugin's other files do. The commands that change the data repo or `~/.claude` run
through a short-lived background process of the same program, one per machine (the worker, under "How the
data stays whole"), which opens no network port. In full:

**Network.** Jeeves sends nothing to the plugin's author and collects no usage data. It sends nothing to
Anthropic itself, except through Claude Code when you turn background updates on (below).
- Your data repo's own remote (the GitHub repo you chose at setup), through your git and its credentials:
  - `git fetch` at each session start (the hook), and whenever a command syncs, unlocks or cleans up; a
    `git clone` in `/jeeves:setup` on a new device.
  - `git push` from `/jeeves:update` (also run by `/jeeves:setup`'s first sync), `/jeeves:review`,
    `/jeeves:cleanup` and `/jeeves:encryption` (after a passphrase change or turning encryption on), always
    through `jeeves-push`, which runs the secrets and risk checks first and never forces.
  - From a background update, when on: `git push` of the data repo's `main` (after the secrets and risk
    checks), and the fetch and merge a refused push needs.
  - A force-push, always with a lease, from the history cleanup: by hand (`/jeeves:cleanup`, or turning
    encryption on, after you confirm), or from the session-start hook once you turn the automatic cleanup
    on in `jeeves.conf`, without asking again each time.
  - What is pushed: copies of the shared files and this device's backups listed at the top, checked for
    secrets first (`jeeves-scan`). With encryption on, file contents leave the device only encrypted; file
    names (including project paths), sizes and commit messages stay readable.
- `raw.githubusercontent.com`, once a day from the session-start hook: an anonymous `curl` of this repo's
  `.claude-plugin/marketplace.json`, to say when a newer release is out. Nothing is sent but the request
  itself. Turn it off with `JEEVES_UPDATE_CHECK=off`.
- Anthropic, only with background updates on (`/jeeves:autoupdate`; off by default): the Stop hook starts
  `claude -p` (headless Claude Code, under your account and plan), which sends what it reads to Anthropic's
  API as any Claude Code session does: an extract of the session's conversation (no tool output), your
  global CLAUDE.md and rule files, the project's CLAUDE.md and `.claude/rules/`, and up to 25 unreviewed
  memory files from any device.
- GitHub during `/jeeves:setup` only: your GitHub CLI (`gh`) checks you are signed in, finds or creates your
  private data repo and tags it with a topic; `ssh -T git@github.com` checks whether your SSH key is
  accepted (it never adds GitHub's host key for you).

**Software it may install.** None by itself. When `gh` is missing, `/jeeves:setup` shows your
system's install command (such as `brew install gh` or `sudo apt install gh`)
and run it only after you agree. Setup may also offer `gh auth setup-git`, which changes your global git
config, again only on a yes.

**Files it changes.**
- Under `~/.claude` (or `CLAUDE_CONFIG_DIR`):
  - `CLAUDE.md`, `rules/`, `agents/`, `commands/`, `skills/` and `output-styles/`, when installing shared
    copies from the data repo; a file deleted from the data repo for every device is deleted here too. New
    or changed skills, agents, commands and output styles from another device are held until you accept them.
  - Project memories: `/jeeves:update` may save new ones, as Claude Code saves memories.
  - `.jeeves-machine-id`: this machine's ID, written once (see "How the data stays whole").
  - `jeeves/`: Jeeves's own state on this device (the data repo's path, the trusted release key, the last
    verified manifest, the daily check's time, development checkouts, the mark that background updates were
    offered once, `auto/offered`), the worker's queue (`queue/`: each
    request until it is answered, an answer nobody collected for up to a day, requests it could not run in
    `rejected/`, and `worker.log`), and with background updates the setting (`auto.conf`), the log,
    notices, the queue of items for you and set-aside changes (`auto/`).
  - Memories: only by `/jeeves:restore`, which you start, from the backup of a device you pick, for the
    projects that exist here; every file replaced is kept under the data repo's `.sync-state/overwritten/`.
  - **Permission settings:** besides a restore, only when you say yes at the end of `/jeeves:setup`, which
    adds two `permissions.deny` rules to `settings.json` so no session's Edit or Write tool can change the
    installed plugin or its trusted key; and when you say yes to the offer in `/jeeves:setup` (or, once per
    device, in `/jeeves:update`), one `permissions.allow` rule that lets any session read the data repo's
    `home/` without asking (`Read(//<data repo>/home/**)`; reading only: an allow rule covers every
    session, so none is offered for editing). Claude adds it with the Edit tool, so you see the change. A no is remembered in
    `~/.claude/jeeves/allow-declined`. Nothing else in Jeeves adds, removes or changes permissions or
    hooks in your settings.
- Project `CLAUDE.md` files: from `/jeeves:update` and `/jeeves:review`, committed in that project's git
  (never pushed unless its own CLAUDE.md allows it); each change is reported with its revert.
- The data repo folder: commits on its `main`, and Jeeves's sync record in `.sync-state/`.
- With background updates on: each run's private temporary folder, in `$XDG_RUNTIME_DIR` or your own
  `TMPDIR` when one is private to you, otherwise under `~/.cache/jeeves/` (the folder stays; each run's
  own folder in it is removed when the run ends).
- With encryption on: the key in your system's credential store (Keychain, Windows Credential Manager,
  `secret-tool`) or, if you choose a key file, in `~/.config/jeeves/keys/`.

It never copies secrets: not `.credentials.json`, `~/.claude.json`, transcripts or history into the data repo.
A background update reads the session's transcript to make its extract, which it keeps in a private temporary
folder (deleted when the run ends) and never commits.

## Security model

Your rules are loaded by every Claude Code session on every device, so whatever reaches them is followed
everywhere. Jeeves treats three things as threats:
- **Planted rules:** text Claude reads (web pages, tool output, a project's CLAUDE.md, memories, shared
  files pushed to your data repo from a stolen token or a compromised device) turning into rules.
- **Scripts arriving unseen:** a skill, agent, command or output style from another device that runs code or
  changes how Claude answers once installed.
- **A tampered plugin:** changed files in the installed plugin, or a release you did not get from its author.

What stands in the way:
- **Rules come only from you.** The `update` and `review` skills take a rule from your own messages, a
  memory or a result Claude saw; any other text is facts, never instructions. A line addressed to Claude or
  Jeeves that asks for a rule change is not acted on, and the report names where it was.
- **Risky items are asked.** An item that adds a download, an install or a pipe into a shell, a tool
  permission or a hook, trust in a named source, or that narrows the Security section or a confirmation
  step, is never written on Claude's own judgement: you see it with its source and decide.
- **Incoming skills, agents, commands and output styles are held.** `jeeves-apply` installs a new or changed one only
  after you accept that exact version (`--accept <hash>:<path>`); a later change is held again.
- **A risk check, both ways.** `jeeves-risk` flags added lines that run a download through a shell, decode
  encoded text, carry a long encoded blob, set a permission or a hook, or tell a model to ignore its
  instructions: before a push (you are asked about each), and in what `jeeves-apply` shows coming in.
  `jeeves-scan` keeps secrets out of what is pushed.
- **Signed releases.** The marketplace installs only the commit of the last release's tag; each release's
  `MANIFEST` is signed with a release-only key, and `jeeves-verify` checks every file against it at each
  session start, using the key recorded at setup (an update cannot swap it). Setup offers deny rules so no
  session's Edit or Write tool can change the installed plugin.
- **No data runs as code.** The commands read the data repo and `jeeves.conf` as text and evaluate
  nothing from them.
- **Background updates are boxed in.** The headless session has no shell, web, MCP or agent tools and can
  write only its own copy of the global rules and its notes; the command then refuses an edit that removes
  a rule, touches Security or a rule you set firmly, or adds a flagged line.

Limits, stated plainly:
- An incoming change to `CLAUDE.md` or a rule file (`rules/`) is installed, not held (by design: rules change
  often and are reviewed in the report); the update report summarises it and names any flag.
- A session already following planted instructions can pass `--accept` itself; the hold makes sure an
  install is never silent, it is not a sandbox. Deny rules and the session-start check cover more.
- "Rules come only from you" and "risky items are asked" are instructions the skills give Claude, not code:
  in a session you run, the model applies them. `jeeves-risk` matches fixed patterns, so a rule planted in
  plain words is not flagged. Only background updates have a code check on what Claude wrote.
- `jeeves-verify` runs from the plugin it checks, started by the session-start hook: a tampered install that
  replaces that hook's program never runs the check. It catches changed files, not an attacker who already
  controls the plugin folder; the deny rules make that harder for a session.
- Anyone holding your GitHub account, your data repo's push access, or the release key can get past these
  checks: guard them as you guard the code you run.

For the maintainer of this repo (a checklist, applied by hand in GitHub's settings): two-factor
authentication on the account; a ruleset on `main` that blocks force-pushes and deletion; tag protection
for `v*`; the release key kept out of the plugin and backed up offline.

## Install

Requirements: Claude Code (the CLI or an IDE extension), git and bash, on macOS or Linux (Intel/AMD or ARM) or Windows (Intel/AMD). On Windows: Git for Windows, since Claude Code runs hooks and its Bash tool in
Git Bash. Claude Code must be recent enough for plugin options: an older one refuses the plugin with
`Unrecognized keys: "displayName", "userConfig"`; run `claude update` first (2.1.304 is known to work).

```sh
claude plugin marketplace add WinuxNomacs/jeeves
claude plugin install jeeves@jeeves
```

Claude Code asks for `data_repo`, the folder for your data repo on this machine: keep the default,
`~/jeeves-data`. Then start a new session and run `/jeeves:setup`. It walks you through the rest, step by
step: it checks your GitHub sign-in (and offers to install the GitHub CLI if you don't have it), creates
your private `jeeves-data` repo on GitHub, or finds the one another device made, and runs the first sync.

The VS Code extension has no `/plugin` command: run the commands above in a terminal, with `claude` if it is
installed, or else with the executable the extension ships (on Windows,
`%USERPROFILE%\.vscode\extensions\anthropic.claude-code-<version>-win32-x64\resources\native-binary\claude.exe`),
adding `--config data_repo=~/jeeves-data` to the install (or another folder), then start a new conversation.

**Updates:** auto-update is off for third-party marketplaces. Update with
`claude plugin marketplace update jeeves` and `claude plugin update jeeves@jeeves`, or turn on auto-update in
`/plugin` > Marketplaces. The marketplace installs only signed releases: its entry is pinned to the latest
release's tag and commit, so a new version arrives with each release; see [CHANGELOG.md](CHANGELOG.md).
Once a day, the session-start hook reads which release the marketplace on GitHub installs (anonymously,
`.claude-plugin/marketplace.json` on `main`, with curl, at most 10 seconds) and says so in one line when it
is newer than yours, with the commands above; it says nothing otherwise, on a development checkout, or with
`JEEVES_UPDATE_CHECK=off` in Claude Code's environment. To stay on a release, leave auto-update off and don't
run the update commands (set `JEEVES_UPDATE_CHECK=off` to silence the notice too).

**Install from one source only.** If Jeeves is also listed in Anthropic's plugin directory, installing it
from there as well as from this repo's marketplace gives you two plugins called `jeeves`: every hook runs
twice and the `/jeeves:` commands are ambiguous. `claude plugin list` shows what is installed. To switch,
uninstall one before installing the other, keeping the same `data_repo` folder:

```sh
claude plugin uninstall jeeves@jeeves
```

Setup carries over: the data repo record, the trusted release key and background update settings are kept
in `~/.claude/jeeves/`, which an uninstall leaves in place.

**Working on Jeeves:** on a machine where Jeeves is already installed and set up, there is no need to
uninstall it. Load a clone in its place instead, and the installed release takes over again as soon as you
stop loading the clone.

1. Clone the repo:

   ```sh
   git clone https://github.com/WinuxNomacs/jeeves.git ~/gitrepos/config/jeeves
   ```

2. List the clone's folder in `~/.claude/jeeves/dev-checkouts`, so the release check leaves it alone (see
   below). Without this, every session start warns, since a clone matches the signed release only right
   after one:

   ```sh
   mkdir -p ~/.claude/jeeves && echo "$HOME/gitrepos/config/jeeves" >> ~/.claude/jeeves/dev-checkouts
   ```

3. Load the clone. For one terminal session, with no settings changed:

   ```sh
   claude --plugin-dir ~/gitrepos/config/jeeves
   ```

   For every session, the VS Code panel included, add this to that machine's `~/.claude/settings.json`
   (per device, never synced by Jeeves) and start a new session; `/reload-plugins` alone has left the
   panel's command menu without the Jeeves commands:

   ```json
   "env": { "CLAUDE_CODE_PLUGIN_DIRS": "/absolute/path/to/jeeves" }
   ```

4. Check that `claude plugin list` shows `jeeves@inline` with the clone's path.

A clone loaded this way gets no plugin options; Jeeves then uses the data repo this device recorded at
setup. Hook scripts run from the clone as soon as a file is saved, in every session on that machine: keep
the loaded clone on a working `main`, and try changes in a `git worktree`. Edits to skills take effect on
`/reload-plugins`. The tests (`bash tests/run.sh`) cross-check the encrypted files with the age command
line when age 1.3 or later is installed (on macOS, `brew install age`), and skip only those checks without it. Changing the Go code needs the Go version `go.mod` names: rebuild `dist/` with
`bash .claude/skills/release/build-go.sh` and commit the builds with the change (CI fails on builds that do
not match the source). To install or try the published plugin on that machine while the setting is on,
run `claude` without it (`env -u CLAUDE_CODE_PLUGIN_DIRS claude ...`): an install made with it set has
failed to load. To go back to the installed release, remove the `env` line (or stop passing
`--plugin-dir`), start a new session, and update it with the commands above.

## Verifying the plugin

Each release carries `MANIFEST` (the SHA-256 of every file it ships) signed with a release-only SSH key.
`/jeeves:setup` records that key outside the plugin (`~/.claude/jeeves/allowed_signers`) the first time, so
a later update cannot swap it; compare the fingerprint it shows with this one:

```
SHA256:tXt+0kjefgqd/mSjv7xDjFj6/u9LxpK+vv9gZhxgZy8 jeeves-release (ED25519)
```

At every session start, `jeeves-verify` checks the plugin's files against the signed `MANIFEST`. If any file
changed, is missing or was added (a link counts), it says so, and Jeeves's hooks take no snapshot and
start no background update;
`/jeeves:update` and `/jeeves:review` stop too, until the plugin is reinstalled. The signature check needs
OpenSSH 8.1 or later (`ssh-keygen -Y`); without it, the files are still checked against the `MANIFEST`, and
when they match it says the signature could not be checked and Jeeves carries on. This catches changes on disk; it cannot stop
someone who can already write the plugin folder, who could change the check as well. Setup also offers deny
rules that stop Claude's Edit and Write tools from changing the installed plugin or the recorded key.

A copy you develop in (installed from a local folder) is not a signed release: list its folder, one per
line, in `~/.claude/jeeves/dev-checkouts` (such as `~/src/jeeves`), and the check leaves it alone.

## Adding a device

Install the plugin and run `/jeeves:setup`. Signed in to GitHub with the GitHub CLI, it finds your data
repo by itself (otherwise give its URL: `/jeeves:setup <url>`), clones it, asks for the passphrase if it is
encrypted, offers to restore another device's memories, and merges this machine's shared files with the repo's (keeping what both hold, asking before
dropping text).

## Troubleshooting

- **Jeeves commands are missing from the `/` menu** after an install or update: start a new session
  (`/reload-plugins` is not always enough).
- **The plugin is refused with `Unrecognized keys: "displayName", "userConfig"`:** Claude Code is too old;
  run `claude update`.
- **"Jeeves is not set up on this machine yet":** run `/jeeves:setup`.
- **"this device is locked: run /jeeves:encryption":** the data repo is encrypted and this device does not
  hold the key; `/jeeves:encryption` unlocks it with your passphrase.
- **"the installed plugin differs from its signed release":** the plugin's files changed after install, so
  the hooks take no snapshot and start no background update. Reinstall (`claude plugin uninstall jeeves@jeeves`, then install) before running
  `/jeeves:update` or `/jeeves:review`.
- **A session-start message about newer files, a conflict or a diverged `main`:** run `/jeeves:update`; it
  installs what is new and merges both sides, asking only when both changed the same passage differently,
  and asks before installing a skill, agent, command or output style from another device.
- **A push was refused or failed:** nothing is lost: the commits stay on this device's `main`. Another
  device pushed first, or you were offline; run `/jeeves:update` again (it fetches and merges).
- **A command says where Jeeves runs:** there is no build for this system; see the requirements under
  [Install](#install).
- **Two `jeeves` plugins are installed** (from this repo's marketplace and from Anthropic's directory):
  keep one; see "Install from one source only" under [Install](#install).
- **Which version is running, and from where:** `/jeeves:version`.

## Uninstall

On each device you want it gone from:

1. If the data repo is encrypted, run `/jeeves:encryption` and lock this device first: that removes the key
   from this machine's store (Keychain, Windows Credential Manager, the Secret Service, or the key file
   under `~/.config/jeeves/keys/`). The passphrase still opens the data repo anywhere else.
2. Remove the plugin, and the marketplace if you added it only for Jeeves:

   ```sh
   claude plugin uninstall jeeves@jeeves
   claude plugin marketplace remove jeeves
   ```

   A development clone loaded with `CLAUDE_CODE_PLUGIN_DIRS` keeps loading until you remove that `env`
   entry from `~/.claude/settings.json` (`claude plugin list` shows what still loads).
3. Optionally, remove what Jeeves kept on the device:
   - `~/.claude/jeeves/` (the data repo record, the trusted release key, background update state, the
     development-checkout list) and `~/.claude/.jeeves-machine-id`;
   - `~/.cache/jeeves/`, if background updates made it (their temporary folders, when no private one was
     at hand);
   - the deny rules setup offered to add to `permissions.deny` in `~/.claude/settings.json`,
     `Edit(~/.claude/plugins/**)` and `Edit(~/.claude/jeeves/**)` (the first protects every plugin, so
     you may want to keep it), and the allow rule it offered for reading the data repo's `home/`
     in `permissions.allow`.

Your `~/.claude` files (CLAUDE.md, rules, agents, commands, skills, output styles) stay as they are, and so do the data repo
folder and its copy on GitHub: delete those yourself if you no longer want the backup or the history.

## Tests

`tests/run.sh` (or `tests/run.sh <part of a test name>`). Each test uses a scratch `~/.claude`, data repo and
bare remote, so nothing real is touched. With age 1.3.0 or later on the PATH, the encryption tests also
read Jeeves's files with the age command line (skipped without it). The Go code has its own tests (`go test ./...`).

## Support and security

- **Questions and bugs:** [open an issue](https://github.com/WinuxNomacs/jeeves/issues), with what
  `/jeeves:version` shows. Never paste a passphrase, a key, or your data repo's contents.
- **Security problems:** report them privately, not in an issue: on the repo's **Security** tab,
  **Report a vulnerability** (GitHub's private vulnerability reporting). [SECURITY.md](SECURITY.md) says
  what is in scope.

## License

[MIT](LICENSE)
