---
name: apple-worktrees
description: Use when starting feature work that needs isolation from current workspace - creates isolated git worktrees with Apple project setup
---

# Using Git Worktrees for Apple Platform Development

Git worktrees let you work on multiple branches simultaneously in separate directories. Each worktree is fully independent — you can run different scheme configurations, have different SPM resolutions, without affecting your main workspace.

**Core principle:** Isolated workspace = safe experimentation + parallel development.

**Announce at start:** "I'm using the apple-worktrees skill to create an isolated workspace."

## When to Use

- Starting a new feature that needs isolation from in-progress work
- Experimental refactors (architecture changes, SPM dependency updates)
- Reproducing a bug from a specific commit without losing current work
- Running two features side-by-side for comparison

## Creating a Worktree

```bash
# Create a new branch + worktree in one step
git worktree add ../MyApp-feature-auth -b feature/auth

# Or checkout existing branch
git worktree add ../MyApp-fix-crash fix/item-list-crash

# Verify
git worktree list
```

## Worktree Setup

After creating, set up the new worktree for development:

```bash
cd ../MyApp-feature-auth

# Resolve SPM packages
xcodebuild -resolvePackageDependencies -scheme Development

# Verify it builds
xcodebuild build \
  -scheme Development \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | grep -E 'BUILD SUCCEEDED|BUILD FAILED'

# Verify lint
swiftlint --strict
```

## Working in a Worktree

All apple-craft skills work normally in a worktree. The worktree has its own:
- Working directory
- Index (staged changes)
- HEAD (current commit / branch)

But shares:
- The git object database (efficient — no file duplication)
- The remote configuration

## Committing from a Worktree

```bash
# Normal Conventional Commits workflow
git add Features/Auth/
git commit -m "feat(auth/domain): add user entity and auth repository protocol"
```

## Finishing Worktree Work

After work is complete and verified:

```bash
# Back in main workspace
cd ../MyApp

# Option A: Merge the branch
git merge feature/auth --no-ff -m "feat(auth): merge authentication feature"

# Option B: Create PR
git push origin feature/auth
gh pr create --title "feat(auth): authentication feature" --body "..."

# Remove the worktree
git worktree remove ../MyApp-feature-auth

# Delete the branch
git branch -d feature/auth
```

## Worktree Constraints

- Never open the same `.xcodeproj` in two Xcode windows simultaneously — Xcode writes to shared DerivedData and conflicts occur
- Use separate DerivedData per worktree if running two builds simultaneously:
```bash
xcodebuild build -scheme Development \
  -derivedDataPath ../MyApp-feature-auth/.build/deriveddata \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```
