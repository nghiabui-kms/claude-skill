#!/usr/bin/env bash
# renumber_steps.sh — renumber "Step N:" labels in iPipeline/Katalon Groovy test scripts.
#
# Uses Perl, which is pre-installed on macOS (every version) and virtually every Linux distro.
# No Python or other dependencies required.
#
# Usage:
#   ./renumber_steps.sh <file>                # overwrite in place
#   ./renumber_steps.sh <file> --dry-run      # print result to stdout
#   ./renumber_steps.sh <file> -o <output>    # write to a different file

set -euo pipefail

show_usage() {
  cat >&2 <<'EOF'
Usage: renumber_steps.sh <file> [--dry-run] [-o <output>]

Renumber "Step N:" labels in a Groovy/iPipeline test script:
  - Top-level "Step N:" labels become 1, 2, 3, ...
  - Steps inside an `if (true) { ... }` block become "Step N.M:"
    (N = most recent top-level step, M = 1, 2, 3, ... inside the block)
  - Overwrites the input file in place unless --dry-run or -o is given.
EOF
}

FILE=""
OUTPUT=""
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    -o)        OUTPUT="${2:?-o requires an argument}"; shift 2 ;;
    -h|--help) show_usage; exit 0 ;;
    -*)        echo "Unknown flag: $1" >&2; show_usage; exit 1 ;;
    *)
      if [[ -z "$FILE" ]]; then
        FILE="$1"
      else
        echo "error: too many positional arguments" >&2
        show_usage
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$FILE" ]]; then
  echo "error: file argument required" >&2
  show_usage
  exit 1
fi

if [[ ! -f "$FILE" ]]; then
  echo "error: file not found: $FILE" >&2
  exit 1
fi

# Pass arguments to the embedded Perl program via environment variables
# to avoid shell-quoting headaches with file paths that contain spaces.
export RS_FILE="$FILE"
export RS_OUTPUT="$OUTPUT"
export RS_DRY_RUN="$DRY_RUN"

exec perl -e '
use strict;
use warnings;

binmode(STDOUT, ":encoding(UTF-8)");
binmode(STDERR, ":encoding(UTF-8)");

my $file    = $ENV{RS_FILE};
my $output  = $ENV{RS_OUTPUT};
my $dry_run = $ENV{RS_DRY_RUN};

open(my $fh, "<:encoding(UTF-8)", $file) or die "Cannot open $file: $!\n";
my @lines = <$fh>;
close($fh);

my $main_counter  = 0;
my $sub_counter   = 0;
my $brace_depth   = 0;
my $if_true_entry = undef;   # undef => not inside an if(true) block
my $top_changes   = 0;
my $sub_changes   = 0;

my @out;

for my $line (@lines) {
    my $starts_if_true = $line =~ /\bif\s*\(\s*true\s*\)\s*\{/;

    if ($line =~ /"Step\s+\d+(?:\.\d+)?\s*:/) {
        my $new_num;
        if (defined $if_true_entry) {
            $sub_counter++;
            $new_num = "$main_counter.$sub_counter";
            $sub_changes++;
        } else {
            $main_counter++;
            $sub_counter = 0;
            $new_num = "$main_counter";
            $top_changes++;
        }
        $line =~ s/"Step\s+\d+(?:\.\d+)?\s*:/"Step $new_num:/;
    }

    push @out, $line;

    # Count braces on this line (idiomatic Perl: scalar(() = ...) gives match count).
    my $opens  = () = $line =~ /\{/g;
    my $closes = () = $line =~ /\}/g;

    if ($starts_if_true && !defined $if_true_entry) {
        # Entry depth is the brace depth BEFORE this lines braces are counted.
        $if_true_entry = $brace_depth;
    }

    $brace_depth += $opens - $closes;

    if (defined $if_true_entry && $brace_depth <= $if_true_entry) {
        $if_true_entry = undef;
    }
}

my $new_text = join("", @out);

if ($dry_run) {
    print $new_text;
} else {
    my $dst = ($output ne "") ? $output : $file;
    open(my $out_fh, ">:encoding(UTF-8)", $dst) or die "Cannot write $dst: $!\n";
    print $out_fh $new_text;
    close($out_fh);
    print "Renumbered $top_changes top-level step(s) and $sub_changes sub-step(s). Wrote: $dst\n";
}
'