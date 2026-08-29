# apple-craft

Apple platform development skills for Claude Code — Feature-Driven Development with Clean Architecture for iOS, iPadOS, and macOS.

## Overview

apple-craft provides a comprehensive set of skills for Apple platform development, following:

- **Feature-Driven Development** (FDD) workflow
- **Clean Architecture** (Domain → Data → Presentation)
- **Observation Framework** (`@Observable` only — `ObservableObject` prohibited)
- **Swift Package Manager** exclusively
- **Conventional Commits** for all commits
- **Priority-based Testing** (Repository → ViewModel/Reducer → Integration → Snapshot → UITest)

## Installation

```bash
# Step 1: Add marketplace
/plugin marketplace add https://github.com/your-username/apple-craft.git

# Step 2: Install plugin
/plugin install apple-craft@your-username/apple-craft
```

## Stack Constraints (Fixed)

| Constraint | Value |
|-----------|-------|
| Package manager | SPM only |
| Observation | `@Observable` (Observation framework) — never `ObservableObject` |
| Minimum iOS | 16 (MV: 17, SwiftData: 17) |
| Commits | [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) |
| Architecture | Domain → Data → Presentation (Clean Architecture) |

## Skills

### Project Setup

| Skill | Description |
|-------|-------------|
| `apple-project-init` | Create new Apple platform project with Clean Architecture, xcconfig multi-scheme setup, and production-ready scaffolding |

### Core Workflow

| Skill | Description |
|-------|-------------|
| `start-apple-craft` | Skill system gatekeeper (auto-injected on session start in Apple projects) |
| `apple-brainstorming` | Feature design with Clean Architecture |
| `apple-planning` | Layer-ordered implementation plan (Domain → Data → Presentation) |
| `apple-executing` | Batch execution with verification checkpoints and Conventional Commits |
| `apple-verification` | Evidence-based completion verification |
| `apple-debugging` | Systematic debugging with root-cause-first approach |

### Testing & Review

| Skill | Description |
|-------|-------------|
| `apple-testing` | Priority-based test writing (Repository → ViewModel/Reducer → Integration → Snapshot → UITest) |
| `apple-review-request` | Request code review with Apple platform checklist |
| `apple-review-receive` | Process review feedback technically |

### Utility

| Skill | Description |
|-------|-------------|
| `apple-subagent-dev` | Per-task subagent with 2-stage review |
| `apple-parallel-agents` | Parallel execution for independent tasks |
| `apple-worktrees` | Isolated git workspace with Apple project setup |
| `apple-finishing` | Completion workflow (merge/PR/keep/discard) with Conventional Commits |
| `apple-writing-skills` | Create new apple-craft skills |

## Commands

| Command | Description |
|---------|-------------|
| `/init` | Create a new Apple platform project |
| `/brainstorm` | Start feature design |
| `/plan` | Create implementation plan |
| `/execute` | Execute plan in batches |
| `/test` | Write priority-based tests |
| `/verify` | Evidence-based completion verification |
| `/debug` | Systematic debugging |
| `/finish` | Final verification + merge/PR/keep/discard |

## Project Init Questions

When running `/init`, you will be asked:

1. **Project name** (e.g. `MyApp`)
2. **Bundle ID base** (e.g. `com.example.myapp`)
3. **Architecture pattern**: MV or TCA
4. **UI framework**: SwiftUI, UIKit, or Mixed
5. **Persistence**: None, CoreData (iOS 16+), or SwiftData (iOS 17+)
6. **Networking**: URLSession, Alamofire, or Moya
7. **Platform targets**: iOS only, iOS + macOS, or Multiplatform

## Architecture

apple-craft enforces Clean Architecture layer order:

```
Features/<Feature>/
├── Domain/           # First: Entities, Repository protocols, UseCases
│                     # — zero framework imports (Foundation only)
├── Data/             # Second: DTOs, DataSources, Repository implementations
└── Presentation/     # Third: ViewModels (@Observable) / Reducers (TCA), Views
```

## Architecture Patterns

### MV (Model-View) + SwiftUI
- ViewModels: `@Observable` + `@MainActor` (iOS 17+)
- DI: SwiftEnvironment `@Entry` macro
- Navigation: [Navigator](https://github.com/hmlongco/Navigator)

### TCA (The Composable Architecture) + SwiftUI
- Reducers: `@Reducer` + `@ObservableState`
- DI: TCA `@Dependency` / `DependencyValues`
- Navigation: [TCACoordinators](https://github.com/johnpatrickmorgan/TCACoordinators)
- iOS 16 support via `swift-perception`

### MV + UIKit
- ViewModels: `@Observable` + `withObservationTracking`
- Navigation: Coordinator pattern
- DI: Protocol-based constructor injection

## Multi-Scheme Setup

Every project gets three schemes backed by xcconfig files:

| Scheme | Config | Bundle ID | Purpose |
|--------|--------|-----------|---------|
| Development | Debug | `<id>.dev` | Daily development |
| Staging | Debug | `<id>.staging` | QA / pre-release |
| Production | Release | `<id>` | App Store |

## Test Priority

1. **Priority 1:** Repository & DataSource unit tests (business logic) — **Required**
2. **Priority 2:** ViewModel (MV) or Reducer (TCA) unit tests — **Required**
3. **Priority 3:** Integration tests (repository against stubbed network/DB) — Recommended
4. **Priority 4:** Snapshot tests (swift-snapshot-testing for complex UI) — Optional
5. **Priority 5:** UITests / XCUITest (critical user flows only) — Optional

## Example Workflow

```
1. User: "Add login feature"

2. Claude: Uses apple-brainstorming
   - Explores requirements
   - Designs Clean Architecture structure
   - Saves to docs/designs/YYYY-MM-DD-auth-design.md

3. Claude: Uses apple-planning
   - Creates layer-ordered task list (Domain → Data → Presentation → Tests)
   - Saves to docs/plans/YYYY-MM-DD-auth-plan.md

4. Claude: Uses apple-executing
   - Executes 3 tasks at a time
   - Runs swiftlint + xcodebuild build after each batch
   - Commits with Conventional Commits per batch:
     feat(auth/domain): add user entity and auth repository protocol
     feat(auth/data): implement auth repository with URLSession
     feat(auth/presentation): add login view model and screen
     test(auth): add repository and view model unit tests

5. Claude: Uses apple-verification
   - Runs swiftlint, xcodebuild build, xcodebuild test
   - Checks domain purity and observation compliance
   - Reports evidence

6. Claude: Uses apple-finishing
   - Presents 5 options (squash merge / merge commit / PR / keep / discard)
   - Executes chosen option with proper Conventional Commits message
```

## Commits

All commits use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```
feat(auth/domain): add user entity and auth repository protocol
feat(auth/data): implement repository with URLSession data source
feat(auth/presentation): add login view model with @Observable
test(auth): add priority 1 and 2 tests for auth feature
fix(items): resolve nil crash in item list on empty response
build(config): add staging xcconfig and scheme
```

## Directory Structure

```
apple-craft/
├── .claude-plugin/
│   └── plugin.json
├── .github/
│   └── workflows/
│       └── smoke.yml
├── agents/
│   ├── swift-code-reviewer.md
│   └── swift-specialist.md
├── ci/
│   └── smoke-scaffold.sh
├── commands/
│   ├── init.md
│   ├── brainstorm.md
│   ├── plan.md
│   ├── execute.md
│   ├── test.md
│   ├── verify.md
│   ├── debug.md
│   └── finish.md
├── hooks/
│   ├── hooks.json
│   ├── run-hook.cmd
│   └── session-start.sh
└── skills/
    ├── start-apple-craft/
    ├── apple-project-init/
    │   └── references/
    │       ├── mv-swiftui-pattern.md
    │       ├── tca-swiftui-pattern.md
    │       ├── mv-uikit-pattern.md
    │       └── xcconfig-pattern.md
    ├── apple-brainstorming/
    ├── apple-planning/
    ├── apple-executing/
    ├── apple-verification/
    ├── apple-debugging/
    ├── apple-testing/
    ├── apple-finishing/
    ├── apple-review-request/
    ├── apple-review-receive/
    ├── apple-subagent-dev/
    ├── apple-parallel-agents/
    ├── apple-worktrees/
    └── apple-writing-skills/
```

## License

MIT
