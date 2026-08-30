---
name: apple-review-request
description: Use when completing tasks, implementing major features, or before merging to verify Apple platform code meets requirements
---

# Requesting Apple Platform Code Review

Dispatch `apple-craft:swift-code-reviewer` subagent to catch issues before they cascade.

**Core principle:** Review early, review often.

**Announce at start:** "I'm using the apple-review-request skill to request code review."

## When to Request Review

**Mandatory:**
- After completing each major feature
- Before merge to main
- After implementing a new Clean Architecture layer
- After any refactor touching multiple files

**Recommended:**
- After implementing a new TCA Reducer
- After adding a new `@Entry` dependency or `DependencyKey`
- After adding new xcconfig values

## How to Request

```
I've completed [task/feature]. Please review using apple-craft:swift-code-reviewer.

Context:
- Design doc: _Specs/designs/YYYY-MM-DD-<name>-design.md
- Plan: _Specs/plans/YYYY-MM-DD-<name>-plan.md
- Architecture: MV / TCA
- Changed files: [list key files]
- What I want checked: [specific concerns if any]
```

## What the Reviewer Checks

1. Plan alignment — does implementation match the design?
2. Clean Architecture — layer dependency rules enforced?
3. Observation compliance — `@Observable` everywhere, no `ObservableObject`?
4. Concurrency safety — `Sendable`, `@MainActor`, structured async?
5. Test coverage — Priority 1 and 2 tests present and passing?
6. SwiftLint compliance — 0 errors?
7. xcconfig — no hardcoded URLs or secrets?

## After Review

- Address all **Critical** issues before proceeding
- Address **Important** issues in the same PR if possible
- Log **Minor** issues as follow-up tasks
- Re-run `apple-craft:apple-verification` after fixes
