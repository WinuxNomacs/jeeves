package scan

import (
	"strings"
	"testing"
)

func TestSecretNamesEachCommonTokenFormat(t *testing.T) {
	x := func(n int) string { return strings.Repeat("x1", n)[:n] }
	for _, c := range []struct{ line, kind string }{
		{"key: sk-proj-" + x(40), "OpenAI API key"},
		{"OPENAI_API_KEY=sk-" + x(48), "OpenAI API key"},
		{"key=AIza" + x(35), "Google API key"},
		{"stripe sk_live_" + x(24), "Stripe live key"},
		{"glpat-" + x(20), "GitLab token"},
		{"//registry.npmjs.org/:_authToken npm_" + x(36), "npm token"},
		{"Authorization: Bearer eyJ" + x(20) + ".eyJ" + x(20) + "." + x(20), "JSON web token"},
		{"git clone https://me:" + x(12) + "@example.com/r.git", "password in a URL"},
		{"export ANTHROPIC_API_KEY=sk-ant-api03-" + x(24), "Anthropic API key"},
	} {
		if got := Secret(c.line); got != c.kind {
			t.Errorf("Secret(%q) = %q, want %q", c.line, got, c.kind)
		}
	}
}

func TestSecretLetsOrdinaryTextAndPlaceholdersThrough(t *testing.T) {
	for _, line := range []string{
		"Use scikit-learn (sk-learn) for the baseline model.",
		"Clone with https://<user>:<pass>@host/repo or https://$USER:$TOKEN@host/repo.",
		"Mail me at someone@example.com; see https://example.com/a:b@c? no.",
		"The pattern is sk-proj-<id>.",
	} {
		if got := Secret(line); got != "" {
			t.Errorf("Secret(%q) = %q, want none", line, got)
		}
	}
}

func TestAnAnthropicKeyIsNamedOnce(t *testing.T) {
	line := "export ANTHROPIC_API_KEY=sk-ant-api03-" + strings.Repeat("x", 40)
	n := 0
	for _, k := range kinds {
		if k.re.MatchString(line) && k.kind != "key, token, secret or password value" {
			n++
		}
	}
	if n != 1 {
		t.Errorf("%d kinds match an Anthropic key, want 1", n)
	}
}
