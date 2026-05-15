#!/usr/bin/env python3
"""
Renumber "Step N:" labels in Groovy/iPipeline test scripts.

Rules:
  - Top-level "Step N:" labels are renumbered sequentially: 1, 2, 3, ...
  - "Step N:" labels nested inside an `if (true) { ... }` block are
    renumbered as "Step N.M:" where N is the most recent top-level step
    number and M increments from 1 inside the block.
  - Brace tracking determines nesting. Other block types (e.g.
    `with { ... }`) do NOT trigger sub-numbering — only `if (true) { ... }`.

Usage:
  python renumber_steps.py <file>              # overwrite in place
  python renumber_steps.py <file> --dry-run    # print result to stdout
  python renumber_steps.py <file> -o <out>     # write to a different file
"""

import argparse
import re
import sys
from pathlib import Path

STEP_RE = re.compile(r'"Step\s+\d+(?:\.\d+)?\s*:')
IF_TRUE_RE = re.compile(r'\bif\s*\(\s*true\s*\)\s*\{')


def renumber(text: str) -> tuple[str, int, int]:
    """Return (renumbered_text, top_level_count, sub_count)."""
    lines = text.split('\n')
    output = []

    main_counter = 0
    sub_counter = 0

    brace_depth = 0
    # Depth at which we entered the outermost `if (true)` block, or None.
    if_true_entry_depth: int | None = None

    top_changes = 0
    sub_changes = 0

    for line in lines:
        starts_if_true = bool(IF_TRUE_RE.search(line))
        step_match = STEP_RE.search(line)

        if step_match:
            inside_if_true = if_true_entry_depth is not None
            if inside_if_true:
                sub_counter += 1
                new_num = f'{main_counter}.{sub_counter}'
                sub_changes += 1
            else:
                main_counter += 1
                sub_counter = 0  # reset for the next if(true) block
                new_num = str(main_counter)
                top_changes += 1

            line = STEP_RE.sub(f'"Step {new_num}:', line, count=1)

        output.append(line)

        # Update brace depth AFTER we've decided this line's classification.
        opens = line.count('{')
        closes = line.count('}')

        # Mark entry to if(true) using the depth BEFORE this line's braces.
        if starts_if_true and if_true_entry_depth is None:
            if_true_entry_depth = brace_depth

        brace_depth += opens - closes

        # Exit the if(true) block when we close back down to entry depth.
        if if_true_entry_depth is not None and brace_depth <= if_true_entry_depth:
            if_true_entry_depth = None

    return '\n'.join(output), top_changes, sub_changes


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('file', help='Path to the script file to renumber')
    ap.add_argument('-o', '--output', help='Write to this path instead of overwriting')
    ap.add_argument('--dry-run', action='store_true', help='Print result to stdout, do not write')
    args = ap.parse_args()

    src = Path(args.file)
    if not src.is_file():
        print(f'error: file not found: {src}', file=sys.stderr)
        return 1

    text = src.read_text(encoding='utf-8')
    new_text, top, sub = renumber(text)

    if args.dry_run:
        sys.stdout.write(new_text)
        return 0

    dst = Path(args.output) if args.output else src
    dst.write_text(new_text, encoding='utf-8')
    print(f'Renumbered {top} top-level step(s) and {sub} sub-step(s). Wrote: {dst}')
    return 0


if __name__ == '__main__':
    sys.exit(main())