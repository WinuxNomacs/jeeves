//go:build !windows

package proc

// consoleWindow: no console windows here.
func consoleWindow() bool { return false }
