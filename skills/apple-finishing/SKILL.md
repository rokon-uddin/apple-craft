---
name: apple-finishing
description: Use when implementation is complete, all tests pass, and you need to decide how to integrate the work - guides completion of Apple platform development work with structured options
---

# Finishing an Apple Platform Development Branch

## Overview

Guide completion of Apple platform work by verifying everything is green, presenting clear options, and executing the chosen workflow cleanly.

**Core principle:** Verify tests → Squash or structure commits → Present options → Execute choice

**Announce at start:** "I'm using the apple-finishing skill to complete this work."

## Step 1: Verify Everything Passes

**Do not skip this.** Even if you ran verification earlier.

```bash
swiftlint --strict 2>&1 | tail -5

xcodebuild test \
  -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | grep -E 'Test Suite|Executed|passed|failed'
```

If anything fails → stop → fix → re-verify → do not present options until green.

## Step 2: Review Commit History

```bash
git log --oneline origin/main..HEAD
```

Check that all commits follow Conventional Commits format. Fix any that don't before presenting options.

**Conventional Commits recap:**
```
feat(scope): description
fix(scope): description
test(scope): description
refactor(scope): description
build(scope): description

# Multi-line when needed:
feat(auth/presentation): add login screen

- @Observable LoginViewModel with credential validation
- Navigator-based routing to home on success
- Error banner for failed login attempts
```

## Step 3: Present Options

```
## ✅ All Checks Passing

swiftlint: 0 errors
Build (Development): BUILD SUCCEEDED
Tests: N passed, 0 failed

Commits on this branch:
- feat(auth/domain): add user entity and auth repository protocol
- feat(auth/data): implement auth repository with URLSession
- feat(auth/presentation): add login view model and screen
- test(auth): add repository and view model unit tests

---

Choose how to finish this work:

**A — Merge to main (squash)**
Squash all branch commits into one conventional commit on main.
Best for: Small, self-contained features.

**B — Merge to main (merge commit)**
Keep full commit history, add a merge commit.
Best for: Features with meaningful commit history worth preserving.

**C — Open Pull Request**
Push branch and open PR for team review.
Best for: Team projects, code review required before merge.

**D — Keep branch open**
Leave branch as-is. No merge yet.
Best for: Work in progress, waiting on dependency.

**E — Discard branch**
Delete branch. Work is abandoned.
Best for: Exploratory work that won't ship.
```

## Step 4: Execute the Chosen Option

### Option A — Squash Merge

```bash
# Switch to main
git checkout main
git pull origin main

# Squash merge
git merge --squash <feature-branch>

# Write conventional commit for the entire feature
git commit -m "feat(<scope>): <feature description>

<body: what was built, key decisions>

<footer: any breaking changes or issue refs>"

# Push
git push origin main
```

### Option B — Merge Commit

```bash
git checkout main
git pull origin main
git merge --no-ff <feature-branch> -m "feat(<scope>): merge <feature> feature"
git push origin main
```

### Option C — Pull Request

```bash
git push origin <feature-branch>

# GitHub CLI
gh pr create \
  --title "feat(<scope>): <feature description>" \
  --body "## Summary

$(git log --oneline origin/main..HEAD | sed 's/^/- /')

## Changes
- [describe key changes]

## Testing
- [ ] Priority 1 tests pass (Repository/DataSource)
- [ ] Priority 2 tests pass (ViewModel/Reducer)
- [ ] swiftlint: 0 errors
- [ ] xcodebuild build: BUILD SUCCEEDED

## Checklist
- [ ] Domain layer has zero framework imports
- [ ] No ObservableObject/@Published
- [ ] All config via xcconfig, no hardcoded values"
```

### Option D — Keep Branch Open

```bash
# Ensure branch is pushed for backup
git push origin <feature-branch>
echo "Branch kept open: <feature-branch>"
```

### Option E — Discard Branch

```bash
# Delete local branch
git branch -d <feature-branch>

# Delete remote branch (only if pushed)
git push origin --delete <feature-branch>
```

## Step 5: Clean Up

After merge (Options A or B):

```bash
# Delete the feature branch locally
git branch -d <feature-branch>

# Delete remote if it was pushed
git push origin --delete <feature-branch> 2>/dev/null || echo "Remote branch already gone"

# Confirm main is clean
git log --oneline -5
```
