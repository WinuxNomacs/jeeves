// Package allow is `jeeves allow`: the permission rules that let Jeeves's skills read and edit the data
// repo's shared files (home/) without asking each time, in this device's settings.json. The skills add
// them with the Edit tool, only on the user's yes (the user sees the change); this command only says
// whether they are there and remembers a no.
//
//	jeeves allow status     allowrules  present | missing | declined | unreadable
//	                        rule        <rule>        (one line per rule, as settings.json holds it)
//	jeeves allow decline    remembers on this device that the user said no to these rules
//
// A rule names the data repo by its absolute path with two leading slashes, the form Claude Code reads as
// absolute (a ~/ rule would not follow a data repo outside the home folder). A no is remembered with the
// rules it was given for (~/.claude/jeeves/allow-declined), so a data repo moved elsewhere is offered again.
package allow

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/WinuxNomacs/jeeves/internal/lib"
)

// Rules are the allow rules for the data repo r: reading its shared files only. An allow rule covers
// every session, so no Edit rule is offered (the user's decision, 2026-12-07).
func Rules(r *lib.Repo) []string {
	p := strings.TrimSuffix(r.ShellDir, "/")
	return []string{"Read(/" + p + "/home/**)"}
}

// Run is `jeeves allow <status|decline>` (with the usual --data-repo).
func Run(e lib.Env, args []string, stdout, stderr io.Writer) int {
	a, rest := lib.ParseDataRepoArg(args)
	if len(rest) != 1 || (rest[0] != "status" && rest[0] != "decline") {
		fmt.Fprintln(stderr, "usage: jeeves-allow status | decline")
		return 2
	}
	r, err := lib.FindDataRepo(e, a, stderr)
	if err != nil {
		fmt.Fprintf(stdout, "jeeves allow: %s\n", err)
		return 1
	}
	rules := Rules(r)
	marker := e.ClaudeHome + "/jeeves/allow-declined"
	if rest[0] == "decline" {
		if err := os.MkdirAll(e.ClaudeHome+"/jeeves", 0o700); err == nil {
			err = os.WriteFile(marker, []byte(strings.Join(rules, "\n")+"\n"), 0o600)
		}
		if err != nil {
			fmt.Fprintf(stdout, "jeeves allow: could not record the answer: %v\n", err)
			return 1
		}
		fmt.Fprintln(stdout, "jeeves allow: noted; not offered again on this device")
		return 0
	}
	fmt.Fprintf(stdout, "allowrules\t%s\n", state(e.ClaudeHome+"/settings.json", marker, rules))
	for _, x := range rules {
		fmt.Fprintf(stdout, "rule\t%s\n", x)
	}
	return 0
}

// state: present when settings.json allows every rule, else declined when the user said no to these
// rules, else missing; unreadable when settings.json is there but does not parse (nothing is offered).
func state(settings, marker string, rules []string) string {
	var s struct {
		Permissions struct {
			Allow []string `json:"allow"`
		} `json:"permissions"`
	}
	b, err := os.ReadFile(settings)
	if err == nil && json.Unmarshal(b, &s) != nil {
		return "unreadable"
	}
	have := map[string]bool{}
	for _, x := range s.Permissions.Allow {
		have[x] = true
	}
	all := true
	for _, x := range rules {
		all = all && have[x]
	}
	if all {
		return "present"
	}
	if m, err := os.ReadFile(marker); err == nil && string(m) == strings.Join(rules, "\n")+"\n" {
		return "declined"
	}
	return "missing"
}
