---
name: apple-verification
description: Use when about to claim work is complete, fixed, or passing - requires running Apple platform verification commands and confirming output before making any success claims; evidence before assertions always
---

# Apple Platform Verification Before Completion

## Overview

Claiming work is complete without verification is dishonesty, not efficiency.

**Core principle:** Evidence before claims, always.

**Violating the letter of this rule is violating the spirit of this rule.**

**Announce at start:** "I'm using the apple-verification skill to verify this work."

## The Iron Law

```
NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE.

"It should work" is not evidence.
"I didn't change that file" is not evidence.
Running the commands and showing the output IS evidence.
```

## Verification Sequence

Run in this exact order. Each step must pass before proceeding to the next.

### Step 1: SwiftLint

```bash
swiftlint --strict 2>&1
```

**Pass criteria:** 0 errors. Warnings are acceptable.

If errors exist → fix each one → re-run → repeat until 0 errors.

### Step 2: Build (Development scheme)

```bash
xcodebuild build \
  -scheme Development \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | grep -E 'error:|warning:|BUILD SUCCEEDED|BUILD FAILED'
```

**Pass criteria:** `BUILD SUCCEEDED`

If `BUILD FAILED` → read the error, fix root cause, re-run. Do NOT claim success.

### Step 3: Tests

```bash
xcodebuild test \
  -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | grep -E 'error:|Test Suite|Executed|passed|failed|FAILED'
```

**Pass criteria:** All test suites passed. 0 failures.

If tests fail → investigate root cause → fix → re-run. Do NOT skip failing tests.

### Step 4: Domain Layer Purity Check

```bash
# Verify Domain layer has no UIKit/SwiftUI/Alamofire/Moya imports
grep -r "import UIKit\|import SwiftUI\|import Alamofire\|import Moya\|import CoreData\|import SwiftData" \
  --include="*.swift" \
  Features/*/Domain/ 2>/dev/null && echo "❌ Domain has framework imports" || echo "✅ Domain is pure Swift"
```

### Step 5: Observation Compliance Check

```bash
# Verify no ObservableObject or @Published usage
grep -r "ObservableObject\|@Published" --include="*.swift" . \
  --exclude-dir=".build" 2>/dev/null \
  && echo "❌ Found ObservableObject/@Published — must use @Observable" \
  || echo "✅ Observation framework used correctly"
```

### Step 6: No Hardcoded Secrets Check

```bash
# Check for common secret patterns
grep -r "https://api\.\|api_key\|apiKey\|secret\|password" \
  --include="*.swift" \
  --exclude-dir=".build" \
  --exclude-dir="Tests" . 2>/dev/null | grep -v "//.*https://" | head -20 \
  && echo "⚠️ Review above — hardcoded values may need xcconfig migration" \
  || echo "✅ No obvious hardcoded secrets"
```

## Verification Report

After running all steps, produce this report:

```
## Verification Report

**Date:** YYYY-MM-DD HH:MM
**Scheme:** Development

| Check | Result | Details |
|-------|--------|---------|
| SwiftLint | ✅ / ❌ | 0 errors, N warnings |
| Build (Development) | ✅ / ❌ | BUILD SUCCEEDED / error message |
| Tests | ✅ / ❌ | N passed, M failed |
| Domain purity | ✅ / ❌ | — |
| Observation compliance | ✅ / ❌ | — |
| No hardcoded secrets | ✅ / ⚠️ | — |

**Overall: PASS / FAIL**

[If FAIL: specific errors and fix plan]
```

## After Verification Passes

Only after all ✅:

1. Announce: "All verification checks pass — work is complete."
2. Suggest next step (finishing skill for merge/PR decision)

## Common Failures and Root Causes

| Failure | Common Root Cause |
|---------|-------------------|
| SwiftLint: trailing whitespace | Editor not stripping trailing spaces |
| SwiftLint: line_length | Long `guard` statements — break with line continuation |
| Build: cannot find type | Missing `import` or file not in target |
| Build: referencing member on nil | Force-unwrap or unguarded optional |
| Test: XCTAssertEqual failed | State not reset between test cases — check `setUp` |
| Test: async test timeout | Missing `await` on async call in test |
| Domain: UIKit import | View logic leaked into entity or use case |
| ObservableObject found | Old code not migrated to `@Observable` |
