package proc

import (
	"os"
	"os/exec"
	"strings"
	"testing"
	"time"

	"golang.org/x/sys/windows"
)

var getConsoleWindow = windows.NewLazySystemDLL("kernel32.dll").NewProc("GetConsoleWindow")

// consoleWindow: this process's console has a window. Only a real Windows desktop tells the flags apart:
// on CI's runner even the old DETACHED_PROCESS gave the probe no console window (checked 2026-12-08), so
// this test passes there either way. Run it on a desktop after changing how processes start.
func consoleWindow() bool {
	h, _, _ := getConsoleWindow.Call()
	return h != 0
}

func TestWhatADetachedProcessStartsOpensNoConsoleWindow(t *testing.T) {
	out := t.TempDir() + "/probe"
	c := exec.Command(self())
	c.Env = append(os.Environ(), "PROC_TEST_ROLE=detached-parent", "PROC_TEST_OUT="+out)
	if err := StartDetached(c); err != nil {
		t.Fatal(err)
	}
	c.Wait()
	var b []byte
	for end := time.Now().Add(10 * time.Second); time.Now().Before(end); time.Sleep(100 * time.Millisecond) {
		if b, _ = os.ReadFile(out); len(b) > 0 {
			break
		}
	}
	switch strings.TrimSpace(string(b)) {
	case "false":
	case "true":
		t.Error("a console program started under a detached process got a console window")
	default:
		t.Fatalf("the probe did not report (%q)", b)
	}
}
