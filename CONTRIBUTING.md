# Contributing skills

Guide for team members adding or modifying skills in this repo.

## Philosophy

- **One skill = one clear responsibility.** Don't bundle "scan codebase + generate test + run test" into a single skill — split into three and let Claude chain them.
- **A skill is team knowledge, not a one-off script.** Write it so a new team member six months from now can still understand and use it.
- **The `description` field decides 80% of whether a skill ever gets used.** Invest more time crafting the description than writing the body.

## Workflow for adding a skill

1. Branch from `main`: `git checkout -b add-skill/<skill-name>`
2. Create folder `skills/<skill-name>/`
3. Add `SKILL.md` (template below)
4. Test locally: run `install.ps1` / `install.sh`, restart Claude Code, verify it works
5. Commit using the convention (below)
6. Open a PR and request review from at least one team member
7. Merge after passing the review checklist

## Naming conventions

### Skill folder name

- Lowercase, hyphen-separated: `katalon-locator-helper` ✅, `KatalonLocatorHelper` ❌
- Start with a **domain prefix**:
  - `katalon-` for skills that interact with Katalon Studio / test code
  - `groovy-` for pure Groovy skills (not Katalon-dependent)
  - `ci-` for CI/CD skills
  - `jira-` for Jira-interaction skills
- The name should describe an **action** or **role**:
  - `katalon-failure-analyzer` ✅ (clear role)
  - `katalon-helper` ❌ (too vague)
- Avoid collisions with Claude Code built-in commands (`/init`, `/review`, `/security-review`, `/help`).

### Name in frontmatter

Must **exactly match** the folder name.

```yaml
# skills/katalon-code-review/SKILL.md
---
name: katalon-code-review   # must match folder name
---
```

## SKILL.md structure

```markdown
---
name: <skill-name-matching-folder>
description: <1–2 sentences, see guidance below>
# Optional:
# disable-model-invocation: true    # Only allow manual /skill-name invocation
# user-invocable: false             # Only Claude can auto-invoke, user can't /
---

# <Skill Display Name>

## When to use this skill
<Specific contexts and trigger signals>

## What this skill does
<What the skill does, what the output looks like>

## Procedure
<Steps Claude follows when the skill is active>

## Examples (good vs bad)
<Code examples — the most important section; invest here>

## References
<Links to supporting files inside the skill folder, if any>
```

## Description — the most important field

This is the only field Claude reads to decide whether to use a skill. Write it badly → the skill never triggers.

### Formula

```
<Verb> + <object> + "Use when..." + <trigger scenarios> + <keywords>
```

### Good vs bad examples

❌ **Vague, won't trigger:**
```yaml
description: Helps with Katalon code
```

❌ **Too broad, triggers on everything:**
```yaml
description: Code review tool
```

✅ **Specific, triggers correctly:**
```yaml
description: Reviews Groovy/Katalon test code for flaky-test risks, convention violations, and POM anti-patterns. Use when the user shares Katalon test case code, custom keyword, page object class, or asks to review a pull request / diff containing Groovy or Katalon code. Triggers on keywords like "review", "check", "audit", "WebUI.", "@Keyword", "TestObject", "PR diff".
```

### Tips

- **Push, don't pull**: say "Use whenever..." not "Can be used for..."
- Include **terms the team actually uses** (mix English/local language is fine if natural): "review code", "check flaky", "convention"
- Include **code identifiers** likely to appear in context: `WebUI.`, `@Keyword`, `TestObject`, `findTestObject`
- Avoid description overlap across skills — if two descriptions are too similar, Claude will pick the wrong one
- Stay well under the **~15,000 character** limit (see [this limit](https://blog.fsck.com/2025/12/17/claude-code-skills-not-triggering)) — 200–500 characters is usually enough

## Body — best practices

### Length

- Target **< 300 lines**. Over 500 lines → split into reference files.
- Short sentences, bullet points, code examples > long prose.

### Recommended structure

1. **When to use** — specific context (can be longer than the description)
2. **Procedure** — clear, numbered steps for Claude to follow
3. **Examples** — `good` vs `bad` code, the more concrete the better
4. **Edge cases** — situations that need special handling
5. **Output format** — exact format Claude should return results in (markdown table, JSON, list…)

### Large reference files

If you need to bundle long documentation (>200 lines), split it into a separate file and **reference it from SKILL.md**:

```
skills/katalon-failure-analyzer/
├── SKILL.md                          # Main workflow
└── references/
    ├── common-errors.md              # 200+ error types
    └── log-patterns.md
```

In SKILL.md:

```markdown
## Common error patterns
For the full list of error patterns, read `references/common-errors.md` when encountering an unknown stacktrace.
```

Claude only reads references when needed → saves context window.

### Shared resources

Python / Groovy scripts used by multiple skills → place in `_shared/scripts/`. Reference from SKILL.md with a relative path:

```markdown
Run `python ../_shared/scripts/parse_junit.py <path>` to extract a failure summary.
```

## Code/commit conventions

### Commit messages

```
<type>(<skill-name>): <subject>

<optional body>
```

`type`:
- `feat`: new skill
- `fix`: fix existing skill
- `docs`: README / CONTRIBUTING changes only
- `refactor`: refactor without behavior change

Example:
```
feat(katalon-code-review): add POM anti-pattern checks

Detects when test cases call WebUI.* directly instead of going
through page object methods. Includes 5 example fixes.
```

### Branches

- `add-skill/<skill-name>` — adding a new skill
- `fix-skill/<skill-name>` — fixing a skill
- `docs/<scope>` — doc-only changes

## PR Review Checklist

Reviewers use this checklist when reviewing skill PRs:

### Structure
- [ ] Folder name matches the `name:` in frontmatter
- [ ] Correct domain prefix (`katalon-`, `groovy-`, `ci-`, `jira-`)
- [ ] No collision with existing skill names or built-in commands

### Frontmatter
- [ ] Has both `name` and `description`
- [ ] Description starts with a verb, includes "Use when..."
- [ ] Description contains specific keywords, not generic phrases
- [ ] If skill has side-effects (deploy, delete, push) → `disable-model-invocation: true` is set

### Body
- [ ] Under 300 lines (or reference files are split out)
- [ ] Contains clear good vs bad examples
- [ ] Procedure is numbered, not vague
- [ ] Output format is clearly described
- [ ] No hardcoded credentials, internal URLs, or personal paths

### Testing
- [ ] Author has run `install` locally and verified the skill loads
- [ ] Author has tested at least 2 prompts: one auto-trigger, one manual `/skill-name`
- [ ] PR description includes a screenshot or pasted example of a successful run

### Other
- [ ] No large binary files, logs, or caches committed
- [ ] If new scripts added to `_shared/` → they have comments and are referenced by some skill

## Testing a skill locally before pushing

```bash
# After creating a new skill
cd <repo-root>
# Windows
.\install.ps1
# macOS/Linux
./install.sh

# Restart Claude Code
exit
claude

# Test 1: verify the skill loads
> What skills are available?

# Test 2: auto-trigger
> <prompt that naturally contains keywords from the description>

# Test 3: manual invoke
> /<skill-name>
```

If the skill doesn't trigger in Test 2, tighten the description and retry.

## FAQ

**Q: I want the skill to run only when called manually, never auto-invoked.**
→ Add `disable-model-invocation: true` to the frontmatter.

**Q: Can a skill call another skill?**
→ Yes. In SKILL.md, write "After completing X, invoke the `katalon-failure-analyzer` skill to ..." — Claude will chain them.

**Q: When should I use `references/` instead of writing in SKILL.md directly?**
→ When the content exceeds 200 lines, or it's reference material only needed in some cases (not every run of the skill).

**Q: Can a skill read/edit files in the project?**
→ Yes. Claude Code has file-system access to the current project. The skill should specify exactly which files Claude needs to read and in what format.