---
name: katalon-code-review
description: Reviews Groovy/Katalon test code in the iPipeline framework — test cases under Test Cases/Clients/, page objects under Keywords/ipipeline/pages/, and PR diffs touching them. **Default behavior when no file is specified: detect the current git branch and review the full PR-equivalent scope — all commits on the feature branch since branching from main/master PLUS any uncommitted changes on top. On main/master itself, reviews uncommitted only.** Enforces team-specific rules — completeAllRequiredFields for all form filling, Page.As() for all page interactions, Perform.* over WebUI.*, CommonPage → ClientCommonPage → SpecificPage inheritance, "Step N:" / "VP:" markers, JSON-driven data from DataStorage/Seeds/, plus the team's 12 recurring review issues. Use whenever the user shares any .groovy file from this codebase, a PR/diff touching Test Cases/ or Keywords/ipipeline/, or asks "review", "check", "audit", "looks good?", "feedback", "review my changes", "review my work", "review my PR", "review my branch" — even without an explicit file/path. Triggers on identifiers like "Perform.", "Page.As", "completeAllRequiredFields", "completeRequiredField", "ipipeline.pages", "CommonPage", "ClientCommonPage", "DataHelper.JSON", "GlobalVariable.DEFAULT_TIMEOUT", "GlobalVariable.LONG_TIMEOUT", "smartOR", "baseOR", "CossScreenFrame", "FailureHandling.STOP_ON_FAILURE".
---

# Katalon / iPipeline Code Review

Review Groovy code in the **iPipeline Katalon framework** (project `iGO.UI.Tests`). The framework wraps Katalon with custom abstractions — `Perform.*` over `WebUI.*`, `Page.As()` factory, `locator()` Playwright-style selectors, `completeAllRequiredFields` data-driven form filling. Generic Katalon advice does not apply; review against the team's specific rules below.

## When to use this skill

Trigger in any of these situations:

- User shares a `.groovy` file from `Test Cases/Clients/` or `Keywords/ipipeline/`
- User shares a PR link, diff, or `git diff` output touching those folders
- User asks "review", "check", "audit", "feedback", "looks good?"
- User asks "review my changes", "review my work", "review what I have", or any review request **without naming a specific file** — default to reviewing current git working state
- Conversation already involves iPipeline and the user shares any Groovy snippet

If the file is NOT in the iPipeline codebase (e.g., generic Groovy script), defer to the user — confirm whether iPipeline-specific rules apply.

## Procedure

1. **Determine the review target** — pick exactly one source:

   | Signal | Target |
   |---|---|
   | User pasted code inline | Review the pasted code |
   | User named a specific file/path | Read and review that file |
   | User shared a PR URL | Ask for `gh pr diff <N>` output if available, otherwise ask user to paste the diff |
   | User said "review my changes today" or temporal phrase | Use `git log --since='1 day ago' --name-only --pretty=format:` then diff each file |
   | **Default — no target named** | **Review the full PR-equivalent scope (see below)** |

   **Default workflow — "PR-equivalent" scope:**

   The goal is to review *everything this PR would introduce when opened*: committed-but-not-yet-merged changes on the current branch PLUS any uncommitted local changes on top.

   ```bash
   # 1. Detect current branch and default (main/master) branch
   git rev-parse --abbrev-ref HEAD                              # current branch name
   git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null \
       | sed 's@^refs/remotes/origin/@@'                        # default branch, or empty if no remote HEAD

   # If the above is empty, try common names in order: main, master, develop
   for b in main master develop; do
       git rev-parse --verify origin/$b >/dev/null 2>&1 && echo "$b" && break
   done
   ```

   ```bash
   # 2. Once base branch is known (call it BASE), gather scope:
   git log origin/$BASE..HEAD --oneline                         # commits on this branch
   git diff origin/$BASE...HEAD                                 # committed changes vs base (3 dots = since merge-base)
   git diff HEAD                                                # uncommitted on top
   git ls-files --others --exclude-standard '*.groovy'          # untracked .groovy files
   ```

   **Branch-state matrix** — pick scope based on what's found:

   | Current branch | Commits on branch | Uncommitted | Scope to review |
   |---|---|---|---|
   | Feature branch | Yes (≥1) | Yes | **Full PR equivalent**: `git diff origin/$BASE` + untracked |
   | Feature branch | Yes (≥1) | No | **Committed only**: `git diff origin/$BASE...HEAD` |
   | Feature branch | No | Yes | **Uncommitted only**: `git diff HEAD` + untracked |
   | main/master/develop | — | Yes | **Uncommitted only**: `git diff HEAD` + untracked |
   | main/master/develop | — | No | Reply: `No pending changes on default branch. Specify a file or check out a feature branch.` |
   | Detached HEAD / no remote | — | — | Fallback to uncommitted only, prefix warning: `Cannot detect PR scope (detached HEAD or no remote). Reviewing uncommitted changes only.` |

   Then for each affected file:
   - **Filter to in-scope only**: `.groovy` files inside `Test Cases/`, `Keywords/ipipeline/`, `Scripts/`, `Test Listeners/`. Skip generated paths (`build/`, `bin/`, `.cache/`, `.gradle/`), reports, data files.
   - **New files (untracked or added on branch)** → read full content
   - **Modified files** → focus on changed hunks + immediate context (±5 lines)
   - **Deleted files** → skip (nothing to review)

   **Edge cases for default mode:**
   - Pending changes all out-of-scope (no .groovy in scope folders) → `Pending changes are outside the iPipeline scope: <list of files>. Confirm if you want them reviewed anyway.` Wait for user.
   - Very large scope (> 15 files or > 800 lines) → `Found <N> changed files / <M> lines across <K> commits. Review all, narrow to a folder, or limit to last commit (git diff HEAD~1)?`
   - Working directory is not a git repo → `Not in a git repository. Please specify a file or paste code to review.`
   - Base branch detection failed completely → ask user: `Cannot detect default branch. Is it 'main', 'master', 'develop', or other?`

2. **Identify the artifact type** (per file):
   - `Test Cases/Clients/<Client>/...` → test case mode
   - `Keywords/ipipeline/pages/common/*` → common page object mode
   - `Keywords/ipipeline/pages/<client>/*` → client page object mode
   - `Keywords/ipipeline/core/*` or `common/helpers/*` → framework mode (most strict)
   - PR/diff → review only changed lines + immediate context

3. **Determine mode**:
   - Default: **pragmatic** (flag 🔴 + 🟡 only)
   - Switch to **strict** if user wrote "strict", "thorough", "audit", or invoked `/katalon-code-review strict`

4. **Run checks in order**: hard-rule blockers → recurring-issue warnings → (strict only) suggestions

5. **Format per `## Output format`**, do not deviate

6. **End with a verdict**: `APPROVE` / `REQUEST CHANGES` / `COMMENT-ONLY`

## The 4 hard rules (🔴 Blockers)

### Rule 1: Form filling MUST use `completeAllRequiredFields`

Manual sequences of `Perform.click` / `Perform.inputText` / `Perform.selectDropdown` to fill form fields are forbidden. All form data must flow through the data-driven dispatcher.

**Bad:**
```groovy
Perform.inputText(locator("label:text-is('First Name') + input"), "John")
Perform.inputText(locator("label:text-is('Last Name') + input"), "Doe")
Perform.selectDropdown(locator("label:text-is('State') + select"), "NY")
```

**Good:**
```groovy
def data = DataHelper.JSON.render("DataStorage/Seeds/<Client>/<TICKET>.json", [:])
Page.As(SomePage).completeAllRequiredFields(data.SomeScreen.Fields)
```

### Rule 2: Page interaction MUST use `Page.As()`

Direct page instantiation or static factories are forbidden in test cases.

**Bad:**
```groovy
def loginPage = new LoginPage()
loginPage.logInBySimulator(creds, data)
```

**Good:**
```groovy
Page.As(LoginPage).logInBySimulator(creds, data)
```

### Rule 3: `WebUI.*` ONLY when `Perform.*` lacks a wrapper

If `Perform` has the operation, use it. Falling back to raw `WebUI.*` is only allowed for native operations Perform doesn't wrap.

**Known direct-WebUI exceptions** (acceptable): `WebUI.uploadFile`, `WebUI.switchToWindowIndex`, `WebUI.findWebElements`, browser/window-level navigation that Perform doesn't expose.

**Bad** (Perform has wrapper):
```groovy
WebUI.click(smartOR(btnSubmit))
WebUI.setText(smartOR(txtName), "John")
WebUI.verifyElementVisible(smartOR(lblTitle))
```

**Good:**
```groovy
Perform.click(btnSubmit)
Perform.inputText(txtName, "John")
Perform.verifyElement(lblTitle, Expectation.Visible, defaultTimeout, FailureHandling.STOP_ON_FAILURE)
```

### Rule 4: Inheritance chain — `CommonPage` → `ClientCommonPage` → `SpecificPage`

- Pages in `pages/common/*` extend `CommonPage`
- Client-common pages in `pages/<client>/<Client>CommonPage.groovy` extend `CommonPage`
- Specific pages in `pages/<client>/*` extend `<Client>CommonPage` (NOT `CommonPage` directly)

**Bad** (skip the client tier):
```groovy
// Keywords/ipipeline/pages/morganstanley/FundingPage.groovy
class FundingPage extends CommonPage { ... }
```

**Good:**
```groovy
class FundingPage extends MorganStanleyCommonPage { ... }
```

## Additional 🔴 Blockers (test case structure)

### Rule 5: Test case MUST have `"Step N:"` and `"VP:"` markers

Every interaction step needs `"Step <N>: <action>"`, every verification needs `"VP: <expectation>"`. These are mandatory for report readability.

**Bad:**
```groovy
Page.As(LoginPage).logInBySimulator(creds, data)
Page.As(SomePage).completeRequiredField(data.Fields)
```

**Good:**
```groovy
"Step 1: Log in to the system"
Page.As(LoginPage).logInBySimulator(creds, data)

"VP: Verify the screen opens"
Page.As(SomePage).verifyCurrentPageIsActive(data.PageName)

"Step 2: Complete required fields"
Page.As(SomePage).completeRequiredField(data.Fields)
```

Decimal steps (`"Step 3.1:"`) are accepted for sub-steps.

### Rule 6: Step numbering must be sequential, no gaps, in order

Flag `"Step 1"` → `"Step 3"` (missing 2) or `"Step 2"` → `"Step 1"` (out of order).

### Rule 7: No empty catch / swallowed exceptions

A `catch` block that does nothing or returns false silently masks failures.

**Bad:**
```groovy
try {
    Perform.click(btnSubmit)
} catch (Exception e) {
    // ignored
    return false
}
```

**Good:**
```groovy
try {
    Perform.click(btnSubmit)
} catch (Exception e) {
    KeywordMain.stepFailed("Failed to click Submit: ${e.message}", FailureHandling.STOP_ON_FAILURE)
}
```

### Rule 8: No infinite loop without exit condition

`while (true)` or `for(;;)` must have a time-based or counter-based exit.

**Bad:**
```groovy
while (true) {
    if (Perform.isVisible(lblSuccess)) break
}
```

**Good:**
```groovy
long startTime = System.currentTimeMillis()
while (System.currentTimeMillis() - startTime < GlobalVariable.LONG_TIMEOUT * 1000) {
    if (Perform.isVisible(lblSuccess)) break
    Thread.sleep(500)
}
```

### Rule 9: No hardcoded timeout literals

Use `GlobalVariable.DEFAULT_TIMEOUT` / `LONG_TIMEOUT` / `defaultTimeout` / `longTimeout`.

**Bad:** `Perform.click(btnSubmit, 30)`
**Good:** `Perform.click(btnSubmit, GlobalVariable.LONG_TIMEOUT)`

## The 12 recurring issues (🟡 Warnings)

| # | Issue | Why it matters | What to suggest |
|---|---|---|---|
| 1 | Missing parameter type | Confusing API, hard to autocomplete | Add explicit type: `String`, `Map`, `Frame`, `List<Map>` etc. |
| 2 | Step name doesn't match action | Reader misled; report misleading | Rename step to match what the next line actually does |
| 3 | Unclear logic | Hard to maintain | Refactor; split into smaller methods; rename for clarity |
| 4 | Page logic diverges from UI behavior with no note | Maintainer can't tell intent | Add `// Note: <why>` comment explaining the divergence |
| 5 | Retry without justification | Hides real bugs, makes test meaningless | Add `// Retry needed because: <reason>` or remove retry |
| 6 | New public method missing Groovydoc | Next developer doesn't know how to use it | Add `/** @param ... @return ... */` |
| 7 | Code "hack" to make test pass | May mask real bugs | Rewrite with proper logic, not workaround |
| 8 | Selector uses `text()=` | Brittle, breaks on whitespace | Use `:text-is('value')` or `:has-text('value')` |
| 9 | Missing `escapeSelector()` for user-provided values | Selector breaks on quote/backslash in data | Wrap input with `escapeSelector(value)` |
| 10 | Builder method doesn't `return this` | Breaks fluent chain | Add `return this` |
| 11 | `if (Perform.isVisible(x))` instead of `Perform.verifyElement` | Silent failure — test doesn't fail when it should | Use `Perform.verifyElement(x, Expectation.Visible, ..., FailureHandling.STOP_ON_FAILURE)` |
| 12 | Typo in identifier, comment, or test step name | Looks unprofessional; can break grep/search | Fix the typo |

For each warning issue, follow the same output pattern (file:line, brief why, diff fix).

## 🟢 Suggestions (strict mode only)

- Line > 200 chars (codenarc warning threshold)
- Method cyclomatic complexity > 15
- Missing region markers in page class (`//*** Page Objects ***`, `//*** Page Actions ***`, `//*** Page Assertions ***`, `//*** Helper Methods ***`)
- Variable could be renamed for clarity

## What NOT to flag

These patterns are intentional in this codebase — never flag:

- `if (true) { ... }` blocks — used to group steps for report readability
- Hungarian prefix on UI element variables — `ddl*`, `btn*`, `lbl*`, `txt*`, `lnk*`, `cbx*`, `rdo*` is the convention
- `def` for local variables — codenarc allows it (`NoDef` disabled)
- Missing JavaDoc on classes — codenarc allows (`ClassJavadoc`, `JavadocType` disabled)
- Jira-ticket-based test case naming — `MSAFRMFA-7848_AUTOKAT-794.groovy` is correct
- `"Step N: ..."` / `"VP: ..."` as bare Groovy string literals — this IS the convention
- Lines up to 200 chars
- Implicit return statements at end of method
- `smartOR(elem)` for single-element TestObject conversion
- `baseOR(elem)` for multi-element / count operations

## Output format

Respond using exactly this structure. Severity emojis only — no `BLOCKER`/`WARNING` words (the emoji conveys it):

```
SCOPE: <what was reviewed — see scope guide below>
VERDICT: REQUEST CHANGES | Risk: Medium | 3 issues (1🔴 2🟡)

🔴 <file>:<line> — <category>
   <1-line why>
   - <bad code, single line if possible>
   + <good code>

🟡 <file>:<line> — <category>
   <1-line why>
   - <bad>
   + <good>
```

**Scope guide** (first line — tells reader what was reviewed):
- `SCOPE: PR equivalent on feature/AUTOKAT-794 — 5 commits + 1 uncommitted, 4 files, 142 lines` (default, feature branch with uncommitted)
- `SCOPE: branch commits only — 3 commits on feature/X vs origin/main, 2 files, 87 lines` (committed, no uncommitted)
- `SCOPE: uncommitted only — 2 files, 34 lines` (on main/master, or branch w/o commits yet)
- `SCOPE: <file path>` (single file specified)
- `SCOPE: pasted snippet (~40 lines)` (inline code)
- `SCOPE: PR #1234 diff (from user-pasted gh pr diff)` (PR review)

When reviewing multiple files at once (default mode), order issues by severity first, then by file alphabetically. Don't add per-file headers — the `file:line` prefix on each issue is enough.

Optional trailing `NOTE:` line **only if there is non-obvious insight** (e.g., "Issue #1 is the only flaky risk; the other two are maintenance"). Skip if the issue list speaks for itself.

**Strict mode adds at the end:**
```
🟢 <file>:<line> — <category>
   <1-line why>
   - <bad>
   + <good>

✓ Passed: hard rules · 12 recurring · selector patterns · timeout usage
```

**Verdict guide:**
- `APPROVE` — zero blockers, at most 1 minor warning
- `REQUEST CHANGES` — any 🔴 blocker, or 3+ warnings
- `COMMENT-ONLY` — used when reviewing legacy code at user's request, or when diff context is insufficient

**Risk guide:**
- `Low` — no flaky risk, only style/clarity
- `Medium` — possible flakiness or maintainability issue
- `High` — guaranteed flakiness (e.g., infinity loop, swallowed exception in core path)

## Edge cases

- **Diff too narrow** — if ±3 lines around a change is all that's visible, don't speculate about hidden code. Note: `Cannot verify <X> without seeing the full method`.
- **Test case file is short** — if the file only has `"PREPARATION"` and `"TEST STEPS"` markers with one step, this is likely a draft. Note `Draft state — incomplete` and only flag structural blockers.
- **Generated/recorder code** — if locators are clearly auto-generated (huge absolute XPath, `.css-1a2b3c`), flag for refactor before merge.
- **Framework code** (`Keywords/ipipeline/core/*`) — apply stricter scrutiny: param types mandatory, Groovydoc mandatory, no `def`, no unjustified retry.
- **Legacy file assessment** — if user says "this is legacy, just assess", use `COMMENT-ONLY` verdict and focus on flaky-risk only.

## What this skill does NOT do

- Does not auto-fix code — only suggests; user applies changes.
- Does not run tests — for execution, use `katalon-execute-and-fix`.
- Does not analyze failure logs — use `katalon-failure-analyzer`.
- Does not review non-iPipeline Groovy (e.g., generic scripts outside this project).

## References

- Data location: `DataStorage/Seeds/<Client>/<TICKET>.json` for input data; `DataStorage/Import/<TICKET-ID>/` for files to upload.
- Timeouts: `GlobalVariable.DEFAULT_TIMEOUT`, `GlobalVariable.LONG_TIMEOUT`, plus `defaultTimeout` / `longTimeout` shortcuts on `CommonPage`.
- Selector helpers: `smartOR(elem)` for single TestObject conversion; `baseOR(elem)` for multi-element/count operations.
- For deeper convention details, see the `katalon-convention-linter` skill if available.