package lib

import (
	"os"
	"strings"
	"testing"
)

func TestDependencyCacheAndOSFilesInASharedFolderAreExcluded(t *testing.T) {
	for _, p := range []string{"skills/a/node_modules/x.js", "skills/a/.venv/bin/python", "skills/a/venv/lib/x.py",
		"skills/a/s/__pycache__/m.cpython-312.pyc", "skills/a/m.pyc", "agents/.DS_Store", "skills/a/Thumbs.db"} {
		if !Excluded(p) {
			t.Errorf("%s is shared", p)
		}
	}
	for _, p := range []string{"skills/a/SKILL.md", "skills/node_modules.md", "skills/a/venv.md", "agents/r.md"} {
		if Excluded(p) {
			t.Errorf("%s is left out", p)
		}
	}
}

func TestBinaryAndLargeFilesInASharedFolderAreUnshareableButCLAUDEmdNeverIs(t *testing.T) {
	d := t.TempDir()
	os.MkdirAll(d+"/skills/a", 0o777)
	write := func(rel, s string) { os.WriteFile(d+"/"+rel, []byte(s), 0o666) }
	write("skills/a/SKILL.md", "text")
	write("skills/a/logo.png", "PNG\x00\x01")
	write("skills/a/big.md", strings.Repeat("a", MaxSharedSize+1))
	write("skills/a/edge.md", strings.Repeat("a", MaxSharedSize))
	write("CLAUDE.md", strings.Repeat("a", MaxSharedSize+1)+"\x00")
	cases := map[string]string{"skills/a/SKILL.md": "", "skills/a/logo.png": "a binary file",
		"skills/a/big.md": "larger than 1 MiB", "skills/a/edge.md": "", "CLAUDE.md": "", "skills/a/missing": ""}
	for rel, want := range cases {
		if got := Unshareable(d, rel); got != want {
			t.Errorf("%s: %q, want %q", rel, got, want)
		}
	}
}

func TestLineCountCountsALastLineWithoutABreakAndCrossingNeedsAKnownStartWithinTheBudget(t *testing.T) {
	d := t.TempDir()
	for content, want := range map[string]int{"": 0, "a\n": 1, "a\nb": 2, "a\nb\n": 2} {
		os.WriteFile(d+"/f", []byte(content), 0o666)
		if got := LineCount(d + "/f"); got != want {
			t.Errorf("%q: %d lines, want %d", content, got, want)
		}
	}
	if LineCount(d+"/missing") != -1 {
		t.Error("a missing file is not -1")
	}
	cases := []struct {
		before, after int
		want          bool
	}{{200, 201, true}, {0, 300, true}, {201, 260, false}, {200, 200, false}, {-1, 300, false}, {250, 150, false}}
	for _, c := range cases {
		if CrossedBudget(c.before, c.after) != c.want {
			t.Errorf("CrossedBudget(%d, %d) != %v", c.before, c.after, c.want)
		}
	}
}
