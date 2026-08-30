---
name: apple-brainstorming
description: "You MUST use this before any creative work - creating features, building components, adding functionality, or modifying behavior. Explores user intent, requirements and design before implementation using Clean Architecture principles for Apple platforms."
---

# Brainstorming Apple Platform Features Into Designs

## Overview

Turn ideas into fully formed Apple platform designs through natural collaborative dialogue. Understand the current project context, ask focused questions one at a time, then present the design incrementally — checking understanding at each section.

**Announce at start:** "I'm using the apple-brainstorming skill to design this feature."

## The Process

### Phase 1: Understand Project Context

Check the project before asking any questions:

```bash
# Identify project structure
ls -la
ls *.xcodeproj 2>/dev/null || ls *.xcworkspace 2>/dev/null || echo "SPM project"
cat Package.swift 2>/dev/null | head -60

# Check architecture pattern in use
grep -r "@Observable\|ObservableObject\|@Reducer\|Reducer" --include="*.swift" -l | head -10

# Check existing features
ls -la */Features/ 2>/dev/null || find . -name "*.swift" -path "*/Features/*" | head -20

# Check xcconfig / scheme setup
ls -la */Configurations/ 2>/dev/null || find . -name "*.xcconfig" | head -10

# Identify networking, persistence layers
grep -r "import Alamofire\|import Moya\|URLSession\|SwiftData\|CoreData" --include="*.swift" -l | head -5
```

### Phase 2: Ask Questions One at a Time

Only one question per message. Prefer multiple-choice when possible.

**Key questions to explore (in order of priority):**
1. What problem does this feature solve? (user-facing outcome)
2. What data does it need? (entities, relationships)
3. Where does data come from? (remote API, local DB, both)
4. What actions can the user take? (maps to UseCases)
5. How does it connect to existing features? (navigation, shared state)
6. What are the error cases? (offline, empty, auth failure)
7. Are there performance constraints? (large lists, real-time updates)

### Phase 3: Design Presentation

Present the design in small sections (200–300 words each). After each section, ask: "Does this look right so far?"

**Section order:**
1. **Feature Overview** — purpose, user stories, success criteria
2. **Clean Architecture Structure** — folder layout, layer responsibilities
3. **Domain Layer** — entities, repository protocol, use cases (interface only)
4. **Data Layer** — DTOs, data sources, repository implementation approach
5. **Presentation Layer** — ViewModel state/actions (MV) or Reducer State/Action (TCA), view hierarchy
6. **Navigation** — how the user reaches this feature and navigates within it
7. **Error & Loading States** — how each failure case is handled in UI
8. **Testing Strategy** — which tests to write (Priority 1 → 5 order)

### Phase 4: Save Design Document

As soon as the design is technically complete (all sections in Phase 3 presented and settled), save it automatically — do not wait for explicit user sign-off or ask permission to save.

```bash
mkdir -p _Specs/designs
```

Save to `_Specs/designs/YYYY-MM-DD-<feature-name>-design.md` (kebab-case feature name, matching the folder _Specs/plans/ will use for the paired plan doc):

```markdown
# <Feature Name> Design

**Date:** YYYY-MM-DD
**Architecture:** MV / TCA
**Status:** Draft

## Overview
[Purpose and user stories]

## Clean Architecture Structure
[Folder layout]

## Domain Layer
[Entities, repository protocol, use cases]

## Data Layer
[DTOs, data sources, repository impl approach]

## Presentation Layer
[ViewModel state/actions or TCA State/Action/Effect]

## Navigation
[Entry points, transitions, deep links]

## Error Handling
[Error cases and UI treatment]

## Testing Strategy
[Priority-ordered test plan]
```

## Output

After brainstorming, say:
```
✅ Design complete and saved to _Specs/designs/YYYY-MM-DD-<name>-design.md

Next step: Use /plan to create the implementation plan from this design.
```
