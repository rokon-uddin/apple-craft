---
name: apple-planning
description: Use when you have a design or requirements for a multi-step Apple platform feature, before touching code
---

# Writing Apple Platform Implementation Plans

## Overview

Write comprehensive implementation plans assuming the engineer has zero codebase context. Document every file to create or modify, with complete code, testing approach, and verification steps. Tasks follow Clean Architecture layer order: Domain → Data → Presentation. Always.

**Announce at start:** "I'm using the apple-planning skill to create the implementation plan."

**Save plans to:** `_Specs/plans/YYYY-MM-DD-<feature-name>-plan.md` (run `mkdir -p _Specs/plans` first). Save automatically as soon as the plan is technically complete and ready for implementation — do not wait for explicit user sign-off or ask permission to save.

## Constants Rule (Enforce in Every Plan)

No user-facing or hardcoded string literal ever goes directly into a View, ViewModel/Reducer, or any other file. Every plan task that introduces UI text, identifiers, or magic values must route them through `Core/Constants/Constants.swift`, organized screen-by-screen:

```swift
enum Constants {
    enum Login {
        static let title = "Welcome back"
        static let emailPlaceholder = "Email"
    }
    enum ItemList {
        static let navigationTitle = "Items"
        static let emptyStateMessage = "No items yet"
    }
}
```

When a plan task adds a new screen, its task must include a sub-step adding that screen's enum case to `Constants.swift`. Flag any code block in the plan that contains a raw string literal in UI-facing code as a plan defect before finalizing.

## Modular Packages Rule (Only if the Project Is Modular)

Check `.claude/memory/project.md` for `Module structure: Modular`. There are two different cases — never confuse them:

**New shared layer (its own package):**
- Task 1 of the plan must, in one pass — never split across tasks or defer the `project.yml` edit — scaffold the package as a sibling folder at the **root of the project directory** (never nested under the app target): `Package.swift`, `Sources/<PackageName>/`, `Tests/<PackageName>Tests/`; register it in `project.yml` (`packages: <PackageName>: {path: <PackageName>}` and the app target's `dependencies: - package: <PackageName>`); and re-run `xcodegen generate` before any other task in the plan.
- Verify: `grep "productName = <PackageName>" <AppName>.xcodeproj/project.pbxproj` must find it.
- Update `.claude/memory/project.md`'s shared-layer package list with the new package name.

**New feature (NEVER its own package — it is a target inside the single existing `Features/Package.swift`):**
- Task 1 of the plan must, in one pass: add `Sources/<Feature>/` and `Tests/<Feature>Tests/` under `Features/`; add a `.target(name: "<Feature>", ...)` + `.testTarget(name: "<Feature>Tests", ...)` pair and a matching `.library(name: "<Feature>", targets: ["<Feature>"])` product to `Features/Package.swift`; add one `- package: Features` / `product: <Feature>` entry to the app target's `dependencies:` in `project.yml`; and re-run `xcodegen generate` — all before any other task in the plan. Do not create a new package, a new `path:` entry in `project.yml`'s `packages:` block, or a new folder outside `Features/`.
- Verify: `grep "productName = <Feature>" <AppName>.xcodeproj/project.pbxproj` must find it (checking the product name, not "Features" — the package name won't appear per-feature since one package holds every feature).
- Update `.claude/memory/project.md`'s feature-target list with the new feature name.

**Both cases:** a package scaffolded/target added on disk but missing from `project.pbxproj` after `xcodegen generate` is a plan/execution defect, not a "do it later" item. Every task that adds an `import <OtherPackage>` inside a package's or feature target's `Sources/` must add a matching `.package(path: "../<OtherPackage>")` + target dependency to the owning `Package.swift` in the same task — Claude manages this array; never leave it for the user to hand-edit, and flag any plan task with an unresolved cross-package/cross-target import as a plan defect.

## CRITICAL: Layer Order

```
ALWAYS implement in this order:
1. Domain   (Entities, Repository protocols, UseCases)
2. Data     (DTOs, DataSources, Repository implementations)
3. Presentation (ViewModels/Reducers, Views, Components)

NEVER start Presentation before Domain is done.
NEVER start Data before Domain protocols are defined.
```

## Plan Structure

### Task Format

Each task must include:

```markdown
## Task N: [Action Verb] [What] in [Layer]

**Files to create/modify:**
- `Features/<Feature>/Domain/Entities/<Name>.swift` — [description]
- `Features/<Feature>/Domain/Repositories/<Name>Protocol.swift` — [description]

**Complete code for each file:**

### `Features/<Feature>/Domain/Entities/<Name>.swift`
​```swift
// Full, compilable code here — no stubs, no TODOs
​```

**Tests to write:**
- `Tests/<Feature>/<Name>Tests.swift` — [what to test]

**Verification:**
- `swiftlint` passes
- `xcodebuild build -scheme Development` passes
- Named test cases pass
```

### Task Groupings

**Phase 1 — Domain (tasks 1–N):**
- Task 1: Define core entities
- Task 2: Define repository protocols + error types
- Task 3: Implement use cases

**Phase 2 — Data (tasks N+1–M):**
- Task N+1: Define DTOs + mapping
- Task N+2: Implement remote data source
- Task N+3: Implement local data source (if needed)
- Task N+4: Implement repository

**Phase 3 — Presentation (tasks M+1–K):**
- Task M+1: Implement ViewModel (MV) or Reducer (TCA)
- Task M+2: Implement root View + subviews
- Task M+3: Wire navigation
- Task M+4: Register DI (SwiftEnvironment @Entry or TCA Dependency)

**Phase 4 — Tests (tasks K+1–end):**
- Task K+1: Repository unit tests
- Task K+2: ViewModel/Reducer unit tests
- Task K+3: Integration tests (if applicable)
- Task K+4: Snapshot tests (if complex UI)

## Code Standards to Enforce in Plans

Every code block in the plan must follow:

```swift
// Domain entities: pure Swift, no framework imports beyond Foundation
struct Item: Identifiable, Sendable, Equatable {
    let id: String
    let title: String
    let createdAt: Date
}

// Repository protocols: Sendable, async throws
protocol ItemRepositoryProtocol: Sendable {
    func fetchAll() async throws -> [Item]
    func save(_ item: Item) async throws
    func delete(id: String) async throws
}

// Use cases: single execute method
struct GetItemsUseCase {
    private let repository: any ItemRepositoryProtocol
    init(repository: any ItemRepositoryProtocol) { self.repository = repository }
    func execute() async throws -> [Item] {
        try await repository.fetchAll()
    }
}

// ViewModels: @Observable, @MainActor, no ObservableObject
@Observable @MainActor
final class ItemListViewModel {
    var items: [Item] = []
    var isLoading = false
    var errorMessage: String?
    // ...
}
```

## Plan Document Template

```markdown
# <Feature Name> Implementation Plan

**Date:** YYYY-MM-DD
**Design doc:** _Specs/designs/YYYY-MM-DD-<name>-design.md
**Architecture pattern:** MV / TCA
**Estimated tasks:** N

---

## Phase 1: Domain

### Task 1: ...
[task content]

### Task 2: ...
[task content]

---

## Phase 2: Data

### Task 3: ...
[task content]

---

## Phase 3: Presentation

### Task 5: ...
[task content]

---

## Phase 4: Tests

### Task 8: ...
[task content]

---

## Completion Checklist

- [ ] swiftlint passes (0 errors)
- [ ] xcodebuild build -scheme Development passes
- [ ] xcodebuild test -scheme Development passes
- [ ] All Priority 1 tests written and green
- [ ] All Priority 2 tests written and green
- [ ] Domain layer has zero framework imports
- [ ] No ObservableObject anywhere
- [ ] No hardcoded strings in UI code — all routed through `Constants.swift`
```

## Output

After creating the plan:
```
✅ Plan saved to _Specs/plans/YYYY-MM-DD-<name>-plan.md

Tasks: N total across 4 phases
Estimated batch size: 3 tasks per execution round

Next step: Use /execute to begin implementation.
```
