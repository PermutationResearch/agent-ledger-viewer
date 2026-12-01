#!/usr/bin/env perl
# Re-applies the Agent Ledger naming on top of upstream beads_viewer.
#
# Run from the repository root after merging upstream:
#   perl scripts/rebrand-agent-ledger.pl          # rewrite files in place
#   perl scripts/rebrand-agent-ledger.pl --check  # list files that would change, exit 1 if any
#
# What changes: names a person types or reads -- the `bv` command (now
# `aglv`), the Go module path, `BV_*` environment variables, repository
# URLs, and references to the companion CLI (`br`, now `agl`).
#
# What stays, because it is written to disk or matched by other tools: the
# `.beads/` and `.bv/` directories, `~/.config/bv`, `bv-` issue ids, the
# `bv-agent-instructions` markers, and upstream issue references.
#
# LICENSE, the changelogs, vendor/ and third_party/ are never rewritten.
# Move cmd/bv to cmd/aglv with `git mv` before the first run. Renames change
# column widths, so finish with:
#   git diff --name-only -- '*.go' | xargs gofmt -w
use strict;
use warnings;

my $check = grep { $_ eq '--check' } @ARGV;

my @exclude = (
    qr{^(vendor|third_party|\.beads|\.ntm|testdata|screenshots|bv-graph-wasm)/},
    qr{^(LICENSE|NOTICE|CHANGELOG.*|UPGRADE_LOG\.md|go\.sum|flake\.lock|claude-upgrade-progress\.json)$},
    qr{^scripts/rebrand-agent-ledger\.pl$},
    qr{/testdata/},
    qr{^tests/artifacts/},
    qr{(^|/)vendor/}, qr{\.min\.(js|css)$}, qr{/tailwindcss\.js$},
    qr{\.(png|webp|jpg|gif|db|gz|zip|ico|wasm|svg|woff2?|ttf)$},
);

sub in_scope {
    my ($f) = @_;
    return !grep { $f =~ $_ } @exclude;
}

my @held;
sub hold { push @held, $_[0]; return "\x{1}H" . $#held . "\x{2}"; }

# Characters that may not sit directly before a command name.
my $before = qr/(?<![\w.\/<:=#-])/;

# A Go file that has a variable named `bv`: `bv :=`, `bv = x`, `var bv`,
# `(bv, err)`, `f(bv)`, `bv Type` in a parameter list, `range bv`, `bv.Field`.
# Erring towards "has one" only costs a few renames in comments.
my $GO_BINDS_BV = qr/\bbv\s*(?::=|[!=<>]=|=[^=]|,\s*\w+\s*:?=|\[|\.[A-Za-z])|\bvar bv\b|[(,&*!]\s*bv(?:\s+[\w*\[\].]+)?\s*[,)]|\brange bv\b/;

sub rebrand {
    my ($text, $is_go, $is_prose) = @_;
    local $_ = $text;
    @held = ();

    # --- hold: blocks marked to stay exactly as written -------------------
    s{(<!-- rebrand:keep -->.*?<!-- /rebrand:keep -->)}{hold($1)}gse;

    # --- hold: upstream history and on-disk identifiers -------------------
    s{((?:https?://)?github\.com/Dicklesworthstone/beads_(?:rust|viewer)/(?:issues|pull|discussions|commit)/[\w.#-]*)}{hold($1)}ge;
    s{\b(beads_(?:rust|viewer)#\d+)}{hold($1)}ge;
    # beads_rust-ab12 is an upstream issue id; beads_viewer-main is a source
    # archive directory and is renamed with the repository.
    s{\b(beads_rust-(?!main\b)[a-z0-9]{3,5}(?:\.\d+)*)(?![\w-])}{hold($1)}ge;
    s{((?:issue[_-])?prefix\W{1,4})(br|bv)\b}{$1 . hold($2)}ge;
    # Phrases that identify instruction blocks upstream `bv` wrote into
    # people's AGENTS.md files before blocks carried a version marker. The
    # detector must keep matching that text exactly.
    s{(Using bv as an AI sidecar|bv already computes the hard parts)}{hold($1)}ge;

    # --- repositories and module path -------------------------------------
    s{Dicklesworthstone/beads_viewer}{PermutationResearch/agent-ledger-viewer}g;
    s{Dicklesworthstone/beads_rust}{PermutationResearch/agent-ledger}g;
    # install.sh and install.ps1 keep the owner on its own line.
    s{(\bREPO_OWNER\s*=\s*")Dicklesworthstone"}{$1PermutationResearch"}g;
    # This fork has no Homebrew tap; the tip would install upstream's bv.
    s{^[ \t]*echo ""\n[ \t]*echo "Tip: You can also install via Homebrew:"\n[ \t]*echo "  brew install dicklesworthstone/tap/bv"\n}{}mg;

    # --- product names -----------------------------------------------------
    s{\bbeads_viewer\b}{agent-ledger-viewer}g;
    s{\bbeads-viewer\b}{agent-ledger-viewer}g;
    s{\bBeads Viewer\b}{Agent Ledger Viewer}g;
    s{\bbeads viewer\b}{Agent Ledger viewer}g;
    s{\bBEADS VIEWER\b}{AGENT LEDGER VIEWER}g;
    s{\bbeads_rust\b}{agent_ledger}g;
    s{\bbeads-rust\b}{agent-ledger}g;

    # --- binaries ----------------------------------------------------------
    s{\bcmd/bv\b}{cmd/aglv}g;
    s{(-o\s+)bv\b}{$1aglv}g;
    s{(exec\.Command(?:Context)?\((?:\w+,\s*)?|exec\.LookPath\()"bv"}{$1"aglv"}g;
    s{(exec\.Command(?:Context)?\((?:\w+,\s*)?|exec\.LookPath\()"br"}{$1"agl"}g;
    s{(\bpname = )"bv"}{$1"aglv"}g;
    # argv slices: {"bv", "--flag", ...}
    s{(\{\s*)"bv"(\s*,\s*"-)}{$1"aglv"$2}g;
    # release archives: bv_1.2.3_linux_amd64.tar.gz, bv_%s_%s, bv_${os}_...
    s{\bbv_(?=v?\d+\.\d|%s_|\$\{?\w|\{|(?:linux|darwin|windows|freebsd)_)}{aglv_}g;
    s{\bbv\.exe\b}{aglv.exe}g;

    # --- the commands as people type and read them ------------------------
    if ($is_go) {
        # Go source uses `bv` as an identifier, so only rewrite it where a
        # flag or a prose word follows and never where Go syntax could.
        s{${before}bv(?=[ \t]+--?[a-z])}{aglv}g;
        # `br` is a Go identifier in a few tests: skip it before a type name.
        s{${before}br(?=[ \t]+(?:--?[a-z]|(?!(?:string|bool|byte|error|struct|interface|func|map|chan|rune|any|float\d*|u?int\d*)\b)[a-z]{3,}))}{agl}g;
        # Repeat: one pass rewrites only the first `bv` in each string.
        1 while s{(["`'][^"`'\n]*?)${before}bv(?=[ \t]+[a-z]{2,})}{$1aglv}g;
        # Installer test fixtures: the built binary, its source directory and
        # the archive member.
        s{(Join\((?:installDir|stageDir), )"bv"\)}{$1"aglv")}g;
        s{("cmd", )"bv"}{$1"aglv"}g;
        s{("-C", stageDir, )"bv"\)}{$1"aglv")}g;
        s{(\bbuilt |%s/)bv\b}{$1aglv}g;
        s{\\"bv\\"}{\\"aglv\\"}g;
        s{(strings\.Contains\([^,\n]+, )"bv"\)}{$1"aglv")}g;
        # Where the program states its own name: cobra `Use`, the `tool`
        # field of robot output, suggested command lines, the binary looked
        # for inside a release archive, and `--version` output.
        s{(\bUse:\s+)"bv"}{$1"aglv"}g;
        # The updater only installs releases published by this owner.
        s{(\brepoOwner\s*=\s*)"Dicklesworthstone"}{$1"PermutationResearch"}g;
        # Test fixtures for the above: the archive entry, `--version` output,
        # mixed-case environment names, and a regex over flake.nix.
        s{(\bName:\s+)"bv"}{$1"aglv"}g;
        s{(\bName:\s+"[\w/]+/)bv"}{$1aglv"}g;
        s{(echo '(?:mock )?|\*/)bv(?= v| "| '|\))}{$1aglv}g;
        s{(\^\\s\*)bv(\\s\*=)}{$1aglv$2}g;
        s{(?<![\w.])bv(?= = (?:pkgs\.)?buildGo)}{aglv}g;
        s{(["`])bv(?= v\d)}{$1aglv}g;
        s{\bbv_robot\b}{aglv_robot}g;
        s{\bBv_Output_Format\b}{Aglv_Output_Format}g;
        s{(pname\\s\*=\\s\*)"bv"}{$1"aglv"}g;
        # Prefix checks in tests: `HasPrefix(out, "bv ")`, an expected archive
        # name after a newline escape, and one check with the prefix length
        # written out.
        s{"bv "}{"aglv "}g;
        s{(\\n)bv_(?=\d)}{$1aglv_}g;
        s{len\(env\) < 3 \|\| env\[:3\] != "BV_"}{len(env) < 5 || env[:5] != "AGLV_"}g;
        s{\bBV_(?= prefix|\[|\\?\*)}{AGLV_}g;
        # The companion tracker. The viewer names the tracker it found (`agl`
        # or the Go `bd`), looks for an executable of that name, and prints
        # commands for it, so the name must change everywhere at once.
        s{(\b[Tt]racker(?:CLI)?:?\s*(?::=|[!=]=|=)?\s*)"br"}{$1"agl"}g;
        s{("?\bExecutable"?:?\s*(?:[!=]=|=)?\s*)"br"}{$1"agl"}g;
        s{(installEditorTracker\(t, )"br"}{$1"agl"}g;
        s{(\[\]string\{)"br"(, "bd"\})}{$1"agl"$2}g;
        s{(filepath\.Join\([^()\n]*, )"br"\)}{$1"agl")}g;
        s{(\bname [!=]= )"br"}{$1"agl"}g;
        s{/bin/br"}{/bin/agl"}g;
        s{("`" \+ `)br(` \+ "`")}{$1agl$2}g;
        s{("tool"\]?:?\s*(?:[!=]=\s*)?)"bv"}{$1"aglv"}g;
        s{(\[\]string\{)"bv"}{$1"aglv"}g;
        s{(\{Key: )"bv"}{$1"aglv"}g;
        s{(\bname [!=]= )"bv"}{$1"aglv"}g;
        s{(\bfields\[0\] [!=]= )"bv"}{$1"aglv"}g;
        s{(["`]|\\n)bv(?= %s| \(Agent Ledger| \[flags\]| → )}{$1aglv}g;
        s{((?:[Qq]uit|running|older|Usage:|In|by|humans|onto|skips|Bare) [\[(]?|# |>)bv(?=[?!,)\]<'"`]| v%d| \(| \[flags\]| launches)}{$1aglv}g;
        s{${before}bv(?='s\b| → | Theme\b)}{aglv}g;
        s{\*\*bv\*\*}{**aglv**}g;
        # a Markdown code span built inside a Go raw string: ` + "`" + `bv` + "`" + `
        s{("`" \+ `)bv(` \+ "`")}{$1aglv$2}g;
        # A Go file with no variable named `bv` can take the plain rule: any
        # `bv` followed by a word is the command, wherever it sits (this is
        # what reaches multi-line raw strings such as the agent blurb). Decided
        # after the rules above so a second run reaches the same answer.
        unless ($_ =~ $GO_BINDS_BV) {
            s{${before}bv(?=[ \t]+[a-z]|'s\b)}{aglv}g;
            # ...and where a capitalised word, the end of a line, Markdown
            # emphasis or sentence punctuation follows. A quoted "bv" is a
            # directory name and stays, and so does `bv, 1` or `bv: 1`, which
            # is an issue id split by punctuation in a search fixture.
            s{(?<![\w./<:=#"`'-])bv(?![,:]\s*\d)(?=[ \t]+[A-Z]|[ \t]*$|\*\*|[.,;:)!?](?:\s|$))}{aglv}mg;
        }
        s{(\bfor )"bv"}{$1"aglv"}g;
    } else {
        s{`bv`}{`aglv`}g;
        s{`br`}{`agl`}g;
        s{${before}bv(?=[ \t]+(?:[a-z<\[]|--?[a-z])|[ \t]*$|[ \t]*[)|;&>`]|'s\b)}{aglv}mg;
        s{${before}br(?=[ \t]+(?:[a-z<\[]|--?[a-z])|[ \t]*$|[ \t]*[)|;&>`]|'s\b)}{agl}mg;
    }
    if ($is_prose) {
        # Docs, shell and config files have no identifiers named `bv`, so any
        # bare `bv` there is the command: "bv", [bv], 'bv', "use bv."
        s{${before}bv(?![\w/:=-]|\.\w)}{aglv}g;
        s{${before}br(?![\w/:=-]|\.\w)}{agl}g;
    }

    # --- environment variables --------------------------------------------
    s{\bBV_(?=[A-Z])}{AGLV_}g;
    s{\bBR_(?=[A-Z])}{AGL_}g;

    s{\x{1}H(\d+)\x{2}}{$held[$1]}g;
    return $_;
}

my @files = grep { in_scope($_) } split /\0/, `git ls-files -z`;
my @changed;
for my $f (@files) {
    next unless -f $f && !-l $f;
    open my $in, '<:raw', $f or die "read $f: $!";
    my $old = do { local $/; <$in> };
    close $in;
    next if $old =~ /\0/;    # binary
    my $is_prose = $f =~ m{(\.(md|sh|bash|ps1|ya?ml|toml|nix|txt)|(^|/)(Makefile|Dockerfile))$} ? 1 : 0;
    my $new = rebrand($old, $f =~ /\.go$/ ? 1 : 0, $is_prose);
    next if $new eq $old;
    push @changed, $f;
    next if $check;
    open my $out, '>:raw', $f or die "write $f: $!";
    print {$out} $new;
    close $out;
}

if ($check) {
    print "$_\n" for @changed;
    exit(@changed ? 1 : 0);
}
printf "rebranded %d of %d files in scope\n", scalar @changed, scalar @files;
