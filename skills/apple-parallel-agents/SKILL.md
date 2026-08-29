---
name: apple-parallel-agents
description: Use when facing 2+ independent Apple platform tasks that can be worked on without shared state or sequential dependencies
---

# Dispatching Parallel Apple Platform Agents

When you have multiple unrelated tasks — different features, different test files, different bug investigations — dispatching them sequentially wastes time. Each is independent and can happen concurrently.

**Core principle:** One agent per independent problem domain. Let them work concurrently.

**Announce at start:** "I'm using the apple-parallel-agents skill to handle these tasks."

## When to Use

```
Multiple tasks?
├─ NO  → Single agent handles it
└─ YES → Are tasks independent?
         ├─ NO  → Sequential (apple-executing)
         └─ YES → Parallel agents ← you are here
```

Tasks are independent when:
- Different features (Auth vs Profile vs Settings)
- Different test files for already-written code
- Multiple bug investigations across different modules
- Multiple snapshot test additions for different views

Tasks are NOT independent when:
- Task B uses types defined in Task A
- Both tasks modify the same file
- One task's output is another task's input

## How to Dispatch

Dispatch all agents in a single message (true parallelism):

```
Dispatching 3 parallel agents:

Agent 1 — Auth feature domain layer:
[full task context]

Agent 2 — Items feature tests:
[full task context]

Agent 3 — Profile snapshot tests:
[full task context]
```

Each agent receives:
- The specific task
- The architecture pattern (MV/TCA)
- Relevant existing types they may need to reference
- Verification commands to run

## Integration After Parallel Work

After all agents return:

1. Review each agent's output for conflicts (shared types, same file)
2. Integrate non-conflicting outputs directly
3. Run full verification once across all changes:

```bash
swiftlint --strict
xcodebuild test -scheme Development -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | grep -E 'passed|failed'
```

4. Commit all together or per-feature:
```bash
git commit -m "feat: implement auth domain, item tests, and profile snapshots in parallel"
```

## Constraints

- Maximum 5 parallel agents at once — more creates coordination overhead
- Each agent must be truly self-contained
- Never parallelize tasks that touch Package.swift or xcconfig simultaneously
