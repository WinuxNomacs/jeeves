package lib

import (
	"bytes"
	"crypto/sha1"
	"encoding/hex"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
)

// Shared files and folders under ~/.claude: synced between all devices through home/. Folders are walked
// for files.
var (
	TrackedFiles = []string{"CLAUDE.md"}
	TrackedDirs  = []string{"agents", "commands", "output-styles", "rules", "skills"}
	// Never copied: skills/synced/ is managed by claude.ai; .trash/ holds what Claude Code removed.
	ExcludedPrefixes = []string{"skills/synced/", "skills/.trash/", "agents/.trash/", "commands/.trash/", "output-styles/.trash/", "rules/.trash/"}
)

// Dependency, cache and build folders, and the OS's own files, inside a shared folder are never shared:
// they belong to one machine (installed or built there), can be large, and no session needs them synced.
var (
	junkDirs  = map[string]bool{"node_modules": true, ".venv": true, "venv": true, "__pycache__": true, ".mypy_cache": true, ".pytest_cache": true, ".ruff_cache": true, ".tox": true}
	junkFiles = map[string]bool{".DS_Store": true, "Thumbs.db": true, "desktop.ini": true}
)

func Excluded(p string) bool {
	// A copy a killed Jeeves run left half made (its temp file) is never a shared file.
	if strings.HasSuffix(p, ".sync-tmp") {
		return true
	}
	for _, x := range ExcludedPrefixes {
		if strings.HasPrefix(p, x) {
			return true
		}
	}
	parts := strings.Split(p, "/")
	for _, d := range parts[:len(parts)-1] {
		if junkDirs[d] {
			return true
		}
	}
	name := parts[len(parts)-1]
	return junkFiles[name] || strings.HasSuffix(name, ".pyc") || strings.HasSuffix(name, ".pyo")
}

// MaxSharedSize: a file in a shared folder larger than this is not shared.
const MaxSharedSize = 1 << 20

// Unshareable says why a file in a shared folder is not shared ("" when it is): a binary file (a NUL byte
// in its first 8000 bytes, git's own test), which the risk check and a held file's diff cannot show, or one
// over MaxSharedSize. The top-level files (CLAUDE.md) are always shared.
func Unshareable(root, rel string) string {
	if !strings.Contains(rel, "/") {
		return ""
	}
	f, err := os.Open(root + "/" + rel)
	if err != nil {
		return ""
	}
	defer f.Close()
	if fi, err := f.Stat(); err != nil || !fi.Mode().IsRegular() {
		return ""
	} else if fi.Size() > MaxSharedSize {
		return "larger than 1 MiB"
	}
	b := make([]byte, 8000)
	n, _ := io.ReadFull(f, b)
	if bytes.IndexByte(b[:n], 0) >= 0 {
		return "a binary file"
	}
	return ""
}

// LinkedDirs lists the shared folders under root, and folders inside them, that are links to a folder:
// TrackedUnder does not follow them, so new files there are not shared (files already shared still sync,
// as they are read through the link).
func LinkedDirs(root string) []string {
	var out []string
	isLinkedDir := func(p string) bool {
		li, err := os.Lstat(p)
		if err != nil || li.Mode()&os.ModeSymlink == 0 {
			return false
		}
		fi, err := os.Stat(p)
		return err == nil && fi.IsDir()
	}
	for _, d := range TrackedDirs {
		if isLinkedDir(root + "/" + d) {
			out = append(out, d)
			continue
		}
		filepath.WalkDir(root+"/"+d, func(p string, de fs.DirEntry, err error) error {
			if err == nil && de.Type()&fs.ModeSymlink != 0 && isLinkedDir(p) {
				if rel, rerr := filepath.Rel(root, p); rerr == nil {
					out = append(out, filepath.ToSlash(rel))
				}
			}
			return nil
		})
	}
	return out
}

// TrackedUnder lists the relative paths of tracked files under root, as lib.sh's tracked_under does: the
// top-level files when they are files (a symlink to a file counts), and the regular files found in each
// folder without following symlinks (a symlinked folder holds none, as `find <folder> -type f` gives).
// A name with a line break is left out: the scripts read paths one per line, so they never see one whole.
func TrackedUnder(root string) []string {
	var out []string
	for _, f := range TrackedFiles {
		if fi, err := os.Stat(root + "/" + f); err == nil && fi.Mode().IsRegular() {
			out = append(out, f)
		}
	}
	for _, d := range TrackedDirs {
		if fi, err := os.Stat(root + "/" + d); err != nil || !fi.IsDir() {
			continue
		}
		filepath.WalkDir(root+"/"+d, func(p string, de fs.DirEntry, err error) error {
			// git's own files in a shared folder (a skill installed with git clone, its .gitignore) are not
			// shared: inside the data repo git would obey them, or refuse an embedded repo, and every snapshot
			// would stop.
			if err == nil && gitOwn[de.Name()] {
				if de.IsDir() {
					return fs.SkipDir
				}
				return nil
			}
			if err != nil || !de.Type().IsRegular() {
				return nil
			}
			rel, rerr := filepath.Rel(root, p)
			if rerr != nil {
				return nil
			}
			rel = filepath.ToSlash(rel)
			if !strings.Contains(rel, "\n") && !Excluded(rel) {
				out = append(out, rel)
			}
			return nil
		})
	}
	return out
}

// gitOwn names the files and folders of git's own that TrackedUnder leaves out.
var gitOwn = map[string]bool{".git": true, ".gitignore": true, ".gitattributes": true, ".gitmodules": true}

// AllTracked is the union of tracked paths on disk and in the repo copy, sorted by byte value and without
// repeats, as the scripts' `LC_ALL=C sort -u` gives; a path whose copy on either side is unshareable is
// left out on both, so leaving it out never reads as a deletion (a repo copy stays as it is). One such file
// this device synced before (an earlier version shared them) is kept when it is gone from one side and the
// other still holds what was synced (its hash in bases): that is a deletion to carry through, not a new
// copy, so a skill removed on purpose leaves nothing behind.
func AllTracked(claudeHome, homeCopy string, bases map[string]string) []string {
	kept, _ := SplitTracked(claudeHome, homeCopy, bases)
	return kept
}

// LeftOut lists the files on this device that AllTracked leaves out, each as "<path> (<why>)".
func LeftOut(claudeHome, homeCopy string, bases map[string]string) []string {
	_, out := SplitTracked(claudeHome, homeCopy, bases)
	return out
}

// SplitTracked gives AllTracked's paths and LeftOut's.
func SplitTracked(claudeHome, homeCopy string, bases map[string]string) (kept, left []string) {
	for _, p := range allTracked(claudeHome, homeCopy) {
		why := Unshareable(claudeHome, p)
		if why == "" {
			why = Unshareable(homeCopy, p)
		}
		switch {
		case why == "":
			kept = append(kept, p)
		case syncedAndGoneFromOneSide(claudeHome+"/"+p, homeCopy+"/"+p, bases[p]):
			kept = append(kept, p)
		default:
			if _, err := os.Lstat(claudeHome + "/" + p); err == nil {
				left = append(left, p+" ("+why+")")
			}
		}
	}
	return kept, left
}

// syncedAndGoneFromOneSide: one copy is missing and the other's hash is among the recorded ones (bases
// joins several with line breaks).
func syncedAndGoneFromOneSide(disk, repo, base string) bool {
	if base == "" {
		return false
	}
	_, derr := os.Lstat(disk)
	_, rerr := os.Lstat(repo)
	other := ""
	switch {
	case derr != nil && rerr == nil:
		other = repo
	case rerr != nil && derr == nil:
		other = disk
	default:
		return false
	}
	h, err := HashOf(other)
	if err != nil || h == "-" {
		return false
	}
	for _, b := range strings.Split(base, "\n") {
		if b == h {
			return true
		}
	}
	return false
}

func allTracked(claudeHome, homeCopy string) []string {
	all := append(TrackedUnder(claudeHome), TrackedUnder(homeCopy)...)
	sort.Strings(all)
	out := all[:0]
	for i, p := range all {
		if i == 0 || p != all[i-1] {
			out = append(out, p)
		}
	}
	return out
}

// HashOf is the git blob hash of a file (SHA-1, as the data repos jeeves-init makes use), or "-" when it is
// not a file. A file that cannot be read gives "" and a message, as `git hash-object` failing does.
func HashOf(p string) (string, error) {
	fi, err := os.Stat(p)
	if err != nil {
		// A link whose target is not there (moved, or on a drive not mounted) is not a deleted file: taking it
		// for one would delete the file on every device.
		if li, lerr := os.Lstat(p); lerr == nil && li.Mode()&os.ModeSymlink != 0 {
			return "", fmt.Errorf("%s is a link to a file that is not there", p)
		}
		return "-", nil
	}
	if !fi.Mode().IsRegular() {
		return "-", nil
	}
	b, err := os.ReadFile(p)
	if err != nil {
		return "", fmt.Errorf("cannot read %s: %w", p, err)
	}
	return BlobHash(b), nil
}

// BlobHash is the git blob hash (SHA-1) of the given content.
func BlobHash(b []byte) string {
	h := sha1.New()
	h.Write([]byte("blob " + strconv.Itoa(len(b)) + "\x00"))
	h.Write(b)
	return hex.EncodeToString(h.Sum(nil))
}

// Bases reads the hashes recorded at the last sync on this device (.sync-state/hashes: "<hash>\t<path>"
// per line): path to hash, several hashes joined by line breaks as awk would print them. Empty when the
// file is missing.
func (r *Repo) Bases() map[string]string {
	m := map[string]string{}
	b, err := os.ReadFile(r.StateDir + "/hashes")
	if err != nil {
		return m
	}
	for _, l := range strings.Split(strings.TrimSuffix(string(b), "\n"), "\n") {
		f := strings.Split(l, "\t")
		if len(f) < 2 {
			continue
		}
		if old, ok := m[f[1]]; ok {
			m[f[1]] = old + "\n" + f[0]
		} else {
			m[f[1]] = f[0]
		}
	}
	return m
}

// Classify a path from its disk, repo and base hashes (base "" when never synced on this device):
//
//	insync, disk (only the ~/.claude copy changed since the last sync), repo (only the repo copy changed),
//	or conflict.
func Classify(d, r, b string) string {
	switch {
	case d == r:
		return "insync"
	case b == "":
		// Never synced on this device: a file present on one side only is a plain add.
		if r == "-" {
			return "disk"
		} else if d == "-" {
			return "repo"
		}
		return "conflict"
	case r == b:
		return "disk"
	case d == b:
		return "repo"
	}
	return "conflict"
}

// ClaudeMdBudget is the length Claude Code's guidance gives for a CLAUDE.md, in lines.
const ClaudeMdBudget = 200

// LineCount is the number of lines in a file as an editor numbers them (a last line without a line break
// counts), or -1 when it cannot be read.
func LineCount(p string) int {
	b, err := os.ReadFile(p)
	if err != nil {
		return -1
	}
	n := bytes.Count(b, []byte("\n"))
	if len(b) > 0 && b[len(b)-1] != '\n' {
		n++
	}
	return n
}

// CrossedBudget reports whether a CLAUDE.md went from within the budget to past it (before -1: unknown, so no).
func CrossedBudget(before, after int) bool {
	return before >= 0 && before <= ClaudeMdBudget && after > ClaudeMdBudget
}

// BudgetNotice is the line said once when the global CLAUDE.md crosses the budget. The edit hook shows it to
// the user and session start gives it to Claude, so it reads right for either.
func BudgetNotice(lines int) string {
	return fmt.Sprintf("the global CLAUDE.md is now %d lines, past the %d Claude Code advises (every session reads all of it, "+
		"and a long file is followed less well): /jeeves:update brings it back "+
		"(procedures to skills, rules for certain files to rule files)", lines, ClaudeMdBudget)
}
