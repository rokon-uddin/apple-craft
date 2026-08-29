---
name: apple-debugging
description: Use when encountering any bug, crash, test failure, or unexpected behavior in an Apple platform project - requires systematic investigation before proposing fixes
---

# Systematic Apple Platform Debugging

## Overview

Random fixes waste time and create new bugs. Quick patches mask underlying issues.

**Core principle:** ALWAYS find root cause before attempting fixes. Symptom fixes are failure.

**Announce at start:** "I'm using the apple-debugging skill to investigate this issue."

## The Iron Law

```
NO FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST.

Guessing and trying fixes is not debugging.
Reading the error, forming a hypothesis, and proving it IS debugging.
```

## Step 1: Reproduce the Issue

Before any analysis:

```bash
# Clean build to rule out stale artifacts
xcodebuild clean -scheme Development

# Reproduce the failure
xcodebuild test \
  -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | grep -E 'error:|Test Suite|Executed|passed|failed|FAILED' | tail -40
```

If it's a runtime crash, reproduce it on the simulator first. If it only occurs on device, note that as a constraint.

## Step 2: Read the Full Error

Do not truncate error output. Read every line:

- **Build errors:** `error:` lines give file, line, and exact message
- **Test failures:** `XCTAssertEqual` / `#expect` show expected vs actual values
- **Runtime crashes:** Thread 0 stack trace in crash log shows exact call site
- **SwiftUI preview crashes:** Usually data dependency or missing environment value

## Step 3: Classify the Bug

| Class | Signals | Investigation Path |
|-------|---------|-------------------|
| Compile error | `error:` in build output | Read exact message, check imports, types |
| Logic bug | Wrong output, wrong state | Trace data through Domain → Data → Presentation |
| Concurrency bug | Race condition, crash in async code | Check `Sendable`, actor isolation, `@MainActor` |
| Data mapping bug | Nil values, wrong types | Check DTO → Entity mapping, CodingKeys |
| DI bug | Nil dependency, wrong implementation | Check `@Entry` / `@Dependency` registration |
| Navigation bug | Wrong screen, state lost | Check Navigator/TCACoordinators routing |
| Observation bug | View not updating | Check `@Observable` vs `@State`, read tracking |

## Step 4: Investigate by Layer

**Domain issues:**
```bash
# Check if test covers the failing case
grep -r "<failing entity or use case name>" Tests/ --include="*.swift" -l

# Run just the domain tests
xcodebuild test -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/Domain
```

**Data issues:**
```bash
# Check DTO mapping
grep -r "toDomain\|fromDomain\|CodingKeys" Features/<Feature>/Data/ --include="*.swift"

# Check network calls — add temporary OSLog if needed
# grep for existing data source implementation
grep -r "dataSource\|repository" Features/<Feature>/Data/ --include="*.swift" -l
```

**Presentation issues:**
```bash
# Check ViewModel state flow
grep -r "@Observable\|@State\|\.task\|\.onAppear" Features/<Feature>/Presentation/ --include="*.swift"

# For TCA: check reducer actions
grep -r "case \|return .run\|return .send\|return .none" Features/<Feature>/Presentation/ --include="*.swift"
```

**Concurrency issues:**
```bash
# Find potential data races
grep -r "Task {" --include="*.swift" . --exclude-dir=".build" | grep -v "@MainActor\|\.task {"
grep -r "nonisolated\|@Sendable\|Sendable" --include="*.swift" . --exclude-dir=".build" | head -20
```

## Step 5: Form and Test a Hypothesis

Before writing any fix:

1. State the hypothesis: "I believe the crash occurs because X calls Y from a non-MainActor context"
2. Find evidence: read the stack trace, check actor annotations
3. Confirm: write a failing test that reproduces it if possible
4. Then fix

## Step 6: Apply Fix

Fix the root cause, not the symptom:

```
❌ Symptom fix: wrap everything in DispatchQueue.main.async {}
✅ Root cause fix: annotate the class with @MainActor, remove the dispatch

❌ Symptom fix: add guard let, return nil
✅ Root cause fix: understand why the value is nil, fix the data flow

❌ Symptom fix: try again with a different assert
✅ Root cause fix: fix the DTO mapping so the expected value is produced
```

## Step 7: Verify the Fix

```bash
# Run full verification — not just the one test
swiftlint --strict
xcodebuild test -scheme Development -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | grep -E 'Test Suite|passed|failed'
```

The fix is only complete when the full suite passes, not just the repro test.

## Common Apple Platform Bugs

### @Observable not triggering view updates
```swift
// ❌ — reading in a computed property accessed before the observable tracking context
let copy = viewModel.items // captured before body evaluation

// ✅ — access inside body so tracking works
Text("\(viewModel.items.count) items")
```

### TCA: View updates but state is stale
```swift
// ❌ — modifying state outside reducer
store.state.items = [] // illegal

// ✅ — send action
store.send(.clearItems)
```

### SwiftData: changes not persisting
```swift
// ❌ — forgot to save context
modelContext.insert(item)

// ✅
modelContext.insert(item)
try modelContext.save()
```

### Async test hanging
```swift
// ❌ — not awaiting async confirmation
Task { await viewModel.load() }
#expect(viewModel.items.count == 3) // races

// ✅ — Swift Testing async test
@Test func loadsItems() async throws {
    await viewModel.load()
    #expect(viewModel.items.count == 3)
}
```

### Missing @Entry value in previews
```swift
// ❌ — missing environment in preview
#Preview { ItemListView() }

// ✅
#Preview {
    ItemListView()
        .environment(\.itemRepository, MockItemRepository())
}
```
