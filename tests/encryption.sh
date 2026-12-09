# Tests: encryption. Sourced by tests/run.sh.

# ---- Encryption (age built in; the age command line, where installed, cross-checks the files) ----

PASS="correct horse battery staple"
# This device encrypts: a key file store, and a dialog stand-in that answers $PASS (or what $W/answers says,
# one line per question).
crypt_env() {
  export JEEVES_KEYSTORE=file JEEVES_KEY_DIR=$W/keys JEEVES_ASKPASS=$W/askpass
  cat > "$W/askpass" <<END
#!/bin/sh
f="$W/answers"
if [ -s "\$f" ]; then line=\$(head -1 "\$f"); sed 1d "\$f" > "\$f.t"; mv "\$f.t" "\$f"
  case "\$line" in cancel) exit 1 ;; nodialog) exit 3 ;; esac; echo "\$line"
else echo "$PASS"; fi
END
  chmod +x "$W/askpass"
}
encrypt() { "$SRC/scripts/jeeves-encrypt" "$@"; }

t_a_corrupted_cache_entry_is_dropped_never_served() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  for c in "$R"/.git/jeeves/clean/*; do echo "not ciphertext" > "$c"; done
  key=$(cat "$W/keys/$(cat "$R/recipient")")
  touch "$R/home/CLAUDE.md"; git -C "$R" update-index --really-refresh >/dev/null 2>&1
  JEEVES_AGE_KEY=$key git -C "$R" add --renormalize home/CLAUDE.md
  check "the staged file is real ciphertext" bash -c 'git -C "$1" cat-file blob :home/CLAUDE.md | head -c 21 | grep -q age-encryption.org/v1' _ "$R"
  check "and opens to the plain text" grep -qx "rules v1" <<< "$(git -C "$R" cat-file --textconv :home/CLAUDE.md 2>/dev/null || JEEVES_AGE_KEY=$key "$SRC/scripts/jeeves-crypt" textconv <(git -C "$R" cat-file blob :home/CLAUDE.md))"
}

t_a_key_store_that_refuses_and_a_mismatched_identity_change_nothing() {
  crypt_env; snap >/dev/null; n=$(commits)
  case "$OSTYPE" in msys*|cygwin*) ;; *)
    mkdir -p "$W/keys"; chmod 500 "$W/keys"
    if ! ( : > "$W/keys/probe" ) 2>/dev/null; then
      out=$(encrypt on); rc=$?
      check "a store that refuses: said, exit 1" bash -c '[ $2 = 1 ] && grep -q "could not keep the key" <<< "$1"' _ "$out" $rc
      check "and nothing changed" bash -c '[ ! -e "$1/recipient" ] && [ ! -e "$1/identity.age" ] && [ "$(git -C "$1" rev-list --count HEAD)" = "$2" ]' _ "$R" "$n"
    fi
    chmod 700 "$W/keys" ;;
  esac
  encrypt on >/dev/null; encrypt lock >/dev/null
  git -C "$R" show HEAD:identity.age > "$W/identity.saved"
  # identity.age for another key, sealed with the same passphrase.
  printf '%s\n%s\n' "$PASS" "$PASS" > "$W/answers"
  ( export JEEVES_DATA=$W/other-repo; git init -q -b main "$W/other-repo"; cd "$W/other-repo" && git commit -q --allow-empty -m x && "$SRC/scripts/jeeves-encrypt" on >/dev/null 2>&1 )
  cp "$W/other-repo/identity.age" "$R/identity.age"
  out=$(encrypt unlock); rc=$?
  check "an identity.age for another key is refused" bash -c '[ $2 = 1 ] && grep -q "does not match the recipient file" <<< "$1"' _ "$out" $rc
  check "the device stays locked" grep -q "^encryption	locked" <<< "$(encrypt status)"
  cp "$W/identity.saved" "$R/identity.age"
}

# jeeves-encrypt through each step and misstep in turn (a short passphrase, a cancel, no dialog, two
# passphrases that differ, a repeat, a wrong passphrase, an unknown subcommand): every message and exit
# status, the random parts (recipients) and the paths set aside.
encrypt_steps() {
  {
    encrypt_run status; encrypt_run passphrase; encrypt_run lock
    printf 'short\n' > "$W/answers"; encrypt_run on
    printf 'cancel\n' > "$W/answers"; encrypt_run on
    printf 'nodialog\n' > "$W/answers"; encrypt_run on
    printf '%s\n%s\n' "$PASS" "another passphrase" > "$W/answers"; encrypt_run on
    rm -f "$W/answers"; encrypt_run on; encrypt_run status; encrypt_run on
    encrypt_run lock; encrypt_run status; encrypt_run passphrase
    printf 'wrong passphrase\n' > "$W/answers"; encrypt_run unlock
    rm -f "$W/answers"; encrypt_run unlock; encrypt_run unlock; encrypt_run status
    printf 'a new passphrase here\na new passphrase here\n' > "$W/answers"; encrypt_run passphrase
    encrypt_run bogus
  } 2>&1 | sed -e 's/age1[0-9a-z]*/<recipient>/g' -e 's/^\(jeeves encrypt:   JEEVES_DATA=\).*/\1.../' \
    -e 's/^\(jeeves encrypt: locked: .*key store\) (the files in .*/\1/'
}
encrypt_run() { "$SRC/scripts/jeeves-encrypt" "$@"; echo "rc=$?"; }
t_encrypt_answers_each_step_and_misstep() {
  crypt_env; snap >/dev/null
  want='encryption	off
keystore	file
rc=0
jeeves encrypt: the data repo is not encrypted
rc=1
jeeves encrypt: the data repo is not encrypted
rc=1
jeeves encrypt: the passphrase is shorter than 12 characters; nothing changed
rc=1
jeeves encrypt: cancelled; nothing changed
rc=1
jeeves encrypt: no password dialog can be shown here; in your own terminal, run:
jeeves encrypt:   JEEVES_DATA=...
rc=3
jeeves encrypt: the two passphrases differ; nothing changed
rc=1
jeeves encrypt: encrypted 4 files and committed; this device is unlocked (key in its file store)
rc=0
encryption	unlocked
keystore	file
rc=0
jeeves encrypt: the data repo is already encrypted
rc=1
jeeves encrypt: locked: the key is no longer in this device'"'"'s key store
rc=0
encryption	locked
keystore	file
rc=0
jeeves encrypt: this device is locked: run /jeeves:encryption first
rc=1
jeeves encrypt: wrong passphrase; nothing changed
rc=1
jeeves encrypt: unlocked: the key is in this device'"'"'s file store
rc=0
jeeves encrypt: this device is already unlocked
rc=0
encryption	unlocked
keystore	file
rc=0
jeeves encrypt: new passphrase set and committed; the key is unchanged, so other devices stay unlocked
rc=0
usage: jeeves-encrypt status | lock | on | unlock | passphrase [--terminal]; on and unlock also take --key-file
rc=2'
  got=$(encrypt_steps)
  check "each step says what happened, with its exit status" [ "$got" = "$want" ]
  [ "$got" = "$want" ] || diff <(printf '%s\n' "$want") <(printf '%s\n' "$got")
}
is_encrypted_blob() { [ "$(git -C "$1" cat-file -p "$2" | head -c 21)" = "age-encryption.org/v1" ]; }
# Device B: its own ~/.claude, key store and a clone of the remote. Run a command as B with: as_b <cmd>.
as_b() { JEEVES_HOST=hostb CLAUDE_HOME=$W/claudeB JEEVES_DATA=$W/repoB JEEVES_KEY_DIR=$W/keysB "$@"; }
device_b() { mkdir -p "$W/claudeB"; git clone -q -c core.autocrlf=false "$W/remote.git" "$W/repoB" 2>/dev/null; }

t_a_pushed_commit_that_drops_encryption_is_refused() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  git -C "$R" push -q origin main 2>/dev/null
  check "the device marks the data repo as encrypted" [ -s "$R/.git/jeeves/encrypted" ]
  # Someone else who can push turns encryption off on origin.
  git clone -q "$W/remote.git" "$W/attacker" 2>/dev/null
  ( cd "$W/attacker" && git rm -q recipient identity.age && echo '* -text' > .gitattributes \
    && git -c user.name=x -c user.email=x@x.invalid commit -qam "drop encryption" && git push -q origin main ) 2>/dev/null
  out=$(snap)
  check "the snapshot refuses to take it and says why" grep -q "turns the data repo's encryption off" <<< "$out"
  check "main still holds the recipient" git -C "$R" cat-file -e HEAD:recipient
  echo "SECRET-PLAIN-NOTE" >> "$W/claude/CLAUDE.md"; snap >/dev/null
  check "a later change is still stored encrypted" is_encrypted_blob "$R" HEAD:home/CLAUDE.md
  out=$("$SRC/scripts/jeeves-merge" origin -m "take it" 2>&1); rc=$?
  check "jeeves-merge origin refuses it too" bash -c '[ $2 = 1 ] && grep -q "turns the data repo.s encryption off" <<< "$1"' _ "$out" $rc
  # The same commit taken by hand: the scan still refuses plain text.
  git -C "$R" -c core.autocrlf=false reset -q --hard origin/main
  check "(the downgrade is now on main, as if taken by hand)" bash -c '! git -C "$1" cat-file -e HEAD:recipient 2>/dev/null' _ "$R"
  echo "SECRET-PLAIN-2" >> "$W/claude/CLAUDE.md"; snap >/dev/null
  "$SRC/scripts/jeeves-scan" >/dev/null 2>&1; rc=$?
  check "and if it was taken anyway, the scan refuses what is no longer encrypted" [ $rc != 0 ]
}

t_encrypt_on_keeps_files_encrypted_in_git_and_plain_in_the_working_tree() {
  crypt_env; snap >/dev/null; n=$(commits)
  out=$(encrypt on); rc=$?
  check "encrypt on succeeds" [ $rc = 0 ]
  check "says how many files it encrypted" grep -q "encrypted 4 files and committed" <<< "$out"
  check "one commit" [ "$(commits)" = $((n + 1)) ]
  check "CLAUDE.md stored encrypted" is_encrypted_blob "$R" HEAD:home/CLAUDE.md
  check "the host backup stored encrypted" is_encrypted_blob "$R" HEAD:hosts/testhost/settings.json
  check "the working tree is plain" grep -qx "rules v1" "$R/home/CLAUDE.md"
  check "recipient and identity.age committed" bash -c 'git -C "$1" cat-file -e HEAD:recipient && git -C "$1" cat-file -e HEAD:identity.age' _ "$R"
  check "identity.age is passphrase-encrypted" git -C "$R" grep -q "BEGIN AGE ENCRYPTED FILE" HEAD -- identity.age
  check "the key is in the store" grep -q "^AGE-SECRET-KEY-" "$W/keys/$(cat "$R/recipient")"
  check "the passphrase is stored nowhere" bash -c '! grep -rqF "$1" "$2/.git" "$2/identity.age" "$3"' _ "$PASS" "$R" "$W/keys"
  check "the data repo is clean" [ -z "$(git -C "$R" status --porcelain)" ]
  check "a snapshot then has nothing to do" [ -z "$(snap)" ]
  check "scan passes" "$SRC/scripts/jeeves-scan" >/dev/null
  check "status says unlocked" grep -q "^encryption	unlocked" <<< "$(encrypt status)"
  echo "rules v2" > "$W/claude/CLAUDE.md"; snap >/dev/null
  check "a later change is stored encrypted" is_encrypted_blob "$R" HEAD:home/CLAUDE.md
  check "git log -p shows the plain text" grep -q "^+rules v2" <<< "$(git -C "$R" log -1 -p)"
}

t_encrypt_on_refuses_a_short_or_mismatched_passphrase_or_a_cancel() {
  crypt_env; snap >/dev/null; n=$(commits)
  echo "short" > "$W/answers"
  check "a short passphrase is refused" grep -q "shorter than 12" <<< "$(encrypt on 2>&1)"
  printf '%s\n' "$PASS" "something else entirely" > "$W/answers"
  check "two different passphrases are refused" grep -q "differ" <<< "$(encrypt on 2>&1)"
  echo cancel > "$W/answers"
  check "a cancelled dialog changes nothing" grep -q "cancelled" <<< "$(encrypt on 2>&1)"
  echo nodialog > "$W/answers"
  out=$(encrypt on 2>&1); rc=$?
  check "no dialog: exit 3" [ $rc = 3 ]
  check "no dialog: says what to run in a terminal" grep -q "jeeves-encrypt' on --terminal" <<< "$out"
  check "no commit" [ "$(commits)" = "$n" ]
  check "no recipient" [ ! -e "$R/recipient" ]
  check "no key stored" [ -z "$(ls "$W/keys" 2>/dev/null)" ]
}

t_a_locked_clone_refuses_to_sync_until_unlocked() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  device_b; echo "rules v1" > "$W/claudeB/CLAUDE.md"
  out=$(as_b snap); rc=$?
  check "snapshot says locked" grep -q "locked: run /jeeves:encryption" <<< "$out"
  check "snapshot exits 1" [ $rc = 1 ]
  as_b snap --hook >/dev/null; check "hook mode exits 0" [ $? = 0 ]
  check "apply refuses" grep -q "locked" <<< "$(as_b apply)"
  check "the encrypted files were not installed" grep -qx "rules v1" "$W/claudeB/CLAUDE.md"
  echo "a wrong passphrase" > "$W/answers"
  out=$(as_b encrypt unlock); rc=$?
  check "a wrong passphrase is refused" grep -q "wrong passphrase" <<< "$out"
  check "still locked" grep -q "^encryption	locked" <<< "$(as_b encrypt status)"
  check "unlock succeeds" grep -q "unlocked" <<< "$(as_b encrypt unlock)"
  check "the clone's files are now plain" grep -qx "rules v1" "$W/repoB/home/CLAUDE.md"
  check "the clone is clean" [ -z "$(git -C "$W/repoB" status --porcelain)" ]
  check "the agent is offered for install" grep -q "agents/a.md" <<< "$(as_b snap)"
  as_b apply_all >/dev/null
  check "apply installs the plain agent" grep -qx "agent v1" "$W/claudeB/agents/a.md"
}

t_a_locked_device_does_not_take_another_devices_encryption() {
  crypt_env; snap >/dev/null; device_b; echo "rules v1" > "$W/claudeB/CLAUDE.md"; as_b snap >/dev/null
  encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  before=$(git -C "$W/repoB" rev-parse HEAD)
  out=$(as_b snap)
  check "says another device encrypted it" grep -q "another device encrypted the data repo" <<< "$out"
  check "B's main did not move" [ "$(git -C "$W/repoB" rev-parse HEAD)" = "$before" ]
  check "B's files are still plain" grep -qx "rules v1" "$W/repoB/home/CLAUDE.md"
  as_b encrypt unlock >/dev/null
  as_b snap >/dev/null
  check "after unlocking, B takes it" [ -s "$W/repoB/recipient" ]
  check "and its files are plain" grep -qx "rules v1" "$W/repoB/home/CLAUDE.md"
  check "and clean" [ -z "$(git -C "$W/repoB" status --porcelain)" ]
}

t_a_key_missing_from_the_store_stops_the_pull_and_says_so() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  device_b; as_b encrypt unlock >/dev/null
  echo "rules v2" > "$W/claude/CLAUDE.md"; snap >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  rm -f "$W/keysB"/*
  before=$(git -C "$W/repoB" rev-parse HEAD)
  check "says the key is not in the store" grep -q "not in this device's key store" <<< "$(as_b snap)"
  check "main did not move" [ "$(git -C "$W/repoB" rev-parse HEAD)" = "$before" ]
  check "status says locked, so /jeeves:encryption offers Unlock" grep -q "^encryption	locked" <<< "$(as_b encrypt status)"
  as_b encrypt unlock >/dev/null
  check "unlocking puts the key back" grep -q "^encryption	unlocked" <<< "$(as_b encrypt status)"
  check "and the pull goes on" bash -c '! grep -q "not in this device" <<< "$1"' _ "$(as_b snap)"
}

t_a_failing_encryption_never_commits_plain_text() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; n=$(commits)
  echo "rules v2" > "$W/claude/CLAUDE.md"
  out=$(JEEVES_TEST_CRYPT_FAIL='*' snap); rc=$?
  check "says it could not record" grep -q "could not record" <<< "$out"
  check "exit 1" [ $rc = 1 ]
  check "no commit" [ "$(commits)" = "$n" ]
  check "no plain text in any commit" bash -c '! git -C "$1" log -p --no-textconv --all | grep -q "rules v2"' _ "$R"
  out=$(PATH=$(dirname "$(command -v git)"):/usr/bin:/bin JEEVES_AGE=/nonexistent/age snap); rc=$?
  check "age is built in: no age command is needed" bash -c '[ $2 = 0 ] && grep -q "committed CLAUDE.md" <<< "$1"' _ "$out" $rc
}

t_a_failed_record_is_taken_by_the_next_snapshot() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; n=$(commits)
  echo "rules v2" > "$W/claude/CLAUDE.md"
  JEEVES_TEST_CRYPT_FAIL='*' snap >/dev/null
  check "nothing recorded while encryption fails" [ "$(commits)" = "$n" ]
  out=$(snap); rc=$?
  check "the next snapshot records it" [ "$(commits)" = $((n + 1)) ] && [ $rc = 0 ]
  check "stored encrypted" is_encrypted_blob "$R" HEAD:home/CLAUDE.md
  check "clean afterwards" [ -z "$(git -C "$R" status --porcelain)" ]
  echo "hand edit" > "$R/home/agents/a.md"
  check "a change that is not its own still stops it" grep -q "uncommitted changes" <<< "$(snap)"
}

t_key_file_changes_the_store_only_once_the_key_is_kept() {
  crypt_env; snap >/dev/null
  printf 'cancel\n' > "$W/answers"; encrypt on --key-file >/dev/null
  check "a cancelled on --key-file leaves no store choice behind" [ ! -e "$R/.git/jeeves/keystore" ]
  echo secret-service > "$R/.git/jeeves/keystore"
  printf 'cancel\n' > "$W/answers"; encrypt on --key-file >/dev/null
  check "nor changes the one there was" grep -qx secret-service "$R/.git/jeeves/keystore"
  rm -f "$R/.git/jeeves/keystore" "$W/answers"
  out=$(encrypt passphrase --key-file 2>&1); rc=$?
  check "passphrase takes no --key-file" bash -c '[ $1 = 2 ] && grep -q usage <<< "$2"' _ $rc "$out"
  check "and changes nothing" [ ! -e "$R/.git/jeeves/keystore" ]
  encrypt on --key-file >/dev/null
  check "a successful on --key-file keeps the file store" grep -qx file "$R/.git/jeeves/keystore"
}

t_a_changed_recipient_gets_nothing_encrypted_to_it() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  # Another device (or anyone who can push) puts a recipient of their own in place.
  git clone -q --no-checkout "$W/remote.git" "$W/other" 2>/dev/null
  rec=age1724xyqje594ksae9l2y54frpmg62vaw3uj8clxsdes8pdr4rgukqjy5k2m # a throwaway key's recipient (its key was not kept)
  blob=$(printf '%s\n' "$rec" | git -C "$W/other" hash-object -w --stdin)
  git -C "$W/other" read-tree origin/main 2>/dev/null || git -C "$W/other" read-tree HEAD
  git -C "$W/other" update-index --cacheinfo "100644,$blob,recipient"
  git -C "$W/other" -c core.autocrlf=false commit -qm "planted recipient" && git -C "$W/other" push -q origin main 2>/dev/null
  echo "rules v2" > "$W/claude/CLAUDE.md"
  out=$(snap 2>&1)
  check "nothing of this device's is committed on top" bash -c '! git -C "$1" log --format=%s origin/main..main | grep -q .' _ "$R"
  check "the new text is in no commit" bash -c '! git -C "$1" log -p --all --no-textconv | grep -q "rules v2"' _ "$R"
}

t_no_hook_sees_the_key() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  mkdir -p "$W/globalhooks"
  for h in "$R/.git/hooks/pre-commit" "$W/globalhooks/pre-commit" "$W/globalhooks/post-commit"; do
    printf '#!/bin/sh\necho "ran key=${JEEVES_AGE_KEY:+set}" >> "%s"\nexit 0\n' "$W/hooklog" > "$h"; chmod +x "$h"
  done
  echo "rules v2" > "$W/claude/CLAUDE.md"
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0="$W/globalhooks" snap >/dev/null
  check "the snapshot committed" grep -qx "rules v2" "$R/home/CLAUDE.md"
  check "no hook ran, neither the data repo's nor a global one" [ ! -e "$W/hooklog" ]
}

t_a_failed_encrypt_on_leaves_nothing_behind_and_a_retry_works() {
  crypt_env; snap >/dev/null; n=$(commits)
  printf '#!/bin/sh\nexit 1\n' > "$R/.git/hooks/pre-commit"; chmod +x "$R/.git/hooks/pre-commit"
  out=$(JEEVES_TEST_HOOKS=$R/.git/hooks encrypt on); rc=$?
  check "a failed commit: exit 1, nothing changed" bash -c '[ $1 = 1 ] && grep -q "commit failed, so nothing changed" <<< "$2"' _ $rc "$out"
  check "no recipient, clean, no commit" bash -c '[ ! -e "$1/recipient" ] && [ -z "$(git -C "$1" status --porcelain)" ]' _ "$R"
  check "status says off" grep -q "^encryption	off" <<< "$(encrypt status)"
  rm "$R/.git/hooks/pre-commit"
  # Encryption that fails on one file, after encrypting the others (and caching their ciphertext).
  JEEVES_TEST_CRYPT_FAIL="agent v1" encrypt on >/dev/null
  check "the flaky run changed nothing" [ ! -e "$R/recipient" ]
  check "and left no encrypted mark (a plain origin is still taken)" [ ! -e "$R/.git/jeeves/encrypted" ]
  encrypt on >/dev/null
  check "the retry encrypts" [ -s "$R/recipient" ] && [ "$(commits)" = $((n + 1)) ]
  # The key file itself (a Windows age cannot open a <(...) path).
  keyfile=$W/keys/$(cat "$R/recipient")
  for f in home/CLAUDE.md home/agents/a.md hosts/testhost/settings.json; do
    age_cli && check "$f opens with the key now in the store" bash -c 'git -C "$1" cat-file blob "HEAD:$2" | age -d -i "$3" >/dev/null' _ "$R" "$f" "$keyfile"
  done
}

t_merges_of_encrypted_files_combine_both_sides_and_show_conflicts_in_plain_text() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  printf 'one\ntwo\nthree\n' > "$R/home/agents/m.md"; git -C "$R" add home/agents/m.md; git -C "$R" commit -qm base
  git -C "$R" switch -qc side; printf 'one\ntwo\nthree\nfour\n' > "$R/home/agents/m.md"; git -C "$R" commit -qam side
  git -C "$R" switch -q main; printf 'zero\none\ntwo\nthree\n' > "$R/home/agents/m.md"; git -C "$R" commit -qam main
  git -C "$R" -c core.autocrlf=false merge -q --no-ff side -m merged
  check "both sides' additions kept" [ "$(cat "$R/home/agents/m.md")" = "$(printf 'zero\none\ntwo\nthree\nfour')" ]
  check "the merge result is stored encrypted" is_encrypted_blob "$R" HEAD:home/agents/m.md
  git -C "$R" switch -qc other HEAD~1; echo X1 > "$R/home/agents/m.md"; git -C "$R" commit -qam x1
  git -C "$R" switch -q main; echo X2 > "$R/home/agents/m.md"; git -C "$R" commit -qam x2
  git -C "$R" -c core.autocrlf=false merge -q other -m conflict >/dev/null 2>&1
  check "a true conflict stops the merge" [ -f "$R/.git/MERGE_HEAD" ]
  check "the conflict markers are plain text" grep -q "^<<<<<<< ours" "$R/home/agents/m.md"
  git -C "$R" merge --abort
}

# Stage a file past the encryption filter, as a git without it would.
stage_unfiltered() { git -C "$R" update-index --add --cacheinfo "100644,$(git -C "$R" hash-object -w --no-filters "$1"),$1"; }

t_scan_refuses_a_file_that_would_be_pushed_unencrypted() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  echo plain > "$R/home/agents/p.md"
  stage_unfiltered home/agents/p.md; git -C "$R" commit -qm plain
  out=$("$SRC/scripts/jeeves-scan"); rc=$?
  check "names the file" grep -q "not encrypted: home/agents/p.md" <<< "$out"
  check "exit 1" [ $rc = 1 ]
}

t_scan_refuses_plain_text_in_an_earlier_outgoing_commit() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  echo plain > "$R/home/agents/p.md"
  stage_unfiltered home/agents/p.md; git -C "$R" commit -qm plain
  c=$(git -C "$R" rev-parse --short HEAD)
  git -C "$R" rm -qf home/agents/p.md; git -C "$R" commit -qm "removed again"
  out=$("$SRC/scripts/jeeves-scan"); rc=$?
  check "names the file and commit" grep -q "not encrypted: home/agents/p.md (commit $c)" <<< "$out"
  check "exit 1" [ $rc = 1 ]
}

t_age_output_for_another_key_is_encrypted_and_never_pushed_as_it_is() {
  command -v age-keygen >/dev/null 2>&1 && age --version >/dev/null 2>&1 || { echo "skip: no age command line"; return 0; }
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  age-keygen -o "$W/other.key" 2>/dev/null
  printf 'my notes\n' | age -r "$(age-keygen -y "$W/other.key")" > "$W/decoy"
  # A file in ~/.claude that is already age output, but not for this data repo's key.
  cp "$W/decoy" "$W/claude/agents/d.md"
  snap >/dev/null
  blob=$(git -C "$R" rev-parse HEAD:home/agents/d.md)
  check "the filter encrypts it for this repo (stored differently from the decoy)" bash -c '! git -C "$1" cat-file blob "$2" | cmp -s - "$3"' _ "$R" "$blob" "$W/decoy"
  check "the stored copy is not decryptable with the other key" bash -c '! git -C "$1" cat-file blob "$2" | age -d -i "$3" >/dev/null 2>&1' _ "$R" "$blob" "$W/other.key"
  # The decoy staged past the filter, as a git without it would: the scan refuses it.
  cp "$W/decoy" "$R/home/agents/e.md"
  stage_unfiltered home/agents/e.md; git -C "$R" commit -qm decoy
  out=$("$SRC/scripts/jeeves-scan" 2>/dev/null); rc=$?
  check "the scan names it as not encrypted" grep -q "not encrypted: home/agents/e.md" <<< "$out"
  check "exit 1" [ $rc = 1 ]
}

t_a_plain_file_in_an_encrypted_repo_is_folded_encrypted_not_accepted() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  echo plain > "$R/home/agents/p.md"
  stage_unfiltered home/agents/p.md; git -C "$R" commit -qm plain
  # Git then sees the file as changed (its filter gives other bytes): committed again, it is stored encrypted.
  "$SRC/scripts/jeeves-commit" -m "agent p" -- home/agents/p.md >/dev/null
  out=$("$SRC/scripts/jeeves-push" 2>&1); rc=$?
  check "the push refuses the plain copy in the earlier commit" bash -c '[ $1 = 1 ] && grep -q "not encrypted: home/agents/p.md" <<< "$2"' _ $rc "$out"
  check "and names the fold, not --accept" bash -c 'grep -q "never pushed: fold the commits not yet pushed (jeeves-commit --fold)" <<< "$1" && ! grep -q -- "--accept" <<< "$1"' _ "$out"
  "$SRC/scripts/jeeves-commit" --fold -m "folded to encrypt a file" >/dev/null
  check "after the fold it is stored encrypted" is_encrypted_blob "$R" HEAD:home/agents/p.md
  check "the scan passes" "$SRC/scripts/jeeves-scan" >/dev/null
  check "the working tree is still plain" grep -qx plain "$R/home/agents/p.md"
  check "and clean" [ -z "$(git -C "$R" status --porcelain)" ]
}

t_outgoing_checks_fail_closed_when_a_commit_cannot_be_read() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  # Age output in shape that decrypts with no key: the textconv fails, so git cannot show the commit.
  printf 'age-encryption.org/v1\n-> X25519 AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\n--- AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\ngarbage' > "$W/bad"
  git -C "$R" update-index --add --cacheinfo "100644,$(git -C "$R" hash-object -w --no-filters "$W/bad"),home/agents/bad.md"
  git -C "$R" commit -qm bad
  out=$(scan); rc=$?
  # The scan names the file (age output this repo's key cannot open is not this repo's encryption).
  check "scan: exit 1 and why" bash -c '[ $1 = 1 ] && grep -q "not encrypted: home/agents/bad.md" <<< "$2"' _ $rc "$out"
  out=$(risk); rc=$?
  check "risk: exit 1 and why" bash -c '[ $1 = 1 ] && grep -q "could not read the outgoing commits" <<< "$2"' _ $rc "$out"
  out=$("$SRC/scripts/jeeves-push"); rc=$?
  check "push: nothing pushed" bash -c '[ $1 = 1 ] && grep -q "nothing pushed" <<< "$2"' _ $rc "$out"
  check "origin unchanged" [ "$(git -C "$W/remote.git" rev-parse main)" != "$(git -C "$R" rev-parse main)" ]
}

t_plain_text_that_starts_like_age_output_is_still_encrypted() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  printf 'age-encryption.org/v1\nmy notes, not encrypted\n' > "$W/claude/CLAUDE.md"; snap >/dev/null
  check "the commit holds it encrypted" bash -c '! git -C "$1" cat-file blob HEAD:home/CLAUDE.md | grep -q "my notes"' _ "$R"
  check "scan passes it" grep -q "nothing found" <<< "$(scan)"
  check "the working tree holds the plain text" grep -q "my notes" "$R/home/CLAUDE.md"
}

t_cleanup_all_leaves_one_encrypted_commit_and_another_device_follows() {
  crypt_env; snap >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  device_b; echo "rules v1" > "$W/claudeB/CLAUDE.md"; as_b snap >/dev/null; as_b apply >/dev/null
  encrypt on >/dev/null
  out=$("$SRC/scripts/jeeves-cleanup" --all); rc=$?
  check "cleanup --all succeeds" [ $rc = 0 ]
  check "one commit left" [ "$(git -C "$R" rev-list --count HEAD)" = 1 ]
  check "pushed" [ "$(git -C "$W/remote.git" rev-parse main)" = "$(git -C "$R" rev-parse HEAD)" ]
  check "no plain copy of CLAUDE.md is left on the remote" bash -c '! git -C "$1" log -p --no-textconv --all | grep -q "^+rules v1"' _ "$W/remote.git"
  check "a second --all has nothing to do" grep -q "already one commit" <<< "$("$SRC/scripts/jeeves-cleanup" --all)"
  as_b encrypt unlock >/dev/null
  out=$(as_b snap)
  check "B switches to the new history" grep -q "switched to it" <<< "$out"
  check "B's files are plain and the same" grep -qx "rules v1" "$W/repoB/home/CLAUDE.md"
  check "B is clean" [ -z "$(git -C "$W/repoB" status --porcelain)" ]
}

t_plain_history_left_on_github_is_reported_until_folded() {
  crypt_env; snap >/dev/null; git -C "$R" push -q origin main 2>/dev/null
  encrypt on >/dev/null
  git -C "$R" push -q origin main 2>/dev/null   # pushed without the fold, as /jeeves:update would after a failed one
  check "status says the plain history is on origin" grep -q "^history	plain" <<< "$(encrypt status)"
  check "the snapshot says so" grep -q "still holds the plain files from before encryption" <<< "$(snap --hook)"
  "$SRC/scripts/jeeves-cleanup" --all >/dev/null
  check "after the fold, status says nothing of it" bash -c '! grep -q "^history" <<< "$1"' _ "$(encrypt status)"
  check "nor does the snapshot" [ -z "$(snap --hook)" ]
}

t_a_new_passphrase_opens_the_key_and_the_old_one_no_longer_does() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  rec=$(cat "$R/recipient")
  NEW="a much better passphrase than before"
  printf '%s\n' "$NEW" "$NEW" > "$W/answers"
  check "says set" grep -q "new passphrase set" <<< "$(encrypt passphrase)"
  check "the recipient is unchanged" [ "$(cat "$R/recipient")" = "$rec" ]
  if age_cli; then
    check "the new passphrase opens identity.age" bash -c 'AGE_PASSPHRASE=$1 age -d -j batchpass "$2" | grep -q AGE-SECRET-KEY' _ "$NEW" "$R/identity.age"
    check "the old one no longer does" bash -c '! AGE_PASSPHRASE=$1 age -d -j batchpass "$2" >/dev/null 2>&1' _ "$PASS" "$R/identity.age"
  fi
}

t_lock_removes_the_key_and_the_scripts_then_refuse() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  check "says locked" grep -q "locked" <<< "$(encrypt lock)"
  check "the key is gone from the store" [ -z "$(ls "$W/keys")" ]
  check "status says locked" grep -q "^encryption	locked" <<< "$(encrypt status)"
  check "snapshot refuses" grep -q "locked: run /jeeves:encryption" <<< "$(snap)"
}

t_a_new_data_repo_encrypted_before_its_first_snapshot_never_holds_plain_text() {
  crypt_env
  "$SRC/scripts/jeeves-init" "$W/fresh" >/dev/null; export JEEVES_DATA=$W/fresh R=$W/fresh
  check "encrypt on works on an empty data repo" grep -q "encrypted 0 files" <<< "$(encrypt on)"
  snap >/dev/null
  check "the first snapshot's CLAUDE.md is stored encrypted" is_encrypted_blob "$R" HEAD:home/CLAUDE.md
  check "no plain text anywhere in its history" bash -c '! git -C "$1" log -p --no-textconv --all | grep -q "rules v1"' _ "$R"
}

t_the_base_of_an_encrypted_file_stays_readable() {
  crypt_env; snap >/dev/null; encrypt on >/dev/null
  echo "rules only ever stored encrypted" > "$W/claude/CLAUDE.md"; snap >/dev/null
  echo "rules disk" > "$W/claude/CLAUDE.md"
  echo "rules repo" > "$R/home/CLAUDE.md"; git -C "$R" commit -qam repo
  base=$("$SRC/scripts/jeeves-status" | awk -F'\t' '$2 == "CLAUDE.md" { print $5 }')
  check "status gives a base" [ -n "$base" ] && [ "$base" != none ]
  check "git cat-file -p reads the base as plain text" grep -qx "rules only ever stored encrypted" <<< "$(git -C "$R" cat-file -p "$base")"
  git -C "$R" reflog expire --expire=now --all; git -C "$R" gc -q --prune=now
  check "and still does after git prunes unreachable objects" grep -qx "rules only ever stored encrypted" <<< "$(git -C "$R" cat-file -p "$base")"
  check "the ref keeping it is not pushed" bash -c '! git -C "$1" show-ref | grep -q jeeves' _ "$W/remote.git"
}

