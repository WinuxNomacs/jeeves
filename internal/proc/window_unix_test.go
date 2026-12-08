//go:build !windows

package proc

// consoleWindowVisible: no console windows here.
func consoleWindowVisible() bool { return false }
