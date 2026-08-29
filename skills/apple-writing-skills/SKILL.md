---
name: apple-writing-skills
description: Use when creating new skills for apple-craft or editing existing skills
---

# Writing Apple-Craft Skills

## Overview

Create new skills for apple-craft that follow the established patterns and integrate with the skill system.

**Announce at start:** "I'm using the apple-writing-skills skill to create a new skill."

## Skill Structure

Every skill needs:

```
skills/
└── apple-<skill-name>/
    ├── SKILL.md          ← Required
    └── references/       ← Optional: code templates and patterns
        └── <name>.md
```

## SKILL.md Frontmatter

```yaml
---
name: apple-<skill-name>
description: "One sentence: WHEN to use this skill. Start with 'Use when...'"
---
```

## SKILL.md Body Structure

```markdown
# Skill Title

## Overview
What this skill does and why it exists.
One-line announcement: "I'm using the apple-<skill-name> skill to..."

## The Iron Law (if applicable)
For verification/completion skills: state the non-negotiable rule.

## The Process

### Step 1: ...
### Step 2: ...

## Code Standards (if applicable)
Swift patterns this skill enforces.

## Output
What the user sees at the end.
```

## Required Elements

1. **Announcement line** — first action is always to announce which skill is in use
2. **Verification gate** — if the skill produces code, it must verify with swiftlint + xcodebuild
3. **Conventional Commits** — if the skill makes commits, use conventional format
4. **Layer order** — if the skill touches architecture, enforce Domain → Data → Presentation
5. **Observation constraint** — if the skill writes ViewModels, enforce `@Observable`

## Writing Good Descriptions

The `description` field is what triggers automatic skill selection. Make it specific:

```yaml
# ❌ Too vague
description: "Use for Swift code"

# ✅ Specific triggers
description: "Use when encountering any bug, crash, test failure, or unexpected behavior in an Apple platform project - requires systematic investigation before proposing fixes"
```

## Adding to the Skill System

After writing a new skill:

1. Add it to `skills/start-apple-craft/SKILL.md` decision tree
2. Add a corresponding command in `commands/<name>.md`
3. Update the README.md skill table
4. Commit:
```bash
git commit -m "feat(skills): add apple-<name> skill

[description of what the skill does and when to use it]"
```
