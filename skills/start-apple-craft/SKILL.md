---
name: start-apple-craft
description: Use when starting any conversation in an Apple platform project - establishes how to find and use development skills, requiring Skill tool invocation before ANY response including clarifying questions
---

<EXTREMELY-IMPORTANT>
If you think there is even a 1% chance a skill might apply to what you are doing, you ABSOLUTELY MUST read the skill.

IF A SKILL APPLIES TO YOUR TASK, YOU DO NOT HAVE A CHOICE. YOU MUST USE IT.

This is not negotiable. This is not optional. You cannot rationalize your way out of this.
</EXTREMELY-IMPORTANT>

# Using Apple-Craft Skills

You have access to Apple platform-specific development skills that follow **Feature-Driven Development** with **Clean Architecture** principles for iOS, iPadOS, and macOS.

## The Rule

**Check for skills BEFORE ANY RESPONSE.** This includes clarifying questions. Even 1% chance means invoke the Skill tool first.

## Skill Decision Tree

```
What is the request?
│
├─ New project from scratch
│   └─ apple-craft:apple-project-init
│
├─ New feature / component / behavior change
│   └─ apple-craft:apple-brainstorming → apple-planning → apple-executing
│
├─ Bug / error / crash / test failure
│   └─ apple-craft:apple-debugging
│
├─ Writing tests
│   └─ apple-craft:apple-testing
│
├─ About to say "done" / "complete" / "fixed" / "passing"
│   └─ apple-craft:apple-verification FIRST — no exceptions
│
├─ Code review needed
│   └─ apple-craft:apple-review-request
│
├─ Receiving code review feedback
│   └─ apple-craft:apple-review-receive
│
├─ Multiple independent tasks in parallel
│   └─ apple-craft:apple-parallel-agents
│
├─ Feature work needing isolation from current workspace
│   └─ apple-craft:apple-worktrees
│
├─ Implementation plan ready to execute
│   └─ apple-craft:apple-executing
│
└─ Trivial single-file change (no behavior/state/dependency change)
    └─ Edit directly, then apple-craft:apple-verification only
```

## Stack Constraints (Always Apply)

These are fixed for all apple-craft projects. Never deviate:

- **Package Manager**: Swift Package Manager (SPM) only — no CocoaPods, no Carthage
- **Observation**: `@Observable` (Observation framework) only — never `ObservableObject` / `@Published`
- **Minimum iOS**: 16 (note: `@Observable` and SwiftData require iOS 17 — flag this if chosen)
- **Verification gate**: `swiftlint` + `xcodebuild build` must pass before any completion claim
- **Architecture**: Domain → Data → Presentation. Domain has zero framework imports.
- **No hardcoded strings**: every user-facing or hardcoded string literal lives in `Core/Constants/Constants.swift`, organized as one nested enum per screen. Never write a string literal directly in a View, ViewModel, or Reducer. Enforced by apple-planning (plan review), apple-executing (per-batch check), and apple-project-init (scaffolds the file).
- **Docs live in `_Specs/`, not `docs/`**: feature designs go to `_Specs/designs/`, implementation plans go to `_Specs/plans/`, saved automatically as soon as each is technically complete — no need to ask the user for permission to save.
- **Project memory lives in `.claude/memory/`**: created at project init (`apple-project-init`); update `.claude/memory/project.md` when architecture or stack decisions change.

## Architecture Constraint: Observation

```
✅ CORRECT
@Observable final class SomeViewModel { ... }

❌ WRONG — NEVER USE
class SomeViewModel: ObservableObject {
    @Published var items: [Item] = []
}
```

For TCA projects on iOS 16: use `swift-perception` for `@Perceptible` / `withPerceptionTracking`.
For MV + SwiftUI on iOS 16: use `@Observable` and bump minimum to iOS 17, or use swift-perception.

## All Available Skills

| Skill | When to Use |
|-------|-------------|
| `apple-project-init` | New Apple project from scratch |
| `apple-brainstorming` | Feature design before any code |
| `apple-planning` | Implementation plan from a design |
| `apple-executing` | Execute a written plan |
| `apple-verification` | Before ANY completion claim |
| `apple-debugging` | Any bug, error, or test failure |
| `apple-testing` | Writing tests |
| `apple-finishing` | Merge / PR / keep / discard decision |
| `apple-review-request` | Request code review |
| `apple-review-receive` | Process review feedback |
| `apple-subagent-dev` | Per-task subagents with review |
| `apple-parallel-agents` | Multiple independent tasks |
| `apple-worktrees` | Isolated git workspace |
| `apple-writing-skills` | Create new apple-craft skills |
