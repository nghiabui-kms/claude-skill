---
name: katalon-step-renumber
description: Renumber "Step N:" labels in iPipeline/Groovy test scripts so they run sequentially from 1, with sub-numbering N.M for steps nested inside `if (true) { ... }` blocks. Use whenever the user asks to fix, correct, renumber, reorder, resequence, or clean up step numbers in a test script — including phrasings like "step numbers are off", "Step 7 is duplicated", "shift the steps", "the numbering is wrong after I added a step", "fix the test step numbering", or any time they share a Groovy/iPipeline test file and mention the step labels being wrong. Also use this skill proactively when reviewing such a file and noticing duplicate or out-of-order `"Step N:"` labels.
---

# katalon-step-renumber

Fixes `"Step N:"` labels in iPipeline / Groovy test scripts (e.g. `*.groovy` automation files using `Page.As(...)` patterns).

## When this applies

The file contains step labels written as bare string statements, like:

```groovy
"Step 1: Login to the system"
doLogin()

"Step 2: Verify the order"
verifyOrder()
```

The numbers commonly drift out of sync when steps are added, removed, or duplicated during editing (e.g. two consecutive `"Step 7:"` lines, or a jump from `"Step 11"` to `"Step 27"`).

## Numbering rules

1. **Top-level steps** are renumbered sequentially from 1: every `"Step N:"` that is not inside an `if (true) { ... }` block becomes `"Step 1:"`, `"Step 2:"`, `"Step 3:"`, … in the order they appear in the file.
2. **Steps inside an `if (true) { ... }` block** become `"Step N.M:"`, where:
   - `N` is the most recent top-level step number (the one just above the `if (true)`)
   - `M` starts at 1 and increments for each step inside the block
3. Only `if (true) { ... }` triggers sub-numbering. Other blocks (`Page.As(...).with { ... }`, plain `{}` blocks, etc.) do **not** — steps inside them are still treated as top-level.
4. Nesting is tracked by counting `{` and `}`. Braces inside `with { ... }` or other inner blocks are handled correctly; the script only exits sub-numbering when the outer `if (true)` block closes.

## How to run it

The script overwrites the input file in place by default. If the user uploaded a file, copy it to a writable location first (uploads are read-only).

```bash
# Default: overwrite in place
python3 ${SKILL_DIR}/scripts/renumber_steps.py path/to/test.groovy

# Preview without writing
python3 ${SKILL_DIR}/scripts/renumber_steps.py path/to/test.groovy --dry-run

# Write to a different file
python3 ${SKILL_DIR}/scripts/renumber_steps.py path/to/test.groovy -o path/to/fixed.groovy
```

The script prints a summary like `Renumbered 28 top-level step(s) and 3 sub-step(s).`

## Typical workflow

1. User shares a `.groovy` test file (uploaded or pasted) and asks to fix the step numbering.
2. Copy the file from `/mnt/user-data/uploads/` to `/home/claude/` (uploads are read-only).
3. Run the script in default (in-place) mode on the copy.
4. Use `present_files` to return the renumbered file to the user.
5. Optionally show a before/after `grep -n '"Step' file` so they can verify quickly.

## Limitations to mention if relevant

- Brace counting is naive — it does not skip braces that appear inside string literals or comments. iPipeline test scripts in practice don't put `{` or `}` inside strings/comments, so this is fine for the intended use case. If the user has such a file, warn them and suggest manual review.
- Only `if (true)` is special-cased. If the user uses other "always-true" wrappers (e.g. `if (1 == 1)`), they would need to be normalized first or the script extended.
- The regex matches `"Step <digits>(.<digits>)?:` — it ignores labels with letters (e.g. `"Step 5a:"`) or extra prefixes (e.g. `"VP: Verify ..."`).