---
name: apple-review-receive
description: Use when receiving code review feedback - requires technical evaluation and verification, not performative agreement or blind implementation
---

# Apple Platform Code Review Reception

## Overview

Code review requires technical evaluation, not emotional performance.

**Core principle:** Verify before implementing. Ask before assuming. Technical correctness over social comfort.

**Announce at start:** "I'm using the apple-review-receive skill to process this feedback."

## The Response Pattern

```
WHEN receiving code review feedback:

For each piece of feedback:
  1. Understand what is being asked and WHY
  2. Evaluate whether the reviewer is technically correct
  3. If correct → implement with verification
  4. If unclear → ask a specific clarifying question
  5. If you disagree → explain your reasoning with evidence
  6. NEVER blindly implement feedback you don't understand
```

## Processing Critical Issues

For each **Critical** issue:

```bash
# 1. Understand the problem
# Read the referenced file and line
# Reproduce or trace the issue

# 2. Fix root cause (not symptom)
# Edit the file

# 3. Verify the fix
swiftlint --strict
xcodebuild build -scheme Development -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO \
  2>&1 | grep -E 'error:|BUILD SUCCEEDED|BUILD FAILED'

# 4. Run affected tests
xcodebuild test -scheme Development -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | grep -E 'passed|failed'
```

## Processing Important / Minor Issues

Batch these where possible. Fix, verify once, commit.

## When to Push Back

It is appropriate to disagree with review feedback when:

- The reviewer misunderstood the intent (explain clearly)
- The suggested change would violate Clean Architecture layer rules
- The suggested change introduces `ObservableObject` (prohibited)
- The suggested approach has a measurable performance cost with no benefit
- The feedback contradicts apple-craft's established stack decisions

Disagreement format:
```
"I see the concern about X. My reasoning for the current approach is:
[technical explanation]
The alternative would [consequence]. Would you like to discuss this?"
```

## Commit After Addressing Review

After addressing all review items, commit following Conventional Commits:

```bash
git add [changed files]
git commit -m "fix(<scope>): address code review feedback

- Fix [critical issue 1]
- Fix [critical issue 2]
- Refactor [important issue]"
```

Then re-request review with `apple-craft:apple-review-request` if significant changes were made.
