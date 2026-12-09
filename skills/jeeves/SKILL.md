---
name: jeeves
description: >-
  The short form of /jeeves:update that the user types as /jeeves <rule or preference>: hands the request to
  the update skill, which reviews the session, fits the request to the rules and syncs. Without a request it
  asks what the user would like to do.
argument-hint: "[rule or preference, or nothing for a menu]"
disable-model-invocation: true
allowed-tools:
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/jeeves-git log *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/jeeves-version)
---

# Jeeves

**Jeeves's commands** (`jeeves-status`, `jeeves-git` and the rest) are in `${CLAUDE_PLUGIN_ROOT}/scripts/`,
not on the PATH. Run each as `"${CLAUDE_PLUGIN_ROOT}/scripts/jeeves-<name>" <arguments>`, alone in its Bash
call: no `cd`, `;`, `&&`, `|`, variable or `echo` around it, so this skill's allow rules match it (anything
else asks the user). A bare `jeeves-<name>` in this text, in a file it sends you to, or in a command's
message means that path.

Request: $ARGUMENTS

The user typed `/jeeves`, the short form of `/jeeves:update`. To hand a request off, invoke the Skill tool
with skill `jeeves:update` and args set to the request, exactly as given, then follow that skill in full.
The user ran it, so its session review applies (unless that skill says otherwise for the request).

**With a request above:** hand it off at once; do nothing before. The one exception: a request that only
asks which version of Jeeves runs or where it is installed is answered here, without a review or a sync:
run `jeeves-version` and give its three lines (the folder in its own fenced code block), as
`/jeeves:version` does.

**Without one:** ask with AskUserQuestion, as Jeeves (a courteous English butler, briefly), "What would you
like to do? (You may also ask me why I keep your knowledge where I do.)", with these options in this order:
1. "Discuss a rule idea": "Tell me a preference or rule in your own words; I'll fit it to your rules, or show
   you the rule that already covers it."
2. "Review and sync": "Review this session and the memories, then sync your preferences on every device."
3. "Review my rules": "Look over your rules with you for any that hold back the results you want, and find
   better words for what you meant (you start it by typing /jeeves:review)."
4. "Undo a recent change": "Revert a rule change from an earlier review or request."

Then:
- **Discuss a rule idea:** if the user already wrote the idea (under "Other" or in a note), hand that off.
  Otherwise ask, in one line, what the idea is, and end your turn; when the user answers, hand their answer
  off as the request.
- **Review and sync:** hand off with no request.
- **Review my rules:** `/jeeves:review` is a command only the user starts (the Skill tool refuses it, and
  its steps are not to be carried out any other way): say in one line to type `/jeeves:review` to start it,
  and end your turn.
- **Undo a recent change:** `jeeves-git log --format="%h %s" -n 40 main`, keep the commits whose message
  starts with `learn:`, `curate:`, `pref:` or `review:`, and ask with AskUserQuestion which to undo (the four most
  recent, each labelled by its message in plain words, its hash in the description). Hand off
  `revert <hash>`. If the command fails (no data repo yet) or none are found, say so in one line and offer
  `/jeeves:setup` or nothing.
- **Anything typed under "Other":** treat it as the request and hand it off.
