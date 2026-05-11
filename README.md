# claude-skill

Team Claude skills for the automation team — standardize Katalon/Groovy workflows, reduce time spent on repetitive tasks, cut down on flaky tests, and align on shared conventions.

Each skill is a folder containing a `SKILL.md` that Claude Code auto-loads when you work in a Katalon project. Some skills can also be invoked manually via `/skill-name` in Claude Code.

## Requirements

- [Claude Code](https://docs.claude.com/en/docs/claude-code/overview) installed (`npm install -g @anthropic-ai/claude-code`)
- Windows 10+ (PowerShell) or macOS / Linux (bash)
- `git`

## Installation

### Windows

```powershell
# Clone the repo anywhere (e.g. D:\dev\claude-skill)
git clone <REPO_URL> D:\dev\claude-skill
cd D:\dev\claude-skill

# Run install (no Admin required — uses directory junctions)
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### macOS / Linux

```bash
git clone <REPO_URL> ~/dev/claude-skill
cd ~/dev/claude-skill

chmod +x install.sh
./install.sh
```

After installation, **restart Claude Code** (`exit`, then `claude`) to load the new skills.

Verify inside Claude Code:

```
What skills are available?
```

Or type `/katalon-` — autocomplete should list the skills.

## Updating

```bash
cd <repo-folder>
git pull
```

You do **not** need to re-run `install.ps1` / `install.sh` — junctions/symlinks automatically follow updated files. Only re-run install when:
- A **new** skill is added to the repo
- A skill is renamed or deleted

After updating, restart Claude Code.

## Skills overview

| Skill | Purpose |
|---|---|
| `katalon-carrier-scanner` | Scan carrier info in test data |
| `katalon-codebase-scanner` | Index the Katalon codebase, find test cases / keywords / objects |
| `katalon-confirm-comment-drafter` | Draft team-standard confirmation comments |
| `katalon-convention-linter` | Lint Katalon code against team conventions |
| `katalon-execute-and-fix` | Run tests and auto-fix simple failures |
| `katalon-failure-analyzer` | Analyze logs/reports when tests fail |
| `katalon-jira-confirm-poster` | Post confirmations to Jira tickets |
| `katalon-jira-task-reader` | Read Jira tasks to extract requirements |
| `katalon-maintenance-applier` | Apply maintenance patterns to legacy tests |
| `katalon-similar-testcase-finder` | Find similar existing test cases to reuse |
| `katalon-task-intake` | Intake new tasks, create work plans |
| `katalon-testdata-mapper` | Map test data between environments |
| `katalon-testscript-generator` | Generate boilerplate test scripts |
| `katalon-workflow-router` | Route requests to the right skill |
| `katalon-code-review` | Review Groovy/Katalon code or PR diffs |

See the `SKILL.md` inside each folder for full details.

## How skills work

- **Auto-invocation**: Claude Code reads the `description` from the frontmatter and auto-loads a skill when the context matches (e.g., you paste a Katalon test case → `katalon-code-review` may activate on its own).
- **Manual invocation**: type `/skill-name` to call a specific skill (e.g., `/katalon-code-review`). Useful when you want to guarantee a skill is used, or when the skill has `disable-model-invocation: true`.

Tip: if a skill doesn't auto-trigger, rephrase your request with relevant keywords (e.g., "review this Katalon test case…") or invoke it manually.

## Repo structure

```
claude-skill/
├── README.md
├── CONTRIBUTING.md
├── install.ps1                       # Windows
├── install.sh                        # macOS / Linux
├── skills/
│   ├── katalon-code-review/
│   │   └── SKILL.md
│   ├── katalon-carrier-scanner/
│   │   └── SKILL.md
│   └── ...
└── _shared/                          # Helper scripts shared across skills
    └── scripts/
        ├── find_latest_report.py
        └── parse_junit.py
```

After running `install`, each folder under `skills/` is linked as a junction (Windows) or symlink (macOS/Linux) into `~/.claude/skills/`.

## Troubleshooting

| Symptom | Resolution |
|---|---|
| `/skill-name` doesn't appear in autocomplete | Re-run the install script, restart Claude Code |
| `Unknown skill: <name>` | Skill folder is missing `SKILL.md` or has invalid frontmatter. See `CONTRIBUTING.md` |
| Skill is loaded but Claude doesn't follow it | Rephrase the request more explicitly, or invoke manually via `/skill-name` |
| Windows reports "operation requires elevation" | Junctions don't need admin — re-check the script uses `mklink /J`, not `/D` |
| macOS/Linux: deleted skills still appear | Remove the symlink manually from `~/.claude/skills/`, then re-run `install.sh` |

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md) for how to add new skills, naming conventions, and the PR review checklist.

## License

Internal — for team use only.