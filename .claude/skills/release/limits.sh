#!/usr/bin/env bash
# The plugin directory's file limits (https://claude.com/docs/plugins/pre-submission-checklist, read
# 2026-12-09), checked over the files a release ships: the tracked files of the folder given (default: this
# checkout), or every file under it outside .git when it is not a git checkout.
#   - every file under 5 MiB (larger stops the directory's validation);
#   - no file but an image, a font or a Go build in dist/ at 256 KiB or more (held for a reviewer: the builds
#     are held anyway, nothing else need be);
#   - at most 512 files (more are held);
#   - no symbolic link and no OS junk file (.DS_Store, Thumbs.db, desktop.ini, __MACOSX: these block).
# Prints each breach and exits 1; otherwise prints the largest file's headroom under 5 MiB and exits 0.
#   limits.sh [folder]

root=${1:-$(cd "$(dirname "$0")/../../.." && pwd)}
cd "$root" || exit 2
max=$((5 * 1024 * 1024)) held=$((256 * 1024))

list() {
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -c core.quotepath=off ls-files
  else
    find . -path ./.git -prune -o \( -type f -o -type l \) -print | sed 's|^\./||'
  fi
}

bad=0 count=0 big=0 bigname=
while IFS= read -r f; do
  [ -n "$f" ] || continue
  count=$((count + 1))
  case "/$f/" in
    */.DS_Store/*|*/Thumbs.db/*|*/desktop.ini/*|*/__MACOSX/*) echo "FAIL $f: an OS junk file (blocks a submission)"; bad=1; continue ;;
  esac
  if [ -L "$f" ]; then echo "FAIL $f: a symbolic link (the directory wants regular files)"; bad=1; continue; fi
  [ -f "$f" ] || continue
  n=$(wc -c < "$f" | tr -d ' ')
  if [ "$n" -gt "$big" ]; then big=$n bigname=$f; fi
  if [ "$n" -ge "$max" ]; then
    echo "FAIL $f: $n bytes, at or over 5 MiB ($max): the directory stops validating"; bad=1; continue
  fi
  case "$f" in
    dist/*|*.png|*.PNG|*.jpg|*.JPG|*.jpeg|*.gif|*.webp|*.svg|*.woff|*.woff2|*.ttf|*.otf) ;;
    *) if [ "$n" -ge "$held" ]; then
         echo "FAIL $f: $n bytes, at or over 256 KiB ($held): held for a reviewer (split it)"; bad=1
       fi ;;
  esac
done <<EOF
$(list)
EOF

if [ "$count" -gt 512 ]; then echo "FAIL $count files, over 512: held for a reviewer"; bad=1; fi
[ "$bad" = 0 ] || exit 1
echo "ok   $count files; the largest, $bigname, is $big bytes, $((max - big)) under 5 MiB"
