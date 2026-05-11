#!/usr/bin/env bash
# install.sh
# Install team Claude skills by creating symlinks in ~/.claude/skills/
# pointing to skill folders in this repo.
#
# Usage:
#   ./install.sh             # Install
#   ./install.sh --uninstall # Remove all symlinks created by this script

set -euo pipefail

# --- Paths ---
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SOURCE="$REPO_ROOT/skills"
SHARED_SOURCE="$REPO_ROOT/_shared"
CLAUDE_SKILLS="$HOME/.claude/skills"

# --- Colors ---
if [[ -t 1 ]]; then
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    RED='\033[0;31m'
    CYAN='\033[0;36m'
    DIM='\033[2m'
    NC='\033[0m'
else
    GREEN='' YELLOW='' RED='' CYAN='' DIM='' NC=''
fi

# --- Pre-checks ---
if [[ ! -d "$SKILLS_SOURCE" ]]; then
    echo -e "${RED}[ERROR]${NC} Skills folder not found: $SKILLS_SOURCE"
    echo -e "${RED}Run this script from the repo root.${NC}"
    exit 1
fi

mkdir -p "$CLAUDE_SKILLS"

# --- Helper: remove existing symlink (only if it's a link or empty dir) ---
remove_existing_link() {
    local path="$1"
    if [[ -L "$path" ]]; then
        rm "$path"
        return 0
    elif [[ -d "$path" ]]; then
        echo -e "  ${YELLOW}[WARN]${NC} $(basename "$path") is a real folder, not a link. Skipped."
        return 1
    fi
    return 0
}

# --- Uninstall mode ---
if [[ "${1:-}" == "--uninstall" ]]; then
    echo -e "${CYAN}Uninstalling skills from: $CLAUDE_SKILLS${NC}"
    echo

    count=0
    for skill_dir in "$SKILLS_SOURCE"/*/; do
        [[ -d "$skill_dir" ]] || continue
        skill_name="$(basename "$skill_dir")"
        target="$CLAUDE_SKILLS/$skill_name"
        if [[ -L "$target" ]]; then
            if remove_existing_link "$target"; then
                echo -e "  ${GREEN}[REMOVED]${NC} $skill_name"
                count=$((count + 1))
            fi
        fi
    done

    shared_target="$CLAUDE_SKILLS/_shared"
    if [[ -L "$shared_target" ]]; then
        if remove_existing_link "$shared_target"; then
            echo -e "  ${GREEN}[REMOVED]${NC} _shared"
            count=$((count + 1))
        fi
    fi

    echo
    echo -e "${CYAN}Uninstalled $count link(s). Restart Claude Code to take effect.${NC}"
    exit 0
fi

# --- Install mode ---
echo -e "${CYAN}Installing skills...${NC}"
echo -e "  ${DIM}Source: $SKILLS_SOURCE${NC}"
echo -e "  ${DIM}Target: $CLAUDE_SKILLS${NC}"
echo

installed=0
skipped=0

# Link each skill folder that contains a SKILL.md
for skill_dir in "$SKILLS_SOURCE"/*/; do
    [[ -d "$skill_dir" ]] || continue
    skill_name="$(basename "$skill_dir")"
    skill_md="$skill_dir/SKILL.md"
    link_target="$CLAUDE_SKILLS/$skill_name"

    if [[ ! -f "$skill_md" ]]; then
        echo -e "  ${YELLOW}[SKIP]${NC} $skill_name ${DIM}(no SKILL.md)${NC}"
        skipped=$((skipped + 1))
        continue
    fi

    if ! remove_existing_link "$link_target"; then
        skipped=$((skipped + 1))
        continue
    fi

    # Use absolute path so the symlink works regardless of CWD
    ln -s "$(cd "$skill_dir" && pwd)" "$link_target"
    echo -e "  ${GREEN}[OK]${NC}   $skill_name"
    installed=$((installed + 1))
done

# Link _shared if it exists (used by some skills)
if [[ -d "$SHARED_SOURCE" ]]; then
    shared_target="$CLAUDE_SKILLS/_shared"
    if remove_existing_link "$shared_target"; then
        ln -s "$(cd "$SHARED_SOURCE" && pwd)" "$shared_target"
        echo -e "  ${GREEN}[OK]${NC}   _shared"
        installed=$((installed + 1))
    fi
fi

# --- Summary ---
echo
echo -e "${CYAN}----------------------------------------${NC}"
echo -e "${GREEN}Installed: $installed${NC}"
if [[ $skipped -gt 0 ]]; then
    echo -e "${YELLOW}Skipped:   $skipped${NC}"
fi
echo -e "${CYAN}----------------------------------------${NC}"
echo
echo -e "${CYAN}Next steps:${NC}"
echo "  1. Restart Claude Code:  exit -> claude"
echo "  2. Verify:               type 'What skills are available?'"
echo "  3. Test:                 /<skill-name>"
echo