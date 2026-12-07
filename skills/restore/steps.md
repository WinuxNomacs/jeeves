# Jeeves: restore steps

Followed by `/jeeves:restore` and by `/jeeves:setup` (step 4); speak as the skill that read this file says.
The host to restore from is the one that skill gives.

1. Run `jeeves-status` (the skill that read this file has recorded the data repo already) and note its
   `datarepo` line; if it says Jeeves is not set up on this machine yet (or that its data repo is no longer recorded), stop and point the user to `/jeeves:setup`. Commands
   find the data repo on their own: run each `jeeves-` command by its path, alone (as the skill that sent you here says), and git in the data
   repo as `jeeves-git <arguments>`, never with a `cd` into it.
2. `jeeves-restore` prints this host's name and the hosts with a backup. Without a host given (the
   argument of `/jeeves:restore`, or the host chosen in `/jeeves:setup`), ask which one. Only projects that
   exist on this machine (`~/.claude/projects/<key>/`) get their memories; say so before restoring, and
   that a memory file both hold, each project's `MEMORY.md` index included, is replaced by the backup's
   copy (the one here is saved first): a memory only this machine has stays, but drops out of a replaced
   index.
3. `jeeves-restore <host>`. It saves every file it replaces under `.sync-state/overwritten/<time>/` and
   never commits.
4. Report which projects' memories were restored, which were not (no such project here), and where the
   replaced copies were saved; new sessions read the restored memories. Name each project whose
   `MEMORY.md` was replaced while it had memories of its own, so their lines can be added back from the
   saved copy. The next snapshot backs this
   machine up under its own `hosts/<this host>/`.
