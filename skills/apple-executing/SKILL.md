---
name: apple-executing
description: Use when you have a written implementation plan to execute with review checkpoints
---

# Executing Apple Platform Implementation Plans

## Overview

Load plan, review critically, execute tasks in batches of 3, run verification after each batch, report for review between batches. Commit with Conventional Commits after each verified batch.

**Core principle:** Batch execution with verification checkpoints. Never claim a batch complete without running `swiftlint` and `xcodebuild build`.

**Announce at start:** "I'm using the apple-executing skill to implement this plan."

## The Process

### Step 1: Load and Review Plan

```bash
# Find the latest plan if path not specified
ls -t _Specs/plans/*.md | head -1
```

Read the plan file carefully. Before executing:
- Identify the layer order (Domain → Data → Presentation)
- Note any iOS version constraints (`@Observable` → iOS 17, SwiftData → iOS 17)
- Check which architecture pattern (MV or TCA) to apply consistently
- Identify test tasks — do NOT skip them

### Step 2: Execute in Batches of 3

**Batch structure:**
1. Execute tasks N, N+1, N+2 (create/modify files per plan)
2. Run verification (see Step 3)
3. Commit if verification passes
4. Report to user and wait for approval before next batch

**File creation rules:**
- Write complete, compilable code — no `// TODO:`, no stubs
- Follow the exact file paths in the plan
- `@Observable` everywhere, never `ObservableObject`
- Domain files: zero imports beyond `Foundation`
- No hardcoded string literals in Presentation-layer code — add the value to the relevant screen enum in `Core/Constants/Constants.swift` and reference it from there
- In a Modular project, a new shared-layer package goes at the root of the project directory (sibling to `<AppName>/`, never nested inside it) and is registered in `project.yml`'s `packages:` + target `dependencies:` before use. A new feature is NEVER a new package — it's a new target + `.library` product inside the single existing `Features/Package.swift`, plus one `- package: Features / product: <Feature>` entry in `project.yml`. Any `import <OtherPackage>` added to a package's or feature target's `Sources/` gets a matching `Package.swift` dependency in the same batch

### Step 3: Verification After Each Batch

Run these in order — all must pass before committing:

```bash
# -1. Modular package check (only if .claude/memory/project.md says Module structure: Modular)
# Every `import <OtherPackage>` inside a local package's or Features target's Sources/
# must have a matching dependency declared in the owning Package.swift. Regenerate after
# any package/target addition or Package.swift change, then verify it actually landed in
# the project (existing on disk but missing from project.pbxproj is a batch failure, not
# something to fix in a later batch). Check shared-layer packages by PACKAGE name; check
# features by PRODUCT name (Features is one package holding every feature target):
xcodegen generate
for name in <NewSharedLayerPackageNames> <NewFeatureProductNames>; do
  grep -q "productName = $name" <AppName>.xcodeproj/project.pbxproj || echo "MISSING: $name not wired into project.pbxproj"
done

# 0. Hardcoded string check — new/changed Views must reference Constants, not literals
grep -rnE '"[A-Za-z][^"]{2,}"' --include="*.swift" Features/*/Presentation Shared 2>/dev/null | grep -v "Constants.swift"

# 1. Lint (fastest gate)
swiftlint --strict

# 2. Build — Development scheme
xcodebuild build \
  -scheme Development \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  | grep -E 'error:|warning:|BUILD SUCCEEDED|BUILD FAILED'

# 3. Run tests if test tasks were in this batch
xcodebuild test \
  -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  | grep -E 'error:|Test Suite|passed|failed'
```

**If any step fails:**
1. Fix the error — identify root cause, not symptoms
2. Re-run the failing step
3. Do NOT proceed to the next batch until all green
4. Do NOT commit broken code

### Step 4: Conventional Commit After Each Verified Batch

After each batch passes verification, commit using **Conventional Commits** format:

```
<type>[optional scope]: <short description>

[optional body — what changed and why]
```

**Types:**
| Type | When |
|------|------|
| `feat` | New feature code (domain entities, use cases, ViewModels, Views) |
| `fix` | Bug fix |
| `test` | Adding or updating tests |
| `refactor` | Code change with no behavior change |
| `build` | Package.swift / xcconfig / scheme changes |
| `chore` | Housekeeping (SwiftLint config, gitignore, etc.) |
| `docs` | Documentation only |
| `perf` | Performance improvement |
| `ci` | CI/CD changes |

**Scope** = feature or layer name in parentheses. Examples:
```
feat(auth): add login use case and repository protocol
feat(auth/data): implement auth repository with URLSession data source
feat(auth/presentation): add login view model and login screen
test(auth): add repository unit tests with mock data source
build(config): add staging xcconfig and scheme
```

**Commit examples per phase:**

```bash
# After Domain batch
git add Features/Auth/Domain/
git commit -m "feat(auth/domain): add user entity, auth repository protocol, and login use case"

# After Data batch
git add Features/Auth/Data/
git commit -m "feat(auth/data): implement auth repository with URLSession remote data source"

# After Presentation batch (MV)
git add Features/Auth/Presentation/
git commit -m "feat(auth/presentation): add login view model with @Observable and login screen"

# After Tests batch
git add Tests/
git commit -m "test(auth): add repository and view model unit tests with Swift Testing"
```

**Multi-line commit for significant batches:**
```bash
git commit -m "feat(items/presentation): add item list and detail screens

- ItemListViewModel with paginated loading
- ItemDetailViewModel with edit/delete actions
- Navigator-based routing between list and detail
- Error and empty state handling"
```

### Step 5: Batch Report

After each batch, report:
```
## Batch N Complete ✅

**Tasks executed:** N, N+1, N+2
**Files created/modified:**
- Features/Auth/Domain/Entities/User.swift
- Features/Auth/Domain/Repositories/AuthRepositoryProtocol.swift
- Features/Auth/Domain/UseCases/LoginUseCase.swift

**Verification:**
- swiftlint: ✅ 0 errors
- xcodebuild build: ✅ BUILD SUCCEEDED
- tests: ✅ 3 passed (if applicable)

**Commit:** feat(auth/domain): add user entity, auth repository protocol, and login use case

**Next batch (tasks N+3, N+4, N+5):**
- Implement DTOs and mapping
- Implement remote data source
- Implement auth repository

Ready to proceed? (yes / adjust plan / stop)
```

Wait for user approval before proceeding.

### Step 6: Final Batch

After all plan tasks are complete, invoke `apple-craft:apple-verification` before claiming done.

## The Iron Law

```
NO COMPLETION CLAIMS WITHOUT PASSING VERIFICATION.
NO COMMITS WITHOUT PASSING VERIFICATION.
Broken code does not get committed. Ever.
```

## Layer Order Enforcement

If the plan asks you to implement Presentation before Data/Domain is done, **refuse and reorder**. The correct order is non-negotiable:

```
Domain → Data → Presentation → Tests
```
