# katalon-automation (Claude Code plugin)

Team Claude skills for the Katalon.UI.Tests automation project — Katalon/Groovy code review, test scaffolding, failure analysis, Jira intake, and 10+ more.

Distributed as a [Claude Code plugin](https://docs.claude.com/en/docs/claude-code/plugins) with `.claude-plugin/plugin.json`. The legacy junction-based install (`install.ps1` / `install.sh`) is kept as a fallback.

## Requirements

- [Claude Code](https://docs.claude.com/en/docs/claude-code/overview) v2.1+ (`npm install -g @anthropic-ai/claude-code`)
- `git`
- Windows / macOS / Linux

## Installation (recommended — plugin mode)

### One-time setup for each team member

```bash
# 1. Add this repo as a marketplace in Claude Code
/plugin marketplace add nghiabui-kms/claude-skill

# 2. Install the plugin
/plugin install katalon-automation@katalon-automation-marketplace
```

That's it. Skills become available as `/katalon-automation:<skill-name>` (e.g., `/katalon-automation:katalon-code-review`).

### Updating

```bash
/plugin update katalon-automation
/reload-plugins
```

No restart needed. Hot-reload picks up changes immediately.

### Migrating from the old junction install

If you previously ran `install.ps1` / `install.sh`, run the cleanup script once:

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File .\migrate-to-plugin.ps1
```

This removes old junctions from `~/.claude/skills/` so they don't conflict with the plugin-namespaced skills.

## Local development (for skill authors)

When developing or testing a skill before committing, mount the repo as a local plugin:

```bash
# Run Claude Code with this repo loaded as a plugin for the session
claude --plugin-dir <path-to-repo>

# After editing a skill, reload without restarting
/reload-plugins
```

The `--plugin-dir` flag overrides any installed version of the same plugin for that session — perfect for testing changes you're about to PR.

## Fallback install (junction-based)

If your team isn't on Claude Code v2.1+ yet, or if `/plugin install` fails in your environment, use the legacy junction install:

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File .\install.ps1

# macOS / Linux
chmod +x install.sh
./install.sh
```

With this method, skills are unnamespaced — `/katalon-code-review` instead of `/katalon-automation:katalon-code-review`.

## Skills overview

| Skill | Purpose |
|---|---|
| `katalon-code-review` | Review Groovy/Katalon test code or PR diffs |
| `katalon-carrier-scanner` | Scan carrier info in test data |
| `katalon-codebase-scanner` | Index the codebase, find test cases / keywords / objects |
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

Invoke any with `/katalon-automation:<skill-name>` (plugin mode) or just `/<skill-name>` (fallback junction mode).

## Repo structure

```
claude-skill/
├── .claude-plugin/
│   ├── plugin.json                 # Plugin manifest
│   └── marketplace.json            # Marketplace listing (for /plugin install)
├── skills/
│   ├── katalon-code-review/
│   │   └── SKILL.md
│   └── ...
├── README.md
├── CONTRIBUTING.md
├── install.ps1                     # Legacy junction install (Windows)
├── install.sh                      # Legacy junction install (Unix)
└── migrate-to-plugin.ps1           # Cleanup old junctions when switching to plugin
```

## Troubleshooting

| Symptom | Resolution |
|---|---|
| `/katalon-automation:...` doesn't autocomplete | Run `/reload-plugins`. If still missing, check `/plugin list` shows `katalon-automation`. |
| `Plugin not found in marketplace` | Verify `/plugin marketplace list` shows `katalon-automation-team`. Re-add with `/plugin marketplace add <your-org>/claude-skill`. |
| Old `/katalon-code-review` (without prefix) still works alongside plugin | You have both junction install + plugin install. Run `migrate-to-plugin.ps1` to clean up. |
| `Plugin not loading` after edit | Run `/reload-plugins`. If issue persists, check `plugin.json` is valid JSON and `name` matches across plugin.json and marketplace.json. |
| Claude doesn't follow the skill | Rephrase request with more keywords from the skill's description, or invoke manually via `/katalon-automation:<skill>`. |

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md). The skill authoring rules are unchanged — only the install/distribution mechanism is new.

## License

Internal — for Katalon Automation team use only.
