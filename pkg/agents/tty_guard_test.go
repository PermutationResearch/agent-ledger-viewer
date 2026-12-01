package agents

import "testing"

func TestShouldSuppressTTYQueries_EnvRobot(t *testing.T) {
	if !shouldSuppressTTYQueries([]string{"aglv"}, true, false) {
		t.Fatal("expected envRobot=true to suppress TTY queries")
	}
}

func TestShouldSuppressTTYQueries_EnvTest(t *testing.T) {
	if !shouldSuppressTTYQueries([]string{"aglv"}, false, true) {
		t.Fatal("expected envTest=true to suppress TTY queries")
	}
}

func TestShouldSuppressTTYQueries_RobotFlag(t *testing.T) {
	if !shouldSuppressTTYQueries([]string{"aglv", "--robot-triage"}, false, false) {
		t.Fatal("expected --robot-triage to suppress TTY queries")
	}
	if !shouldSuppressTTYQueries([]string{"aglv", "--robot-file-beads=path/to/file.go"}, false, false) {
		t.Fatal("expected --robot-file-beads=... to suppress TTY queries")
	}
}

func TestShouldSuppressTTYQueries_HelpAndVersion(t *testing.T) {
	if !shouldSuppressTTYQueries([]string{"aglv", "--help"}, false, false) {
		t.Fatal("expected --help to suppress TTY queries")
	}
	if !shouldSuppressTTYQueries([]string{"aglv", "--version"}, false, false) {
		t.Fatal("expected --version to suppress TTY queries")
	}
}

func TestShouldSuppressTTYQueries_TUIInvocation(t *testing.T) {
	// Common TUI entry: no args, or args that still launch the TUI.
	if shouldSuppressTTYQueries([]string{"aglv"}, false, false) {
		t.Fatal("did not expect plain TUI invocation to suppress TTY queries")
	}
	if shouldSuppressTTYQueries([]string{"aglv", "--recipe", "triage"}, false, false) {
		t.Fatal("did not expect --recipe triage (TUI) to suppress TTY queries")
	}
}

func TestShouldSuppressTTYQueries_HeadlessHistoryAndDriftFlags(t *testing.T) {
	cases := [][]string{
		{"aglv", "--bead-history", "bv-1"},
		{"aglv", "--bead-history=bv-1"},
		{"aglv", "--diff-since", "HEAD~1"},
		{"aglv", "--diff-since=HEAD~1"},
		{"aglv", "--check-drift"},
		{"aglv", "--save-baseline", "sprint start"},
		{"aglv", "--baseline-info"},
	}
	for _, argv := range cases {
		if !shouldSuppressTTYQueries(argv, false, false) {
			t.Fatalf("expected headless CLI invocation %v to suppress TTY queries", argv)
		}
	}
}

func TestShouldSuppressTTYQueries_AllCanonicalRobotAndHeadlessFlags(t *testing.T) {
	robotFlags := CanonicalRobotFlagNames()
	if len(robotFlags) < 40 {
		t.Fatalf("expected >= 40 canonical robot flags, got %d", len(robotFlags))
	}
	for _, name := range robotFlags {
		if !shouldSuppressTTYQueries([]string{"aglv", "--" + name}, false, false) {
			t.Fatalf("expected canonical robot flag --%s to suppress TTY queries", name)
		}
		if !shouldSuppressTTYQueries([]string{"aglv", "--" + name + "=arg"}, false, false) {
			t.Fatalf("expected canonical robot flag --%s=arg to suppress TTY queries", name)
		}
	}
	for _, name := range CanonicalHeadlessFlagNames() {
		if !shouldSuppressTTYQueries([]string{"aglv", "--" + name}, false, false) {
			t.Fatalf("expected canonical headless flag --%s to suppress TTY queries", name)
		}
		if !shouldSuppressTTYQueries([]string{"aglv", "--" + name + "=arg"}, false, false) {
			t.Fatalf("expected canonical headless flag --%s=arg to suppress TTY queries", name)
		}
	}
}

func TestShouldSuppressTTYQueries_PositionalAndStructuredFormatForms(t *testing.T) {
	suppressCases := [][]string{
		{"bv", "robot-triage", "--json"},
		{"bv", "robot-commit", "HEAD", "--json"},
		{"bv", "triage", "--json"},
		{"bv", "next"},
		{"bv", "plan"},
		{"bv", "insights"},
		{"bv", "commit", "HEAD", "--json"},
		{"bv", "drift"},
		{"bv", "check-dep", "bv-2:bv-1"},
		{"bv", "bead-history", "bv-1"},
		{"bv", "upgrade", "--check"},
		{"aglv", "-w", "--robot-triage"},
		{"aglv", "--beads-dir", "--robot-triage"},
		{"aglv", "--robot-ignore-correlation", "abc123:bv-1"},
		{"aglv", "-robot-triage"},
		{"aglv", "-h"},
		{"aglv", "-v"},
		{"aglv", "--json"},
		{"aglv", "--json=true"},
		{"aglv", "--json=false"},
		{"aglv", "--json=0"},
		{"aglv", "--toon"},
		{"aglv", "--toon=true"},
		{"aglv", "--toon=false"},
		{"aglv", "--toon=0"},
		{"aglv", "--format", "json"},
		{"aglv", "--format=toon"},
		{"aglv", "-f", "json"},
		{"aglv", "-f=toon"},
		{"aglv", "--agents-dry-run"},
		{"aglv", "--agents-force"},
		{"aglv", "--output", "json"},
		{"aglv", "--output=toon"},
		{"aglv", "-o", "json"},
		{"aglv", "-o=toon"},
	}
	for _, argv := range suppressCases {
		if !shouldSuppressTTYQueries(argv, false, false) {
			t.Fatalf("expected %v to suppress TTY queries", argv)
		}
	}

	tuiCases := [][]string{
		{"bv"},
		{"aglv", "--recipe", "triage"},
		{"aglv", "-r", "actionable"},
		{"aglv", "--label", "-v"},
		{"aglv", "--label", "--json"},
		{"aglv", "--json=bogus"},
		{"aglv", "--robot-triage=false"},
		{"aglv", "--version=false"},
		{"aglv", "--workspace", ".bv/workspace.yaml"},
		{"aglv", "--as-of", "HEAD~1"},
		{"aglv", "--", "--robot-triage"},
		{"aglv", "--output", "report.md"},
		{"aglv", "--id-pattern", "-v"},
		{"aglv", "--search-mode", "-h"},
		{"aglv", "--history-since", "-v"},
	}
	for _, argv := range tuiCases {
		if shouldSuppressTTYQueries(argv, false, false) {
			t.Fatalf("did not expect TUI/file argv %v to suppress TTY queries", argv)
		}
	}
}
