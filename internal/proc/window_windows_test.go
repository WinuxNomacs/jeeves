package proc

import (
	"os"
	"os/exec"
	"strings"
	"testing"
	"time"

	"golang.org/x/sys/windows"
)

var (
	getConsoleWindow = windows.NewLazySystemDLL("kernel32.dll").NewProc("GetConsoleWindow")
	isWindowVisible  = windows.NewLazySystemDLL("user32.dll").NewProc("IsWindowVisible")
)

// consoleWindowVisible: this process has a console window on screen.
func consoleWindowVisible() bool {
	h, _, _ := getConsoleWindow.Call()
	if h == 0 {
		return false
	}
	v, _, _ := isWindowVisible.Call(h)
	return v != 0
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
		t.Error("a console program started under a detached process opened a visible window")
	default:
		t.Fatalf("the probe did not report (%q)", b)
	}
}
