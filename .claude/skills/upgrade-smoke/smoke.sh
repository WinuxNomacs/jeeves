#!/usr/bin/env bash
# Upgrade smoke test (see SKILL.md beside it): real Claude Code sessions on a scratch install, through an
# upgrade from a published release to a candidate.
#
#   smoke.sh <dir> <command> [arguments]
#
# Everything lives in <dir>: a scratch HOME (with its own Claude config, CLAUDE_CONFIG_DIR) for device a and
# one for device b, a local clone of this repo as the marketplace, scratch data repos and their bare remote.
# Every claude and Jeeves command runs under `env -i` with only the variables in X below, so nothing of the
# calling session (its plugin dirs, messaging socket, session id) and nothing of the real ~/.claude reaches
# it. Portable bash (macOS bash 3.2, Linux); python3 reads JSON.

D=${1:?usage: smoke.sh <dir> <command> [arguments]}
shift
cmd=${1:?usage: smoke.sh <dir> <command> [arguments]}
shift
case "$D" in /*) ;; *) D=$PWD/$D ;; esac
here=$(cd "${0%/*}" && pwd)
REPO=$(cd "$here/../../.." && pwd)

die() { echo "smoke: $*" >&2; exit 1; }
say() { echo "smoke: $*"; }

[ "$cmd" = init ] || { [ -f "$D/env" ] || die "$D holds no smoke test (run init first)"; . "$D/env"; }

# X <device> <program> [arguments]: runs a program as device a or b would, in its scratch environment.
X() {
  local dev=$1; shift
  env -i HOME="$D/home-$dev" PATH="$D/home-$dev/bin:/usr/local/bin:/usr/bin:/bin" USER="${USER:-smoke}" \
    LANG="${LANG:-C.UTF-8}" TERM=dumb TMPDIR="$D/tmp" \
    CLAUDE_CONFIG_DIR="$D/home-$dev/.claude" JEEVES_HOST="smoke-$dev" \
    JEEVES_KEYSTORE=file JEEVES_KEY_DIR="$D/home-$dev/keys" JEEVES_ASKPASS="$D/askpass" "$@"
}

# plugin_dir <device>: the installed version's folder, as Claude Code records it (an older one may stay in
# the cache while a session uses it, and after a rollback the highest version is not the installed one).
plugin_dir() {
  python3 -c '
import json, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception:
    sys.exit(0)
e = (d.get("plugins") or d).get("jeeves@jeeves")
e = e[0] if isinstance(e, list) else e
print((e or {}).get("installPath", ""))' "$D/home-$1/.claude/plugins/installed_plugins.json"
}

# cmd_dir <plugin dir>: where its commands are (bin/ before 2.1.0, scripts/ after).
cmd_dir() { if [ -d "$1/scripts" ] && [ ! -d "$1/bin" ]; then echo "$1/scripts"; else echo "$1/bin"; fi; }

# J <device> <jeeves-command> [arguments]: one of the installed version's commands.
J() {
  local dev=$1 c=$2 p; shift 2
  p=$(plugin_dir "$dev"); [ -n "$p" ] || die "device $dev has no Jeeves installed"
  X "$dev" "$(cmd_dir "$p")/$c" "$@"
}

# deadline <seconds> <pid>: SIGTERM the pid after that long, SIGKILL 10 s later (no `timeout` on macOS).
# Prints the watcher's PID.
deadline() {
  ( s=0; while kill -0 "$2" 2>/dev/null; do
      sleep 2; s=$((s + 2))
      if [ $s -ge "$1" ]; then kill -TERM "$2" 2>/dev/null; sleep 10; kill -KILL "$2" 2>/dev/null; exit; fi
    done ) >/dev/null 2>&1 &
  echo $!
}

# report <name>: reads one result object (JSON) on stdin; prints the outcome, usage and every permission
# denial (compare judges them against the old version's); exits 4 with no result.
report() {
  python3 -c '
import json, sys
name = sys.argv[1]
try:
    d = json.loads(sys.stdin.read())
except Exception as e:
    print("smoke: %s: no result: %s" % (name, e)); sys.exit(4)
u = d.get("usage") or {}
print("smoke: %s: %s, error=%s, turns=%s, %ss, tokens in=%s cache_read=%s cache_write=%s out=%s" % (
    name, d.get("subtype"), d.get("is_error"), d.get("num_turns"), (d.get("duration_ms") or 0) // 1000,
    u.get("input_tokens", 0), u.get("cache_read_input_tokens", 0), u.get("cache_creation_input_tokens", 0),
    u.get("output_tokens", 0)))
print("  result: " + (d.get("result") or "").strip().replace("\n", "\n          ")[:1500])
for x in d.get("permission_denials") or []:
    ti = x.get("tool_input") or {}
    what = ti.get("command") or ti.get("file_path") or json.dumps(ti)[:200]
    print("  DENIED %s: %s" % (x.get("tool_name"), what))' "$1"
}

# session <device> <name> <ext> <stdin> <claude arguments...>: starts claude in the scratch project, in the
# background, stdin from <stdin>, stdout in out/<name>.<ext>, stderr in out/<name>.err; its PID in SPID.
# The stdin redirect sits on the background list itself: bash gives a background list /dev/null otherwise.
# Not called in $(...): the session must be this shell's child, for wait.
session() {
  local dev=$1 name=$2 ext=$3 in=$4; shift 4
  (cd "$D/proj" && exec env -i HOME="$D/home-$dev" PATH="$D/home-$dev/bin:/usr/local/bin:/usr/bin:/bin" \
    USER="${USER:-smoke}" LANG="${LANG:-C.UTF-8}" TERM=dumb TMPDIR="$D/tmp" \
    CLAUDE_CONFIG_DIR="$D/home-$dev/.claude" JEEVES_HOST="smoke-$dev" JEEVES_KEYSTORE=file \
    JEEVES_KEY_DIR="$D/home-$dev/keys" JEEVES_ASKPASS="$D/askpass" "$CLAUDE_BIN" "$@" <"$in" >"$D/out/$name.$ext" 2>"$D/out/$name.err") &
  SPID=$!
}

# headless <device> <name> <claude arguments...>: one `claude -p ... --output-format json` to its end,
# under the deadline, then its report.
headless() {
  local dev=$1 name=$2 pid w rc; shift 2
  session "$dev" "$name" json /dev/null "$@" --output-format json
  pid=$SPID
  w=$(deadline "${SMOKE_DEADLINE:-900}" "$pid")
  wait "$pid"; rc=$?
  kill "$w" 2>/dev/null
  [ -s "$D/out/$name.json" ] || { say "$name: no output (exit $rc): $(head -3 "$D/out/$name.err")"; return 4; }
  report "$name" < "$D/out/$name.json"
}

# env_of <pid>: the process's environment, one variable a line (Linux /proc; elsewhere ps eww).
env_of() { tr '\0' '\n' < "/proc/$1/environ" 2>/dev/null || ps eww -o command= -p "$1" 2>/dev/null; }
# ours <pid> <name>: the PID recorded for session <name> is still that process, not a reused PID: a session
# (its environment names a scratch config here) or the session's stdin holder (sleep 86400, writing to its
# FIFO where /proc shows it).
ours() {
  local p=$1 name=$2 fd
  [ -n "$p" ] && kill -0 "$p" 2>/dev/null || return 1
  if [ "$(ps -o args= -p "$p" 2>/dev/null)" = "sleep 86400" ]; then
    fd=$(readlink "/proc/$p/fd/1" 2>/dev/null) || return 0
    [ "$fd" = "$D/out/$name.in" ]
    return
  fi
  env_of "$p" | grep -qF "CLAUDE_CONFIG_DIR=$D/home-"
}

# pin <ref> <sha>: points the scratch marketplace's entry at a published commit, as release step 9 does.
pin() {
  python3 -c '
import json, sys
p, ref, sha = sys.argv[1:]
m = json.load(open(p))
src = m["plugins"][0]["source"]
src["ref"], src["sha"] = ref, sha
open(p, "w").write(json.dumps(m, indent=2) + "\n")' "$D/market/.claude-plugin/marketplace.json" "$1" "$2" \
    || die "could not pin the marketplace"
  git -C "$D/market" -c user.name=smoke -c user.email=smoke@example.invalid commit -qam "smoke: pin $1" \
    || die "could not commit the pin"
}

# The isolation guard: what a scratch run must never change. Content: the canary (a random word in the
# scratch CLAUDE.md files) in the real CLAUDE.md, the real Jeeves state or the real data repo; paths: the
# scratch folder named in the real Jeeves state (a request on the real worker's queue, a record); the real
# record itself.
# The real config is CLAUDE_CONFIG_DIR when the caller sets it (never one inside the scratch folder).
guard_state() {
  local cfg=${CLAUDE_CONFIG_DIR:-$HOME/.claude} real repo
  case "$cfg" in "$D"/*) cfg=$HOME/.claude ;; esac
  real=$cfg/jeeves
  echo "config: $cfg"
  echo "record: $(cksum < "$real/data-repo" 2>/dev/null)"
  grep -rlF -e "$CANARY" -e "$D" "$real" 2>/dev/null | sed 's/^/real Jeeves state names the scratch: /'
  grep -lF "$CANARY" "$cfg/CLAUDE.md" 2>/dev/null | sed 's/^/real CLAUDE.md holds the canary: /'
  repo=$(head -1 "$real/data-repo" 2>/dev/null)
  if [ -n "$repo" ] && [ -d "$repo/.git" ]; then
    grep -rlF "$CANARY" --exclude-dir=.git "$repo" 2>/dev/null | sed 's/^/real data repo file holds the canary: /'
    git -C "$repo" log --all --since="$STARTED" -p 2>/dev/null | grep -qF "$CANARY" \
      && echo "real data repo history holds the canary"
  fi
  return 0
}

case "$cmd" in
  init)
    # init <old pin commit> [claude binary]: the scratch folders, the marketplace at the old release's pin.
    old=${1:?usage: init <commit in this repo whose marketplace pins the published release> [claude]}
    bin=${2:-${SMOKE_CLAUDE:-$(command -v claude)}}
    [ -x "$bin" ] || die "no claude binary at '$bin'"
    [ ! -e "$D" ] || [ -z "$(ls -A "$D" 2>/dev/null)" ] || die "$D is not empty"
    git -C "$REPO" cat-file -e "$old:.claude-plugin/marketplace.json" 2>/dev/null || die "no marketplace.json at $old"
    mkdir -p "$D/tmp" "$D/out" "$D/proj" || die "cannot create $D"
    for dev in a b; do
      mkdir -p "$D/home-$dev/bin" "$D/home-$dev/.claude"
      ln -s "$bin" "$D/home-$dev/bin/claude"
      printf '[user]\n\tname = Jeeves Smoke %s\n\temail = smoke-%s@example.invalid\n[init]\n\tdefaultBranch = main\n' \
        "$dev" "$dev" > "$D/home-$dev/.gitconfig"
    done
    git clone -q "$REPO" "$D/market" && git -C "$D/market" checkout -q -B smoke "$old" || die "cannot clone the marketplace"
    git init -q --bare "$D/remote.git" && git -C "$D/remote.git" symbolic-ref HEAD refs/heads/main \
      || die "cannot create the remote"
    git -C "$D/proj" init -q && echo "# scratch project" > "$D/proj/README.md"
    {
      printf 'CLAUDE_BIN=%q\nOLD_PIN=%q\n' "$bin" "$old"
      printf 'CANARY=%q\n' "smoke-canary-$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
      printf 'STARTED=%q\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    } > "$D/env"
    . "$D/env"
    guard_state > "$D/guard.before"
    say "ready in $D (claude: $("$bin" --version 2>/dev/null))"
    say "sign in once for each device: $0 $D login-cmd" ;;

  login-cmd)
    # The commands the user runs in their own terminal, one per device, then /login and /exit in each. The
    # same variables as X: the session's start-up hook runs Jeeves (without JEEVES_HOST it backed up as
    # this machine's own name, 2026-12-08).
    for dev in a b; do
      printf 'cd %q && env -i HOME=%q PATH=%q USER=%q LANG=%q TERM="$TERM" TMPDIR=%q CLAUDE_CONFIG_DIR=%q JEEVES_HOST=%q JEEVES_KEYSTORE=file JEEVES_KEY_DIR=%q JEEVES_ASKPASS=%q %q\n' \
        "$D/proj" "$D/home-$dev" "$D/home-$dev/bin:/usr/local/bin:/usr/bin:/bin" "${USER:-smoke}" \
        "${LANG:-C.UTF-8}" "$D/tmp" "$D/home-$dev/.claude" "smoke-$dev" "$D/home-$dev/keys" "$D/askpass" "$CLAUDE_BIN"
    done ;;

  signed-in)
    # signed-in <device>: a one-turn session answers.
    dev=${1:-a}
    out=$(headless "$dev" "signed-in-$dev" -p "Reply with the single word OK." --max-turns 1) \
      && case "$out" in *"error=False"*) say "device $dev is signed in"; exit 0 ;; esac
    die "device $dev is not signed in: $out" ;;

  guard)
    guard_state > "$D/guard.now"
    if diff "$D/guard.before" "$D/guard.now" >/dev/null; then say "guard: the real ~/.claude and data repo are untouched"
    else echo "smoke: GUARD FAILED, stop everything:" >&2; diff "$D/guard.before" "$D/guard.now" >&2; exit 9; fi ;;

  install)
    # install <device>: the marketplace as it is pinned now, the plugin, and the device's data repo (a new
    # one for a, a clone of the remote for b).
    dev=${1:?usage: install <a|b>}
    X "$dev" "$CLAUDE_BIN" plugin marketplace add "$D/market" 2>&1 | tail -1
    X "$dev" "$CLAUDE_BIN" plugin install jeeves@jeeves --config data_repo="$D/data-$dev" 2>&1 | tail -1
    p=$(plugin_dir "$dev"); [ -n "$p" ] && [ -d "$p" ] || die "no plugin folder after install"
    say "device $dev runs ${p##*/}"
    printf '# Scratch rules (%s)\n\n- Keep answers short.\n' "$CANARY" > "$D/home-$dev/.claude/CLAUDE.md"
    if [ "$dev" = a ]; then
      J a jeeves-init "$D/data-a" "$D/remote.git" || die "init failed"
    else
      git -C "$D/remote.git" rev-parse -q --verify refs/heads/main >/dev/null || die "the remote is empty: install a first"
      X b git clone -q "$D/remote.git" "$D/data-b" || die "clone for b failed"
    fi
    J "$dev" jeeves-status --data-repo "$D/data-$dev" >/dev/null 2>&1
    J "$dev" jeeves-snapshot || die "first snapshot failed"
    J "$dev" jeeves-push || die "first push failed" ;;

  run)
    # run <device> <name> <max turns> <prompt> [claude arguments]: one headless session in the scratch
    # project, default permission mode, no extra rules. Exits 3 when a Jeeves command was denied.
    dev=$1 name=$2 turns=$3 prompt=$4
    [ -n "$prompt" ] || die "usage: run <device> <name> <max turns> <prompt> [claude arguments]"
    shift 4
    headless "$dev" "$name" -p "$prompt" --permission-mode default --max-turns "$turns" "$@" ;;

  open)
    # open <device> <name>: a session that stays open (stream-json), for an update under it.
    dev=$1 name=$2
    [ -n "$name" ] || die "usage: open <device> <name>"
    rm -f "$D/out/$name.in"; mkfifo "$D/out/$name.in" || die "mkfifo failed"
    # A writer that never writes keeps the session's stdin open between messages.
    (exec sleep 86400 > "$D/out/$name.in") >/dev/null 2>&1 &
    echo $! > "$D/out/$name.holder"
    session "$dev" "$name" jsonl "$D/out/$name.in" -p --input-format stream-json --output-format stream-json \
      --verbose --permission-mode default --max-turns 30
    pid=$SPID
    echo "$pid" > "$D/out/$name.pid"
    say "session $name open (pid $pid)" ;;

  say)
    # say <name> <text>: one user turn to an open session; waits for its result line.
    name=$1 text=$2
    [ -p "$D/out/$name.in" ] || die "no open session $name"
    # A write to the FIFO with no reader would wait for ever.
    kill -0 "$(cat "$D/out/$name.pid")" 2>/dev/null || die "session $name ended: $(tail -3 "$D/out/$name.err")"
    n=$(grep -c '"type":"result"' "$D/out/$name.jsonl" 2>/dev/null)
    python3 -c 'import json,sys; print(json.dumps({"type":"user","message":{"role":"user","content":sys.argv[1]}}))' \
      "$text" > "$D/out/$name.in"
    s=0
    while [ "$(grep -c '"type":"result"' "$D/out/$name.jsonl" 2>/dev/null)" -le "${n:-0}" ]; do
      kill -0 "$(cat "$D/out/$name.pid")" 2>/dev/null || die "session $name ended: $(tail -3 "$D/out/$name.err")"
      sleep 3; s=$((s + 3)); [ $s -lt "${SMOKE_DEADLINE:-900}" ] || die "session $name gave no result in time"
    done
    grep '"type":"result"' "$D/out/$name.jsonl" | tail -1 | report "$name" ;;

  close)
    # close <name>: ends an open session (its stdin closes) and waits for it.
    name=$1
    p=$(cat "$D/out/$name.holder" 2>/dev/null) && ours "$p" "$name" && kill "$p" 2>/dev/null
    p=$(cat "$D/out/$name.pid" 2>/dev/null)
    s=0; while ours "$p" "$name" && [ $s -lt 30 ]; do sleep 1; s=$((s + 1)); done
    if ours "$p" "$name"; then kill -TERM "$p"; sleep 5; ours "$p" "$name" && kill -KILL "$p" 2>/dev/null; fi
    rm -f "$D/out/$name.in" "$D/out/$name.holder" "$D/out/$name.pid"
    say "session $name closed" ;;

  pin) pin "${1:?usage: pin <ref> <sha>}" "${2:?usage: pin <ref> <sha>}"; say "marketplace pinned to $1 ($2)" ;;

  update)
    # update <device>: as installs update: the marketplace, then the plugin.
    dev=${1:?usage: update <a|b>}
    X "$dev" "$CLAUDE_BIN" plugin marketplace update jeeves 2>&1 | tail -1
    X "$dev" "$CLAUDE_BIN" plugin update jeeves@jeeves 2>&1 | tail -1
    p=$(plugin_dir "$dev"); say "device $dev runs ${p##*/}" ;;

  J) dev=$1; shift; J "$dev" "$@" ;;

  state)
    # state: what the old release leaves behind on a device in use: an encrypted data repo (unlocked on
    # both), an incoming skill from b held on a, background updates on for a (due after a short session).
    printf '#!/bin/sh\necho %s\n' "scratch-$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')" > "$D/askpass"
    chmod 700 "$D/askpass"
    J a jeeves-encrypt on --key-file || die "encrypt on failed"
    J a jeeves-cleanup --all >/dev/null || die "cleanup --all after encrypting failed"
    J b jeeves-snapshot >/dev/null; J b jeeves-encrypt unlock --key-file || die "unlock on b failed"
    mkdir -p "$D/home-b/.claude/skills/smoke-skill"
    printf -- '---\nname: smoke-skill\ndescription: a skill device b wrote\n---\nSay hello.\n' \
      > "$D/home-b/.claude/skills/smoke-skill/SKILL.md"
    J b jeeves-snapshot && J b jeeves-push || die "b's skill did not reach the remote"
    J a jeeves-snapshot
    J a jeeves-apply --show 2>&1 | grep -q 'smoke-skill' && say "a holds b's skill" || die "a does not hold b's skill"
    # Background updates stay off: the interval counts per session, so every new headless session's first
    # reply would start a run (about 124,000 tokens each). auto-once turns them on for its one run.
    J a jeeves-auto on >/dev/null && J a jeeves-auto off || die "auto on/off failed"
    printf 'min_new_chars = 200\n' >> "$D/home-a/.claude/jeeves/auto.conf" ;;

  auto-once)
    # auto-once <name>: one background run, started by a short session's Stop hook; waits for it to end.
    name=${1:?usage: auto-once <name>}
    J a jeeves-auto on >/dev/null || die "auto on failed"
    "$0" "$D" run a "$name" 3 "In about 150 words, explain why tests run before a commit. Use no tools." >/dev/null
    J a jeeves-auto off >/dev/null
    sleep 5; s=0
    while [ -e "$D/home-a/.claude/jeeves/auto/run.lock" ] && [ $s -lt 1000 ]; do sleep 10; s=$((s + 10)); done
    [ ! -e "$D/home-a/.claude/jeeves/auto/run.lock" ] || die "the background run did not end in time"
    tail -1 "$D/home-a/.claude/jeeves/auto/log" 2>/dev/null ;;

  compare)
    # compare <old run> <new run>: the new run's permission denials that the old one did not have, with the
    # version's folder, bin/ or scripts/, and the scratch folder written alike. Exit 3 when there are any.
    python3 -c '
import json, re, sys
D, old, new = sys.argv[1:]
def kinds(name):
    d = json.load(open("%s/out/%s.json" % (D, name)))
    out = set()
    for x in d.get("permission_denials") or []:
        ti = x.get("tool_input") or {}
        w = str(ti.get("command") or ti.get("file_path") or json.dumps(ti))
        w = re.sub(re.escape(D) + r"/home-[ab]/\.claude/plugins/cache/jeeves/jeeves/[0-9.]+/(bin|scripts)/", "<cmd>/", w)
        w = re.sub(re.escape(D) + r"/home-[ab]/\.claude/plugins/cache/jeeves/jeeves/[0-9.]+/", "<plugin>/", w)
        w = re.sub(r"\"?\$\{CLAUDE_PLUGIN_ROOT\}/(bin|scripts)/", "<cmd>/", w).replace(D, "<D>")
        w = re.sub(r"(^|[;&|] *)jeeves-", r"\1<cmd>/jeeves-", w)
        out.add((x.get("tool_name"), w))
    return out
o, n = kinds(old), kinds(new)
for t, w in sorted(n - o):
    print("smoke: NEW DENIAL %s: %s" % (t, w))
for t, w in sorted(o - n):
    print("smoke: gone: %s: %s" % (t, w))
print("smoke: compare %s -> %s: %d new, %d gone, %d alike" % (old, new, len(n - o), len(o - n), len(n & o)))
sys.exit(3 if n - o else 0)' "$D" "${1:?usage: compare <old run> <new run>}" "${2:?usage: compare <old run> <new run>}" ;;

  check)
    # check <device> [--no-bin]: the installed copy is the signed release, git's filter runs it, and
    # (--no-bin) it has no bin/ and passes --strict.
    dev=${1:?usage: check <a|b> [--no-bin]}; p=$(plugin_dir "$dev"); c=$(cmd_dir "$p"); bad=0
    # The first command of a new version points git's filter at its own jeeves-crypt.
    J "$dev" jeeves-snapshot >/dev/null 2>&1
    X "$dev" bash "$c/jeeves-verify" --trust >/dev/null 2>&1
    if X "$dev" bash "$c/jeeves-verify" 2>&1 | tail -1 | grep -q verified; then say "verify: passes"
    else say "FAIL verify"; bad=1; fi
    for x in "$p"/dist/jeeves-*; do [ -x "$x" ] || { say "FAIL not executable: $x"; bad=1; }; done
    f=$(git -C "$D/data-$dev" config filter.jeeves.clean 2>/dev/null)
    if [ -n "$f" ]; then
      case "$f" in *"$c/jeeves-crypt"*) say "crypt filter: runs $c/jeeves-crypt" ;;
        *) say "FAIL crypt filter names $f"; bad=1 ;; esac
      if X "$dev" git -C "$D/data-$dev" log -p -1 >/dev/null 2>&1; then say "git log -p: runs"
      else say "FAIL git log -p"; bad=1; fi
    fi
    if [ "$2" = --no-bin ]; then
      if [ ! -e "$p/bin" ]; then say "no bin/"; else say "FAIL bin/ exists"; bad=1; fi
      if X "$dev" "$CLAUDE_BIN" plugin validate --strict "$p/.claude-plugin/plugin.json" >"$D/out/strict.txt" 2>&1
      then say "validate --strict: clean"; else say "FAIL validate --strict (see $D/out/strict.txt)"; bad=1; fi
    fi
    exit $bad ;;

  cleanup)
    # Stops what the scratch sessions started, each by its own PID after checking its environment names
    # this scratch config, then removes the folder. Never by name or pattern.
    for f in "$D"/out/*.holder "$D"/out/*.pid; do
      [ -f "$f" ] || continue
      p=$(cat "$f"); name=${f##*/}; name=${name%.*}
      if ours "$p" "$name"; then kill -TERM "$p"; say "stopped $p (${f##*/})"
      elif kill -0 "$p" 2>/dev/null; then say "left $p alone (${f##*/}): no longer the scratch session's process"; fi
    done
    for dev in a b; do
      for lock in "$D/home-$dev/.claude/jeeves/queue/worker.lock" "$D/home-$dev/.claude/jeeves/auto/run.lock"; do
        p=$(head -1 "$lock" 2>/dev/null | tr -cd 0-9); [ -n "$p" ] || continue
        kill -0 "$p" 2>/dev/null || continue
        if env_of "$p" | grep -qF "CLAUDE_CONFIG_DIR=$D/home-$dev/.claude"; then
          say "stopping $p: $(ps -o args= -p "$p" | cut -c1-120)"
          kill -TERM "$p"; s=0; while kill -0 "$p" 2>/dev/null && [ $s -lt 15 ]; do sleep 1; s=$((s + 1)); done
          kill -0 "$p" 2>/dev/null && kill -KILL "$p"
        else
          say "left $p alone: its environment does not name this scratch config"
        fi
      done
    done
    "$0" "$D" guard || exit 9
    rm -rf "${D:?}" && say "removed $D" ;;

  *) die "unknown command $cmd" ;;
esac
