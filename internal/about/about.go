// Package about is jeeves-version: which Jeeves this is and where it runs from. Read-only, no network.
package about

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"strings"

	"github.com/WinuxNomacs/jeeves/internal/lib"
)

var versionRe = regexp.MustCompile(`(?m)^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"([^"]+)"`)

// Run: jeeves version. Prints the version in plugin.json, the plugin folder (in this OS's form) and how it
// is loaded: the marketplace install, a development checkout, or another folder (--plugin-dir).
func Run(e lib.Env, args []string, stdout, stderr io.Writer) int {
	_, args = lib.ParseDataRepoArg(args)
	if len(args) > 0 {
		fmt.Fprintln(stderr, "usage: jeeves-version")
		return 2
	}
	root := e.Root()
	if root == "" {
		fmt.Fprintln(stderr, "jeeves-version: cannot find the plugin folder")
		return 1
	}
	dir := lib.NativePath(root)
	pj, err := os.ReadFile(dir + "/.claude-plugin/plugin.json")
	m := versionRe.FindSubmatch(pj)
	if err != nil || m == nil {
		fmt.Fprintf(stderr, "jeeves-version: cannot read the version from %s\n", filepath.Join(dir, ".claude-plugin", "plugin.json"))
		return 1
	}
	phys, err := filepath.EvalSymlinks(dir)
	if err != nil {
		phys = dir
	}
	how := "a folder loaded directly (--plugin-dir or CLAUDE_CODE_PLUGIN_DIRS), not listed in dev-checkouts"
	switch {
	case e.IsDevCheckout(phys):
		how = "a development checkout (listed in dev-checkouts): it may hold changes made since this version"
	case under(phys, e.ClaudeHome+"/plugins/cache"):
		how = "the marketplace install"
	}
	fmt.Fprintf(stdout, "Jeeves %s\nfolder: %s\nloaded from: %s\n", m[1], filepath.Clean(phys), how)
	return 0
}

// under reports whether path p lies inside folder dir (both resolved, so a link to the cache counts).
func under(p, dir string) bool {
	d, err := filepath.EvalSymlinks(dir)
	if err != nil {
		return false
	}
	rel, err := filepath.Rel(d, p)
	return err == nil && rel != "." && rel != ".." && !strings.HasPrefix(rel, ".."+string(filepath.Separator))
}
