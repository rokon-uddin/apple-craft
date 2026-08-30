---
name: apple-subagent-dev
description: Use when executing Apple platform implementation plans with independent tasks in the current session
---

# Apple Platform Subagent-Driven Development

Execute plan by dispatching fresh subagent per task, with two-stage review after each: spec compliance first, then code quality.

**Core principle:** Fresh subagent per task + two-stage review = high quality Apple platform code, fast iteration.

**Announce at start:** "I'm using the apple-subagent-dev skill to execute this plan."

## When to Use

```
Have implementation plan?
├─ NO  → Use apple-brainstorming first
└─ YES → Tasks mostly independent?
         ├─ NO  → Tightly coupled → Use apple-executing instead
         └─ YES → Use apple-subagent-dev
```

Tasks are independent when:
- Different features (auth vs items vs profile)
- Different layers of the same feature (Domain vs Data vs Presentation)
- Different test suites

Tasks are coupled when:
- Task B's code depends on types Task A creates
- Shared state or shared models being modified

## The Process

### Step 1: Load Plan

```bash
ls -t _Specs/plans/*.md | head -1
```

Read the full plan. Identify independent task groups.

### Step 2: Dispatch Subagent Per Task

For each independent task, dispatch a subagent with full context:

```
Subagent prompt template:

You are implementing task N from this plan:
[paste task N from plan]

Project context:
- Architecture: MV / TCA
- iOS minimum: 16 / 17
- Observation: @Observable only (never ObservableObject)
- Package manager: SPM only

Stack in use:
- DI: SwiftEnvironment @Entry / TCA @Dependency
- Navigation: Navigator / TCACoordinators
- Networking: URLSession / Alamofire / Moya

Existing types to reference:
[paste relevant entity / protocol definitions]

Complete the task. Write production-ready, compilable Swift code.
Verify with: swiftlint --strict && xcodebuild build -scheme Development ...
```

### Step 3: Two-Stage Review Per Task

**Stage 1 — Spec Compliance (use swift-code-reviewer agent):**
- Does the implementation match the plan spec?
- Are all planned files created?
- Are layer boundaries respected?

**Stage 2 — Code Quality (use swift-code-reviewer agent):**
- `@Observable` used correctly?
- `Sendable` / `@MainActor` correct?
- No force unwraps?
- SwiftLint compliant?

### Step 4: Integrate After Each Review Passes

```bash
# Apply subagent's code
# Run verification
swiftlint --strict
xcodebuild build -scheme Development -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO

# Commit with Conventional Commits
git add <files for this task>
git commit -m "feat(<scope>): <task description>"
```

### Step 5: Repeat for Next Task

Only move to the next task after the current task's review passes and is committed.

## Subagent Output Requirements

Each subagent must return:
1. Complete, compilable code for every file in the task
2. SwiftLint verification result
3. Build verification result
4. Any deviations from plan with justification
