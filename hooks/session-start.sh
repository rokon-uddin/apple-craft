#!/usr/bin/env bash
set -euo pipefail

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
PLUGIN_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Detect Apple platform projects by looking for .xcodeproj, .xcworkspace,
# Package.swift with app/framework targets, or a root Sources/ folder.
# Non-Apple sessions get nothing — silent exit is the "allow" for SessionStart hooks.
is_apple_project() {
    local dir="$1"
    # Xcode project or workspace
    if ls "${dir}"/*.xcodeproj 2>/dev/null | grep -q '.xcodeproj'; then return 0; fi
    if ls "${dir}"/*.xcworkspace 2>/dev/null | grep -q '.xcworkspace'; then return 0; fi
    # SPM package that looks like an app (has Sources/ or a target)
    if [[ -f "${dir}/Package.swift" ]]; then return 0; fi
    return 1
}

apple_project_found=false
if is_apple_project "."; then
    apple_project_found=true
else
    for sub in ./*/; do
        if is_apple_project "${sub%/}"; then
            apple_project_found=true
            break
        fi
    done
fi

if [[ "$apple_project_found" != "true" ]]; then
    exit 0
fi

# Compact pointer only — the full gatekeeper doc (start-apple-craft) loads
# on demand via the Skill tool. This summary keeps the trigger rules without
# the token cost on every session.
context="<apple-craft>
Apple platform project detected. apple-craft skills are available — invoke the matching skill via the Skill tool BEFORE responding:
- New feature/component/behavior change → apple-craft:apple-brainstorming (chains to planning → executing)
- Bug, error, test failure → apple-craft:apple-debugging
- About to claim done/complete/fixed → apple-craft:apple-verification FIRST
- Writing tests → apple-craft:apple-testing | Code review → apple-craft:apple-review-request
- New project from scratch → apple-craft:apple-project-init
Trivial change (single file, no behavior/state/dependency change): edit directly, then apple-verification only.
Full skill list and rules: invoke apple-craft:start-apple-craft.
</apple-craft>"

# Output JSON for Claude Code to consume — jq guarantees valid escaping
if command -v jq &>/dev/null; then
    jq -n --arg ctx "$context" '{
      "hookSpecificOutput": {
        "hookEventName": "SessionStart",
        "additionalContext": $ctx
      }
    }'
    exit 0
fi

# Fallback without jq: pure-bash JSON escaping
escape_for_json() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    s="${s//$'\t'/\\t}"
    s="${s//$'\n'/\\n}"
    printf '%s' "$s"
}

escaped_content=$(escape_for_json "$context")
printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$escaped_content"
