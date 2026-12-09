# Changelog

A new version reaches installed copies only when `version` in `.claude-plugin/plugin.json` changes.

## 2.4.0 (2026-12-09)

**`/jeeves:update` checks a project's `CLAUDE.md` against the repo.**
- A file, folder, script, build target or project skill that the project's `CLAUDE.md` or rule files tell
  Claude to use or run is looked up in the repo, never by running anything. A file or folder that moved is
  corrected when one of exactly the same name is found in one place; a script or skill that moved, or
  anything that is gone, is asked about. Each fix is its own commit, named in the report with its undo.

**Jeeves says why it puts knowledge where it does.**
- Every placement in the report carries its reason (`CLAUDE.md`, a rule file, a skill, or a memory), at
  length the first time you see each kind and in a few words after, on every device.
- Ask why (`/jeeves why is this a skill?`) and you get a straight answer, with nothing changed.
- When the global `CLAUDE.md` passes 200 lines, the device that made the change says so once, with how
  `/jeeves:update` brings it back.

**Safer and ready for Anthropic's plugin directory.**
- Background updates no longer start when the installed plugin's files differ from its signed release, as
  the session-start snapshot already did.
- Hook commands use the form the directory expects. The README gains examples, a privacy section,
  troubleshooting and support; `SECURITY.md` says how to report a vulnerability privately.
- Install Jeeves from one source only: a copy from Anthropic's directory beside this repo's would run every
  hook twice. The README says how to switch.

## 2.3.0 (2026-12-09)

**`/jeeves:update` now works with your whole ruleset, keeps `CLAUDE.md` short, and improves your skills.**
- It reads every file Claude Code loads as rules before deciding: your global `CLAUDE.md` and
  `~/.claude/rules/`, and the project's `CLAUDE.md`, `.claude/rules/`, `CLAUDE.md` files in subfolders,
  `CLAUDE.local.md` (read only) and what they import. A lesson now revises the rule where it already lives.
- When a `CLAUDE.md` would end over 200 lines (Claude Code's guidance), it moves text out on its own: a
  procedure only one task needs becomes a skill, and rules for certain files go to a rule file that loads
  only with them. Rules a model must follow unasked, the Security section and rules you set stay; each move
  is reported and can be undone.
- A skill whose step misled the session is fixed where the step is. A new skill for a procedure that took
  real work is proposed with a recommendation; you can let it create the ones it recommends without
  asking from then on. Anything with scripts, allowed tools or hooks is always asked.

**More is synced, and less.**
- `~/.claude/rules/` is now shared like `CLAUDE.md`: a change from another device is installed and named
  in the report. `~/.claude/output-styles/` is shared too, held until you accept it, like agents. **On
  upgrading**, rule files and output styles already on a device are shared at its next sync, so move any
  that belong to one machine only out of those folders first.
- Dependency, cache and build folders and OS files inside shared folders (`node_modules/`, `.venv/`,
  `__pycache__/`, `.DS_Store` and the like) are no longer shared, nor is a binary file or one over 1 MiB:
  `/jeeves:update` names each one. Such a file an earlier version shared is removed everywhere when you
  delete it.

## 2.2.0 (2026-12-08)

- **`/jeeves:version`** says which version of Jeeves your session runs, the folder it runs from, and whether
  that is the marketplace install or a development checkout. Asking `/jeeves` which version runs gets the
  same answer, without a review or a sync.
- **The background-updates reminder comes once.** Until you decided, every session start mentioned
  `/jeeves:autoupdate`. Now it is mentioned at one session start on each device, after install or this
  upgrade, and never again. `/jeeves:autoupdate` still turns background updates on or off any time.

## 2.1.1 (2026-12-08)

- **Windows: no more console windows popping up.** Jeeves's background worker and background updates
  opened a visible console window for each command they ran. They now run with no window.

## 2.1.0 (2026-12-07)

**Jeeves's commands are no longer on every session's PATH.** They moved from the plugin's `bin/` folder to
`scripts/`, and the skills run each by its full path. A session that is not running a Jeeves skill no longer
sees `jeeves-*` commands, and claude.ai accepts the plugin. If you added allow rules for `jeeves-*` commands
in your settings, they no longer match and can go.

Fewer permission prompts:
- `/jeeves:setup` offers, and `/jeeves:update` offers once per device, an allow rule that lets sessions read
  the data repo's shared files without asking. It is reading only: an allow rule covers every session, so
  none is offered for editing. Say no and it is not offered again.
- `/jeeves:update` and `/jeeves:review` read this device's memories, and commit a project's `CLAUDE.md`,
  without a prompt each time; `/jeeves:cleanup` no longer asks to run a pipe.

Safer:
- **A pushed commit that turns encryption off is refused** on every other device, instead of being taken
  and pushed back as plain text.
- **A `CLAUDE.md` that is a link to a missing file** is reported, no longer deleted on every device.
- **A skill folder with its own `.gitignore` or `.git`** no longer stops every snapshot.
- **Your git settings** (hidden untracked files, signed commits) no longer change what a snapshot commits,
  and the data repo's key never reaches a signing program.
- **The secrets check catches more:** OpenAI, Google, Stripe, GitLab and npm tokens, JSON web tokens and
  passwords in URLs.
- **A file already encrypted, but for another key,** is encrypted for your data repo, not stored as it was.
- **Without OpenSSH 8.1,** the session-start check still compares the plugin's files with its signed
  release; only the signature waits.
- **Background updates** run with only the Read, Edit and Write tools and never make a hook fail;
  `/jeeves:review` waits for one to finish, as `/jeeves:update` does. A Jeeves command stopped at its
  deadline now takes every process it started with it.
- **A snapshot stopped at the wrong moment** no longer makes your next change look like a conflict.

## 2.0.3 (2026-12-06)

**Works with Claude Code 2.1.337 and later.**

- **"The data repo ~/jeeves-data is not a git repository."** Claude Code 2.1.337 now fills in the data repo
  option's default when you never set it, and Jeeves took that default over the data repo it had recorded
  for this device. If your data repo lives somewhere else, `/jeeves:update` and the other commands stopped
  there. Jeeves now uses the recorded data repo whenever no repo is at the default folder, and
  `/jeeves:setup` no longer offers to clone a second copy into `~/jeeves-data`.

`/jeeves:update` and `/jeeves:review` decide more carefully:
- A rule the session shows was not followed is made clearer, not skipped because the file already says it.
- Before a memory from another session or device reverses one of your rules, you are asked.
- Both commands now agree on which rules are yours to change: those that say "never", "always" or
  "from now on", or that record your decision.

The README has a new **Security model** section: what Jeeves guards against, how, and where it stops.

## 2.0.2 (2026-12-02)

**Fixes from a review for data integrity and dead ends.**

Your data is safer when:
- **Another device cleans up the history.** Your edits from before the cleanup are no longer committed back
  over that device's newer changes. A file Jeeves can't place is reported as a conflict for
  `/jeeves:update` to merge.
- **A snapshot is interrupted** (a power cut, a timeout) between copying a file and committing it. The next
  snapshot puts the copy back and carries on. It no longer stops every later snapshot with "uncommitted
  changes".
- **A folder is renamed only in case** (`skills/Deploy` to `skills/deploy`). Jeeves now refuses that rename
  and says so. Before, it was recorded as a deletion that every other device would apply.
- **`~/.claude/projects` moves or is emptied.** This device's memory backup is kept, not committed as empty.
  If you deleted the memories on purpose, `jeeves-snapshot --allow-delete memories` empties it. Memories
  deleted one by one are still backed up as before.

Background updates now:
- Pause for an hour and tell you why on every failure. Before, a failure before Claude Code started could
  start a new run after every reply.
- Skip a part of a session that ran over the time limit twice, and tell you.
- Report a secrets check that couldn't run as exactly that, not as a possible secret.
- Never merge another device's encryption into a device that is locked.

Clearer next steps:
- `jeeves-encrypt status` says "unlocked" only when the key really is in the key store, so with a lost key
  `/jeeves:encryption` offers Unlock.
- A data repo left on a branch by an unfinished `/jeeves:update` used to stop every snapshot with no way
  out. It now says to run `/jeeves:update`, which offers to merge the branch or set it aside
  (`jeeves-merge --leave`).
- A device where Jeeves ran before, but lost its data repo record, says syncing stopped and how to fix it,
  not "not set up yet".
- A file stored unencrypted in an encrypted data repo names the way out: fold the commits, then push.
- Session start splits queued background items between this project and other projects, and names a
  `/jeeves:update` hold left for over an hour.
- `jeeves-auto on` without Claude Code installed says background updates are on but can't run yet.
- Links to folders under the shared folders are named: new files in them are not shared.
- `/jeeves:restore` says which projects' `MEMORY.md` it replaces.

## 2.0.1 (2026-12-01)

**Fix: Jeeves could stop syncing a device without saying why.**

- A session could drop the data repo path from a Jeeves command, leaving a bare `--data-repo`. That erased
  the device's record of its data repo, and from then on every session start said "Jeeves is not set up on
  this machine" and nothing was snapshotted. A `--data-repo` with no path now leaves the record as it is.
  If you saw that message on a device that was set up, run `/jeeves:setup` there once (or write the data
  repo's path into `~/.claude/jeeves/data-repo`).
- `/jeeves:update`'s memory review no longer fails with a usage message when the same thing happens.

## 2.0.0 (2026-11-21)

**Jeeves rewritten as one compiled program, with background updates, built-in encryption and a security
review.**

**Background updates: Jeeves can keep your rules up to date while you work. Off until you turn it on.**

- **`/jeeves:autoupdate`** turns background updates on or off on each device. When on, a separate headless
  Claude Code session reviews what the session taught, as `/jeeves:update` does, adds or revises global
  rules, syncs and pushes. Your session is not interrupted. Nothing runs on a timer: a run starts only when
  Claude ends a reply in a session you are using, at most once an hour per session and once it has grown
  enough. It draws on your Claude plan's session and weekly usage like any session, with no charge per run
  (an API-key sign-in is billed by the token): about 125,000 to 930,000 tokens per run on Opus, mostly the
  prompt cache read again. `jeeves-auto status` shows each run's tokens.
- **The next session start tells you** what a background update changed, with the command to undo it, and
  what waits for you. New sessions mention `/jeeves:autoupdate` once until you decide.
- **Background runs do less than `/jeeves:update`:** they never remove or merge a rule, rename a heading, or
  touch the Security section or a rule you set firmly. Project rules, removals, risky items and anything
  needing your decision are queued for your next `/jeeves:update`, which takes them up.
- **Built to be safe unattended:** the headless session sees only a private folder (an extract of the
  conversation without tool output, the rules and up to 25 memories), has no shell, web or MCP tools, and
  does not load your settings' permissions or hooks. A script checks its edit and scans for secrets before
  anything is pushed; a refused edit is kept for you, never pushed. No worker is left behind: a watchdog
  stops a stranded session, and each session start cleans up after a run that crashed.
- Background updates need nothing installed beyond Claude Code itself (no perl).
- **age is built in:** encryption no longer needs age or age-plugin-batchpass installed. Data repos
  encrypted by earlier versions open unchanged, and the files stay readable with the age command line.
  git's filter runs as one process per checkout instead of one per file.
- **The skills change the data repo only through commands that check what they are given:**
  `jeeves-commit` (only files under `home/`, `jeeves.conf` or the data repo's `CLAUDE.md`, never a link),
  `jeeves-merge` (a skill's branch, or `origin/main` with conflicts under `hosts/` settled by rule),
  `jeeves-revert` and `jeeves-push` (never forced, only after the secrets and risk checks pass). `jeeves-git`
  now only reads.
- **One worker per machine:** the commands that change the data repo or `~/.claude` queue a request in
  `~/.claude/jeeves/queue/` and a short-lived background process runs them one at a time. A hook no
  longer skips its snapshot when another run is at work ("skipped, another run at work"): it waits up to
  20 seconds, then leaves the request to finish. `JEEVES_NO_WORKER=1` runs a command directly.
- **Jeeves keeps knowledge files only:** CLAUDE.md, skills, agents, commands, and each device's memories.
  `settings.json` and `keybindings.json` are no longer backed up or restored, and `backup_settings` in
  `jeeves.conf` no longer does anything; copies an earlier version backed up stay in the data repo, no
  longer updated, until you delete them. `/jeeves:restore` restores memories.
- **Every command is one compiled program** (Go), the same on every system and faster (`jeeves-status`
  about 16 times on a Mac, 28 on Windows): Jeeves no longer needs perl or age installed. It runs on macOS
  and Linux (Intel/AMD or ARM) and Windows (Intel/AMD); elsewhere a command says so and the hooks do
  nothing. The builds are reproducible from the source; the README says how to check them.
- **Fixed (security), from the review before this release:**
  - The secrets and risk checks passed a push when git could not read the commits (an encrypted file that
    would not decrypt), and the risk check missed files moved into `home/`, names git quotes, and your
    `diff.noprefix` setting; binary and UTF-16 files were never scanned for secrets. They now fail closed
    and read every line a push sends.
  - Jeeves now runs its git commands in the data repo with no hooks, so no hook (the repo's or a global
    one) runs while the data repo's key is loaded.
  - A link committed in place of the data repo's `.sync-state` folder could replace this device's sync
    record and make later writes go outside the data repo; a commit from origin holding one is no longer
    taken.
  - `jeeves-git` could run a program (`grep -O`) or read a file outside the data repo (`diff --no-index`):
    it now refuses both.
  - A background update could add text under the Security section behind a new subheading, or under a rule
    you set firmly as an indented sub-item; its edit is now also checked for secrets before it is committed.
  - Encryption: a recipient another device put in the data repo is no longer used unless this device
    unlocked it, and `--key-file` no longer changes the key store when the command fails.
- **Fixed, from the same review:** a snapshot that failed part-way could leave copies that stopped every
  later snapshot after your next edit; a file name with a space, one unreadable file or a name Windows
  reserves (`con.md`) could stop snapshots; a new data repo's first sync did not push; apply replaced a
  linked `~/.claude/CLAUDE.md` with a plain file; a lock left by a process killed outright could block
  Jeeves until deleted by hand.
- Fixed: `jeeves-scan` and `jeeves-risk` named the wrong line (line 0) when the nearest heading above an
  added line held a word starting with `+`, and garbled the place of a line in a file whose name has a
  space (`jeeves-risk` then did not show the line).
- **Fixed (security):** a link (symbolic link) committed to the data repo could make a sync install a file
  from elsewhere on the machine, such as an SSH key, as `~/.claude/CLAUDE.md`, and the next push send it;
  a linked folder could make a snapshot write through it. Jeeves now never follows or commits a link in
  the data repo: every command that reads its files stops and names the link to remove.
- **Fixed (security):** a folder whose name held a line break, planted in the data repo, could make a sync
  write a file outside `~/.claude`. Paths are now checked to stay inside the synced folders.
- Fixed: the order of paths in `jeeves-status` no longer depends on your system's language settings, and
  its hashes no longer depend on the folder you run it from.
- The README explains how to uninstall Jeeves and what stays behind.
- New splash image: a friendlier Jeeves.

## 1.4.2 (2026-11-21)

**A security fix.**

- **A folder whose name held a line break, planted in your data repo, could make a sync write a file outside
  `~/.claude`.** A name with a line break is no longer read as two paths, and every path read from a folder
  listing must stay inside its synced folder. Only someone who can push to your data repo (for example from
  another of your devices) could have planted one.

## 1.4.1 (2026-11-20)

**Fixes for commands that hand off to each other, and a full account of what Jeeves does.**

- **"Review my rules" in the `/jeeves` menu now tells you to type `/jeeves:review`**, which only you can
  start, instead of failing.
- **`/jeeves:setup` encrypts and restores again:** it follows the encryption and restore steps itself
  instead of trying to start `/jeeves:encryption` and `/jeeves:restore`, which Claude Code refused.
- **Setup no longer stops half-done** when you turn down installing age or need to set up a key store
  first: on a new data repo it goes on unencrypted (`/jeeves:encryption` turns it on later); on a locked
  copy it says to unlock with `/jeeves:encryption` and run `/jeeves:setup` again.
- **The README now lists everything Jeeves runs, sends and changes:** every network call, every file it
  writes, and the only two ways it touches permission settings.

## 1.4.0 (2026-11-19)

**One command for encryption, and word when a new release is out.**

- **`/jeeves:encryption` replaces `/jeeves:encrypt`, `/jeeves:lock` and `/jeeves:unlock`.** It looks at the
  data repo's state and offers what fits: turn encryption on, unlock this device, change the passphrase, or
  lock it. `/jeeves:encryption lock` and `/jeeves:encryption passphrase` (to change it; the passphrase itself is still
  asked for in a window, never in the chat) go straight there.
  The `/` menu lists seven Jeeves commands instead of nine.
- **Update notice:** once a day at session start, Jeeves says in one line when a newer release is available
  to install, with the commands to update. It is silent otherwise, offline, or with
  `JEEVES_UPDATE_CHECK=off` in Claude Code's environment.
- **A new portrait of Jeeves** in the README.
- A development checkout listed on the last line of `~/.claude/jeeves/dev-checkouts` with no line break
  after it is now recognised by the session-start check too.

## 1.3.0 (2026-11-19)

**Shorter to use, harder to slip things past: `/jeeves`, a rules review with you, and nothing installed or
run from elsewhere without your OK.**

- **`/jeeves <request>`** is the short form of `/jeeves:update`. Alone, it asks what you want: a rule idea,
  review and sync, the rules review, or undo.
- **A preference you ask for is fitted to the whole ruleset:** Jeeves works out what you want a model to do,
  revises the rule that already covers it (or says which rule does), and never asks you to approve wording.
- **`/jeeves:review`** goes over your rules with you, your firm ones included, finds the ones likely holding
  results back, talks through what you meant, and rewords them once you agree.
- **Rules come only from you:** the reviews never take a rule from text Claude read (web pages, tool output,
  files, memories). A rule that would add commands, downloads, URLs or permissions, or weaken a safety rule,
  is shown to you with where it came from, and you decide.
- **Skills, agents and commands from another device wait for your OK:** `/jeeves:update` shows each new or
  changed one and asks before installing it; a new device asks once for all. Lines that could run downloaded
  code, decode hidden text, grant permissions or hooks, or tell the model to drop its instructions are
  flagged, in what arrives and in what you push.
- **The plugin is checked against its signed release:** each release carries a `MANIFEST` signed with a
  release-only key. `/jeeves:setup` records the key and shows its fingerprint to compare with the README;
  then every session start checks the plugin's files. If one changed, is missing or was added, Jeeves says so
  and does nothing more until it is reinstalled. Setup also offers deny rules that stop Claude's Edit and
  Write tools from changing the installed plugin. Needs OpenSSH 8.1 or later.
- **Names with control characters** (a tab, a line break) are no longer taken into the data repo.

Existing installs: the next `/jeeves:update` records the release key and shows its fingerprint to compare
with the README's.

## 1.2.0 (2026-11-18)

**The session review decides for itself, and Jeeves stops asking permission at every step.**

- **The review acts on its own judgement:** `/jeeves:update` no longer asks about each item. It writes a rule
  only when it is backed by the session or your memories, holds wherever it goes, says what to do, is not
  already there, and would change what a capable model does. It also prunes both CLAUDE.md files (merges
  duplicates, drops rules about default behaviour or tools that are gone), but never removes or weakens the
  Security section, a rule you set as a constraint, or what you asked for in the session. It asks only when
  a change would reverse one of those, or two rules contradict with nothing to show which is right.
- **Every change is reported with its undo:** new rules and pruning are committed separately (`learn:` and
  `curate:`), and the report lists each change with `/jeeves:update revert <commit>` for the global file or
  `git revert` for a project. After a history cleanup the revert finds the commit by its message.
- **No permission prompt at each step:** in the default permission mode, the skills' commands used to ask for
  approval one by one (a `cd` into the data repo, or a `JEEVES_DATA=` prefix, matches no allow rule). Each
  skill now names the data repo once (`--data-repo`, recorded in `~/.claude/jeeves/data-repo`) and runs
  every later command bare. New command: `jeeves-git`, git in the data repo. The pre-approved git commands
  are only the forms the skills use, so a force or a discard still asks.
- **Project commits take only CLAUDE.md:** the review commits the project's CLAUDE.md alone, so files you
  had staged stay out of its commit.

## 1.1.0 (2026-11-18)

**Your Claude Code, a little wiser with every session.** The session review now learns from your
memories too, and your data is guarded at every step.

- **Memories feed the review:** `/jeeves:update` also reads the memories Claude saved on any of your devices
  (this machine's, and the others' from their backups) and offers what holds everywhere as CLAUDE.md rules,
  saying which memory each came from. Memories themselves are never changed; a shared record
  (`hosts/.memory-review`) keeps a memory from being offered twice. Up to 25 files per run, so a long
  backlog is worked through over a few runs. New command: `jeeves-memories`.
- **Settings backup is opt-in:** `settings.json` and `keybindings.json` are backed up only with
  `backup_settings=yes` in `jeeves.conf`. Without it, the next snapshot removes the old copies from
  `hosts/<host>/` once and says so (the git history keeps them until a history cleanup). Memories are still
  backed up.
- **Nothing corrupt is committed:** what a snapshot commits is checked, decrypted, against what it copied; a
  failed copy or backup stops the run with nothing recorded; a file still being written is left for the next
  snapshot; files are kept byte for byte (existing data repos get `* -text` in a commit of their own, so a
  file with Windows line endings is stored as it is). Files holding conflict markers are never recorded,
  installed or pushed unless you name them (`--force <path>`).
- **Nothing reaches `~/.claude` from an unfinished state:** `jeeves-apply` installs only from a clean `main`
  with no merge in progress, re-checks each file just before replacing it, and records only a copy that is
  in place.
- **Folders and devices:** a shared folder that vanishes whole (moved, or a link to a missing drive) is held
  back until you confirm the deletion (`--allow-delete`); two machines with the same name no longer
  overwrite each other's backup (`--replace-host` when one replaces the other); a host name starting with a
  dot is refused.
- **Smaller fixes:** your own git ignore list (`.DS_Store`, `*.swp`) no longer keeps a shared file out of
  the data repo; a merge of an encrypted file that cannot be decrypted stops with a marked note instead of
  taking one side; cleanup, encrypt and restore take the lock too, and a stale lock is taken over safely.

## 1.0.1 (2026-11-17)

Fixes from the first full review for bugs, interaction breakdowns and secret leaks.

- **Secrets:** `jeeves-scan` now checks each commit a push would send, so a secret committed and removed
  again, or committed on a merged branch, can no longer reach GitHub unnoticed; a finding names its commit,
  and `/jeeves:update` explains how to fold the unpushed commits once the secret is removed.
- **Shared files are never deleted by accident:** a moved or emptied `~/.claude` is no longer recorded as
  "delete everything on every device"; a real deletion is reported as one, by the snapshot and on the other
  devices. `CLAUDE_CONFIG_DIR` is honoured.
- **Session start never hangs:** every call to GitHub stops after 30 seconds and opens no credential
  window; your own SSH command (`core.sshCommand`, `GIT_SSH_COMMAND`) is kept. Two sessions starting
  together take turns instead of racing. The session-start message no longer reports routine commits.
- **A project repo is never mistaken for the data repo** (one with a `home/` folder, when `data_repo` is unset).
- **Recovery:** a snapshot that failed or was stopped half-way is picked up by the next one instead of
  blocking every later snapshot; an empty host name no longer wipes the device backups.
- **Encryption:** a failed `/jeeves:encrypt` leaves nothing behind and a retry works (before, a retry could
  commit files under a key nobody kept); plain history left on GitHub after an encryption whose fold was not
  pushed is reported until `/jeeves:encrypt` removes it; `/jeeves:encrypt passphrase` says what a new
  passphrase does not protect and offers to fold the old `identity.age` out of the history; merge bases of
  encrypted files are no longer pruned; the key store accepts only a real age recipient.

## 1.0.0 (2026-11-17)

- **First stable release.** Every feature is now checked on Linux, Windows (Git Bash) and macOS (bash 3.2):
  sync, the edit hook, restore, history cleanup, encryption with the macOS Keychain and dialog, and the
  `/jeeves:setup` walk-through on a fresh machine. No change in behaviour since 0.7.0.

## 0.7.0 (2026-11-17)

- **Jeeves speaks as Jeeves.** Every `/jeeves:` command answers as a wise and gently whimsical Gilded Age
  butler, in the prose only (commands, code and files stay plain), gives anything meant to be pasted
  elsewhere as a copy block, and offers choices as clickable options.
- `/jeeves:cleanup` and `/jeeves:encrypt` say plainly that the history they fold is gone for good once this
  device's copy is replaced, and ask with "remove permanently" in the answer.

## 0.6.0 (2026-11-17)

- **Encryption with a passphrase.** `/jeeves:encrypt` encrypts the data repo's `home/` and `hosts/` with
  age (1.3.0 or later), so GitHub holds only encrypted files, and folds the earlier plain history into one
  encrypted commit. The files on your devices stay plain. The passphrase is asked for in a window of the
  system, never in the chat, and is never stored; each device unlocks once (`/jeeves:unlock`) and then keeps
  the key in its credential store (macOS Keychain, Windows Credential Manager, a Linux Secret Service, or a
  key file if you choose). `/jeeves:lock` removes it; `/jeeves:encrypt passphrase` changes the passphrase.
- `/jeeves:setup` offers encryption for a new data repo (before anything is pushed) and unlocks an encrypted
  one it clones.
- New commands `jeeves-encrypt` and `jeeves-crypt` (git's filter for an encrypted data repo);
  `jeeves-cleanup --all`; `jeeves-check` reports age and the key store; `jeeves-scan` refuses a file that
  would be pushed unencrypted.
- A snapshot whose `git add` fails now records nothing (it used to mark the files as synced).

## 0.5.0 (2026-11-17)

- **Guided setup.** `/jeeves:setup` walks you through five steps: tools, GitHub access (it offers to install
  the GitHub CLI and has you sign in with `! gh auth login`), your data repo (found on GitHub by its
  `jeeves-data` topic, or created as a private `jeeves-data` repo), settings from another machine, first sync.
- The `data_repo` option defaults to `~/jeeves-data`, and Jeeves uses that folder when the option is unset.
  A machine not set up yet is told so at each session start, with `/jeeves:setup` to run.
- New commands `jeeves-check` (read-only facts for setup) and `jeeves-github` (`find`, `create <name>`).
- Every call to GitHub from these commands has a deadline.

## 0.4.0 (2026-11-17)

- **Session review in `/jeeves:update`.** When you run it, Claude first goes through the session for what it
  learned and lists the rules it would save, per destination (global `CLAUDE.md`, the project's `CLAUDE.md`,
  memory), with "All of these"; it writes what you pick (global with the sync and push, the project's
  committed in the project, never pushed) and then offers to discuss the ones you left out. Not when Claude
  starts the skill by itself.

## 0.3.0 (2026-11-17)

- **History cleanup.** `/jeeves:cleanup <days>` folds the data repo's commits older than that many days into
  one first commit holding the files as they were then; newer commits and every file stay as they were. It
  asks first, keeps the removed history on that device in `.sync-state/history-before-cleanup.bundle`, and
  force-pushes `main` with a lease (refused, and `main` put back, if another device pushed meanwhile).
- **Automatic cleanup:** `jeeves.conf` in the data repo (`keep_days`, `auto_every_days`) turns it on; the
  session-start hook runs it when due. `/jeeves:cleanup auto <every> [<keep>]` and `off` set it.
- Other devices switch to a cleaned-up history at their next snapshot, recording again any change they had
  not pushed (or reporting a conflict).
- New command `jeeves-cleanup` (`<days>`, `--dry-run <days>`, `--auto`).

## 0.2.2 (2026-11-17)

- `/jeeves:setup` always asks whether to restore another device's backup, and waits for the answer.
- On a machine without a data repo, the session-start message and `/jeeves:update` point to `/jeeves:setup`
  instead of the update skill cloning the repo itself (which skipped the restore question).

## 0.2.1 (2026-11-17)

- The marketplace gives the plugin source as `./`: older Claude Code versions refused to add the marketplace
  with `"."` (`plugins.0.source: Invalid input`).

## 0.2.0 (2026-11-16)

- **Shared vs per device.** Only `CLAUDE.md`, `agents/`, `commands/` and `skills/` are synced between devices
  (`home/` in the data repo). `settings.json`, `keybindings.json` and memories are backed up per device under
  `hosts/<host>/`, laid out as in `~/.claude`, and never applied automatically. A data repo in the 0.1.0
  layout (`home/settings.json`, `memory/<host>/`) is moved by each device's next snapshot.
- New `/jeeves:setup` (clone or create the data repo, first sync) and `/jeeves:restore <host>` (copy a
  device's backup onto this machine and fix its machine-specific paths), with the commands `jeeves-init` and
  `jeeves-restore`.
- Windows: native Windows hosts are named `<host>-win`; the edit hook takes `C:\` paths; line endings stay LF
  (`.gitattributes`, no `core.autocrlf` on the data repo). Tests pass under Git Bash.
- Shared files whose names Windows or macOS can't hold are not taken, with a message saying why. The
  `.trash/` folders where Claude Code keeps removed skills are never copied.
- `/jeeves:update` covers only the shared files.
- MIT licence; install from GitHub (`claude plugin marketplace add WinuxNomacs/jeeves`); a test workflow for
  Linux, Windows and macOS.

## 0.1.0 (2026-11-16)

- First version: `jeeves-snapshot` and `jeeves-apply` with a three-way, per-device sync record; a
  SessionStart hook and an edit hook for `~/.claude/CLAUDE.md`; memories backed up per device.
- `/jeeves:update`: sync (merging diverged `main` and both-sides changes) or a preference change, then a
  secret scan (`jeeves-scan`) and a push; `jeeves-status` shows what is out of sync.
