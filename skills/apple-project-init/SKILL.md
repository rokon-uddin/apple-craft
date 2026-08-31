---
name: apple-project-init
description: Creates a new Apple platform project with Clean Architecture, xcconfig multi-scheme setup, and production-ready scaffolding for iOS, iPadOS, and macOS
---

# Apple Platform Project Initialization

Use when: "new project", "create project", "start project", "init iOS app"

## Workflow Overview

```
Step 1: Project Info      → name, bundle ID, description
Step 2: Architecture      → MV or TCA
Step 3: UI Framework      → SwiftUI or UIKit
Step 4: Stack Choices     → persistence, networking, platform targets
Step 5: Generate          → create project, structure, core files
Step 6: Verify            → build, lint, commit
Step 7: Memory & Docs     → .claude/ memory scaffold, _Specs/ for designs & plans
```

---

## Step 1: Gather Project Info

Ask user for:

| Field | Example | Notes |
|-------|---------|-------|
| Project name | `MyApp` (UpperCamelCase) | Used as Xcode target name |
| Bundle ID base | `com.example.myapp` | Dev/Staging/Prod suffixed automatically |
| Description | "Task management app" | README and Info.plist |
| Primary author / org | `Example Corp` | Copyright header |

---

## Step 2: Architecture Pattern

Ask user to choose:

| Option | Description | DI | Navigation |
|--------|-------------|-----|-----------|
| **MV** | Model-View with `@Observable` ViewModels. Apple-recommended for SwiftUI. | SwiftEnvironment `@Entry` | Navigator (hmlongco) |
| **TCA** | The Composable Architecture. Reducer-based, highly testable, unidirectional. | TCA `@Dependency` | TCACoordinators |

**⚠️ Observation constraint:** Both patterns MUST use `@Observable` (Observation framework). `ObservableObject`/`@Published` is prohibited.

**iOS version note:**
- `@Observable` macro requires **iOS 17+**
- TCA + `swift-perception` backports `@Perceptible` to **iOS 16+**
- If user chooses MV: minimum becomes **iOS 17** (inform them)
- If user chooses TCA: minimum stays **iOS 16** (using swift-perception)

---

## Step 3: UI Framework

| Option | Notes |
|--------|-------|
| **SwiftUI** | Recommended. Full `@Observable` + Navigator/TCACoordinators. |
| **UIKit** | For teams with existing UIKit expertise. Coordinator pattern for navigation. |
| **Mixed** | UIKit host + SwiftUI leaves. Use `UIHostingController`. |

---

## Step 4: Stack Choices

### Persistence
| Option | Requires |
|--------|---------|
| **None** | — |
| **CoreData** | iOS 16+ ✅ |
| **SwiftData** | iOS 17+ ⚠️ (inform user) |

### Networking
| Option | SPM Package |
|--------|------------|
| **URLSession** (built-in) | No additional package |
| **Alamofire** | `https://github.com/Alamofire/Alamofire.git` |
| **Moya** | `https://github.com/Moya/Moya.git` (brings Alamofire) |

### Platform Targets
| Option | Notes |
|--------|-------|
| **iOS only** | Standard |
| **iOS + macOS** | Mac Catalyst or native macOS target |
| **Multiplatform** | SwiftUI only; separate targets |

### Modular Architecture

Ask the user: "Should this project be **modular** — each shared layer (e.g. `NetworkingKit`, `PersistenceKit`) and, optionally, each feature packaged as its own local Swift Package, with cross-package dependencies managed automatically as the project grows — or **monolithic**, with layers as plain folders in one app target?"

| Option | Structure |
|--------|-----------|
| **Monolithic (default)** | Single app target; layers/features are folders under `Core/` and `Features/` |
| **Modular (local SPM)** | Each shared layer and (if the user wants) each feature is its own local Swift Package at the project root (e.g. `NetworkingKit/`, `PersistenceKit/`, `Features/<Name>Kit/`), added to the app target as local package dependencies |

If **Modular** is chosen, ask a separate plain-text follow-up (not a multiple-choice question) for which layers/features start as packages — default suggestion: networking + persistence layers; feature packages can be added later per-feature. Record the choice in `.claude/memory/project.md` (Step 6.1) — `apple-planning` and `apple-executing` read this to know whether new features must be scaffolded as packages and to manage each package's `Package.swift` `dependencies:` automatically.

**Tool usage for Steps 1–4:** gather Step 1's fields (project name, bundle ID, description, author) and any open-ended follow-up (like the package list above) as plain conversational questions. Use the `AskUserQuestion` tool only for the fixed-choice questions in Steps 2–4 (Architecture, UI Framework, Persistence, Networking, Platform Targets, Modular Architecture) — each call takes at most 4 questions and each question at most 4 options, so split them across multiple calls rather than combining, and never put free-text prompts inside an `options` list.

---

## Step 5: Project Generation

### 5.1a Modular Packages (only if Modular was chosen in Step 4) — scaffold BEFORE project.yml

Scaffold these first so `project.yml` (5.1) can reference them from the start — this is what makes them show up wired into the Xcode project, not just sitting on disk unreferenced.

For each chosen layer/feature package (e.g. `NetworkingKit`, `PersistenceKit`), create a local Swift Package as a sibling folder physically at the **root of the project directory** (next to where `<AppName>/`, `<AppName>.xcodeproj`, and `project.yml` will live — never nested inside the app target's folder):

```bash
mkdir -p NetworkingKit/Sources/NetworkingKit NetworkingKit/Tests/NetworkingKitTests
```

`NetworkingKit/Package.swift`:
```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NetworkingKit",
    platforms: [.iOS(.v17), .macOS(.v14)],  // macOS lets `swift test` run without a simulator
    products: [
        .library(name: "NetworkingKit", targets: ["NetworkingKit"])
    ],
    targets: [
        .target(name: "NetworkingKit"),
        .testTarget(name: "NetworkingKitTests", dependencies: ["NetworkingKit"])
    ]
)
```

Repeat per package. If one package depends on another (e.g. a `Features/ItemsKit` package uses `PersistenceKit`), add it to the dependent's `Package.swift`:
```swift
dependencies: [
    .package(path: "../PersistenceKit")
],
targets: [
    .target(name: "ItemsKit", dependencies: ["PersistenceKit"])
]
```

Keep the full list of package names — you need it for the `packages:` and `dependencies:` blocks in 5.1 next.

### 5.1 Create Xcode Project via xcodegen

Create `project.yml` for xcodegen (install: `brew install xcodegen`). **If Modular was chosen, the `packages:` top-level key and each target's `dependencies: - package: <Name>` entries below MUST be included in this same file, written now — never generate the project first and go back to add packages in a separate pass, or they end up scaffolded on disk with no reference in the `.xcodeproj`:**

```yaml
name: <AppName>
options:
  bundleIdPrefix: <BundleIDBase>
  deploymentTarget:
    iOS: "16.0"   # or 17.0 if MV or SwiftData chosen

configs:
  Development: debug
  Staging: debug
  Production: release

# Non-source folders shown in the Xcode Project Navigator but excluded from
# the build — this is what makes _Specs/ (and its docs) visible in Xcode.
fileGroups:
  - _Specs

# Modular only (omit this whole key for Monolithic projects) — one entry per
# package scaffolded in 5.1a, path relative to project root:
packages:
  NetworkingKit:
    path: NetworkingKit
  PersistenceKit:
    path: PersistenceKit

targets:
  <AppName>:
    type: application
    platform: iOS
    sources: [<AppName>]
    settings:
      base:
        SWIFT_VERSION: 5.9
        PRODUCT_BUNDLE_IDENTIFIER: $(APP_BUNDLE_ID)
        MARKETING_VERSION: 1.0.0
        CURRENT_PROJECT_VERSION: 1
        INFOPLIST_FILE: <AppName>/Resources/Info.plist
      configs:
        Development:
          INFOPLIST_FILE: <AppName>/Resources/Info.plist
        Staging: {}
        Production: {}
    xcconfig:
      Development: Configurations/Development.xcconfig
      Staging: Configurations/Staging.xcconfig
      Production: Configurations/Production.xcconfig
    dependencies:
      # Added per stack choices below (Alamofire/Moya, etc.)
      # Modular only — one per package from 5.1a, so the app target actually
      # links against it (this is the entry that makes it appear in Xcode,
      # not just the `packages:` key above):
      - package: NetworkingKit
      - package: PersistenceKit

  <AppName>Tests:
    type: bundle.unit-test
    platform: iOS
    sources: [<AppName>Tests]
    dependencies:
      - target: <AppName>
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: <BundleIDBase>.tests

  <AppName>UITests:
    type: bundle.ui-testing
    platform: iOS
    sources: [<AppName>UITests]
    dependencies:
      - target: <AppName>

schemes:
  Development:
    build:
      targets:
        <AppName>: all
    run:
      config: Development
    test:
      config: Development
      targets:
        - <AppName>Tests
        - <AppName>UITests
    profile:
      config: Development
    analyze:
      config: Development
    archive:
      config: Development

  Staging:
    build:
      targets:
        <AppName>: all
    run:
      config: Staging
    test:
      config: Staging
      targets:
        - <AppName>Tests
    archive:
      config: Staging

  Production:
    build:
      targets:
        <AppName>: all
    run:
      config: Production
    archive:
      config: Production
```

```bash
xcodegen generate
```

**Verify packages are actually wired (Modular only):** after `xcodegen generate`, confirm each package shows up as a package reference in the project — `grep -c "XCLocalSwiftPackageReference" <AppName>.xcodeproj/project.pbxproj` should return a count ≥ 1, and `grep "productName = <PackageName>"` should find each package name. If either check comes back empty, `packages:`/`dependencies:` in `project.yml` were incomplete — fix `project.yml` and re-run `xcodegen generate` before moving on; don't just leave the package folders sitting on disk.

**Ongoing rule (enforced by `apple-planning`/`apple-executing`):** in a modular project, a new feature that is meant to be its own package is scaffolded the same way as 5.1a — `Package.swift` + `Sources/` + `Tests/` at the project root, registered under `packages:` in `project.yml`, added as a target dependency — in the same edit, then `xcodegen generate` run and verified with the same grep check above. Each package's `Package.swift` `dependencies:` array is kept in sync with what its code actually imports — Claude manages this automatically, the user never hand-edits it.

### 5.2 xcconfig Files

Create `Configurations/` with four files:

#### `Configurations/Shared.xcconfig`
```
// Shared across all configurations
SWIFT_VERSION = 5.9
ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES = YES
ENABLE_BITCODE = NO
```

#### `Configurations/Development.xcconfig`
```
#include "Shared.xcconfig"

APP_BUNDLE_ID = <BundleIDBase>.dev
APP_DISPLAY_NAME = <AppName> (Dev)
APP_ENVIRONMENT = development
API_BASE_URL = https://api-dev.example.com
```

#### `Configurations/Staging.xcconfig`
```
#include "Shared.xcconfig"

APP_BUNDLE_ID = <BundleIDBase>.staging
APP_DISPLAY_NAME = <AppName> (Staging)
APP_ENVIRONMENT = staging
API_BASE_URL = https://api-staging.example.com
```

#### `Configurations/Production.xcconfig`
```
#include "Shared.xcconfig"

APP_BUNDLE_ID = <BundleIDBase>
APP_DISPLAY_NAME = <AppName>
APP_ENVIRONMENT = production
API_BASE_URL = https://api.example.com
```

### 5.3 Info.plist

`<AppName>/Resources/Info.plist` — xcconfig variables referenced here:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDisplayName</key>
    <string>$(APP_DISPLAY_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(APP_BUNDLE_ID)</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleName</key>
    <string>$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$(MARKETING_VERSION)</string>
    <key>CFBundleVersion</key>
    <string>$(CURRENT_PROJECT_VERSION)</string>
    <key>APIBaseURL</key>
    <string>$(API_BASE_URL)</string>
    <key>AppEnvironment</key>
    <string>$(APP_ENVIRONMENT)</string>
    <key>LSRequiresIPhoneOS</key>
    <true/>
    <key>UILaunchStoryboardName</key>
    <string>LaunchScreen</string>
    <key>UISupportedInterfaceOrientations</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
    </array>
</dict>
</plist>
```

### 5.4 Folder Structure

```
<AppName>/
├── App/
│   ├── <AppName>App.swift          ← @main entry point (SwiftUI)
│   └── ContentView.swift           ← Root view / app coordinator
├── Configurations/
│   ├── Shared.xcconfig
│   ├── Development.xcconfig
│   ├── Staging.xcconfig
│   └── Production.xcconfig
├── Core/
│   ├── Config/
│   │   └── AppConfig.swift         ← Reads from Info.plist/xcconfig
│   ├── Constants/
│   │   └── Constants.swift         ← All user-facing strings, screen-by-screen enums
│   ├── DI/
│   │   └── AppEnvironment.swift    ← @Entry extensions (MV) or Dependencies.swift (TCA)
│   ├── Network/
│   │   ├── NetworkClient.swift     ← URLSession/Alamofire/Moya wrapper
│   │   └── APIError.swift          ← Domain-level network errors
│   ├── Persistence/
│   │   └── AppDatabase.swift       ← CoreData container or SwiftData ModelContainer
│   ├── Keychain/
│   │   └── KeychainService.swift
│   ├── Logging/
│   │   └── AppLogger.swift         ← OSLog wrappers
│   └── Extensions/
│       └── Foundation+Extensions.swift
├── Features/
│   └── <Feature>/
│       ├── Domain/
│       │   ├── Entities/
│       │   ├── Repositories/       ← Protocols only
│       │   └── UseCases/
│       ├── Data/
│       │   ├── DTOs/
│       │   ├── DataSources/
│       │   └── Repositories/       ← Implementations
│       └── Presentation/
│           ├── ViewModels/         ← (MV) @Observable classes
│           ├── Reducers/           ← (TCA) @Reducer structs
│           ├── Views/
│           └── Components/
├── Shared/
│   └── Components/
│       └── LoadingView.swift
└── Resources/
    ├── Assets.xcassets
    ├── Info.plist
    └── Localizable.xcstrings       ← Xcode 15+ String Catalog

<AppName>Tests/
├── Domain/
├── Data/
└── Presentation/

<AppName>UITests/
└── Flows/

_Specs/                 ← Design docs and plans (created in Step 7, not part of the Xcode target)
├── designs/
└── plans/

.claude/                 ← Memory scaffold (created in Step 7)
└── memory/
```

### 5.5 Core Files

#### `Core/Config/AppConfig.swift`
```swift
import Foundation

enum AppConfig {
    static var apiBaseURL: URL {
        guard
            let string = Bundle.main.infoDictionary?["APIBaseURL"] as? String,
            let url = URL(string: string)
        else { fatalError("APIBaseURL not configured in xcconfig") }
        return url
    }

    static var environment: Environment {
        let value = Bundle.main.infoDictionary?["AppEnvironment"] as? String ?? ""
        return Environment(rawValue: value) ?? .production
    }

    enum Environment: String {
        case development, staging, production

        var isDevelopment: Bool { self == .development }
    }
}
```

#### `Core/Constants/Constants.swift`
```swift
import Foundation

// All user-facing and hardcoded strings live here, one nested enum per screen.
// Never write a string literal directly in a View, ViewModel, or Reducer —
// add a case here and reference it instead. Enforced in apple-planning and
// apple-executing.
enum Constants {
    enum Common {
        static let ok = "OK"
        static let cancel = "Cancel"
        static let retry = "Retry"
        static let genericErrorMessage = "Something went wrong. Please try again."
    }

    // enum <ScreenName> {
    //     static let navigationTitle = "..."
    //     static let emptyStateMessage = "..."
    // }
}
```

#### `Core/Logging/AppLogger.swift`
```swift
import OSLog

extension Logger {
    static let network  = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "Network")
    static let data     = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "Data")
    static let ui       = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "UI")
    static let general  = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "General")
}
```

#### `Core/Keychain/KeychainService.swift`
```swift
import Foundation
import Security

final class KeychainService {
    static let shared = KeychainService()
    private init() {}

    func save(_ value: String, forKey key: String) throws {
        let data = Data(value.utf8)
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecValueData: data
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.saveFailed(status)
        }
    }

    func load(forKey key: String) throws -> String {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8)
        else { throw KeychainError.loadFailed(status) }
        return string
    }

    func delete(forKey key: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum KeychainError: Error {
    case saveFailed(OSStatus)
    case loadFailed(OSStatus)
}
```

#### MV + SwiftUI: `Core/DI/AppEnvironment.swift`
```swift
import SwiftUI

// Register all dependencies here using @Entry macro.
// Views read them via @Environment(\.keyName).
extension EnvironmentValues {
    // Add your repository and service entries here:
    // @Entry var itemRepository: any ItemRepositoryProtocol = ItemRepositoryImpl()
}
```

#### TCA: `Core/DI/Dependencies+App.swift`
```swift
import Dependencies

// Register TCA dependencies here.
// Each feature registers its own DependencyKey in its own file.
// This file bootstraps shared app-level dependencies.

// Example:
// extension DependencyValues {
//     var networkClient: NetworkClient {
//         get { self[NetworkClientKey.self] }
//         set { self[NetworkClientKey.self] = newValue }
//     }
// }
```

#### `Core/Network/NetworkClient.swift` (URLSession variant)
```swift
import Foundation
import OSLog

struct NetworkClient: Sendable {
    var request: @Sendable (URLRequest) async throws -> Data

    static let live = NetworkClient { urlRequest in
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            Logger.network.error("HTTP \(httpResponse.statusCode) for \(urlRequest.url?.absoluteString ?? "")")
            throw APIError.httpError(statusCode: httpResponse.statusCode, data: data)
        }
        return data
    }

    static let mock = NetworkClient { _ in Data() }
}

enum APIError: Error, Sendable {
    case invalidResponse
    case httpError(statusCode: Int, data: Data)
    case decodingFailed(Error)
    case unknown(Error)
}
```

#### SwiftLint: `.swiftlint.yml`
```yaml
# apple-craft SwiftLint configuration
opt_in_rules:
  - array_init
  - closure_end_indentation
  - closure_spacing
  - contains_over_filter_count
  - contains_over_first_not_nil
  - empty_collection_literal
  - empty_string
  - explicit_init
  - first_where
  - force_unwrapping
  - implicitly_unwrapped_optional
  - last_where
  - literal_expression_end_indentation
  - multiline_parameters
  - operator_usage_whitespace
  - overridden_super_call
  - pattern_matching_keywords
  - prefer_self_type_over_type_of_self
  - redundant_nil_coalescing
  - sorted_first_last
  - switch_case_on_newline
  - unneeded_parentheses_in_closure_argument
  - vertical_parameter_alignment_on_call

disabled_rules:
  - trailing_whitespace   # handled by editor

excluded:
  - .build
  - DerivedData
  - Pods

line_length:
  warning: 120
  error: 160
  ignores_urls: true
  ignores_comments: true

function_body_length:
  warning: 50
  error: 100

type_body_length:
  warning: 300
  error: 500

file_length:
  warning: 500
  error: 800

identifier_name:
  min_length: 2
  excluded:
    - id
    - x
    - y
```

### 5.6 Package.swift Dependencies

Add to `project.yml` under `targets > <AppName> > dependencies` based on choices:

**Always include:**
```yaml
packages:
  # Testing
  swift-snapshot-testing:
    url: https://github.com/pointfreeco/swift-snapshot-testing.git
    from: 1.17.0
```

**MV + SwiftUI:**
```yaml
  Navigator:
    url: https://github.com/hmlongco/Navigator.git
    from: 2.0.0
```

**TCA:**
```yaml
  swift-composable-architecture:
    url: https://github.com/pointfreeco/swift-composable-architecture.git
    from: 1.15.0
  TCACoordinators:
    url: https://github.com/johnpatrickmorgan/TCACoordinators.git
    from: 0.10.0
```

**Alamofire:**
```yaml
  Alamofire:
    url: https://github.com/Alamofire/Alamofire.git
    from: 5.10.0
```

**Moya:**
```yaml
  Moya:
    url: https://github.com/Moya/Moya.git
    from: 15.0.3
```

### 5.7 Generate and Validate

```bash
# Generate Xcode project
xcodegen generate

# Install SwiftLint if needed
which swiftlint || brew install swiftlint

# Lint
swiftlint --strict

# Resolve SPM packages
xcodebuild -resolvePackageDependencies -scheme Development

# Build
xcodebuild build \
  -scheme Development \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | grep -E 'error:|BUILD SUCCEEDED|BUILD FAILED'
```

**Must achieve:** `BUILD SUCCEEDED` with 0 SwiftLint errors.

---

## Step 6: Memory Scaffold + _Specs Folder

### 6.1 `.claude/` Memory Scaffold

```bash
mkdir -p .claude/memory
```

Create `.claude/memory/MEMORY.md`:
```markdown
# Memory Index

One-line pointers to memory files in this folder. Keep entries under 150 chars.

- [Project Overview](project.md) — architecture, stack, and the Constants.swift rule
```

Create `.claude/memory/project.md`:
```markdown
---
name: project-overview
description: Core facts about <AppName> — architecture, stack choices, conventions
metadata:
  type: project
---

- Architecture: MV / TCA
- UI Framework: SwiftUI / UIKit
- Persistence: None / CoreData / SwiftData
- Networking: URLSession / Alamofire / Moya
- Minimum platform: iOS 16 / 17
- Module structure: Monolithic (folders) / Modular (local SPM packages)
- Local packages (Modular only, physically at project root, registered under `packages:` in `project.yml`): NetworkingKit, PersistenceKit, ...
- All user-facing strings live in `Core/Constants/Constants.swift`, one enum per screen — never hardcode a string literal in Presentation code.
- Design docs: `_Specs/designs/`. Plans: `_Specs/plans/`.
```

### 6.2 `_Specs/` Folder for Designs & Plans

```bash
mkdir -p _Specs/designs _Specs/plans
touch _Specs/designs/.gitkeep _Specs/plans/.gitkeep

# _Specs is declared under `fileGroups` in project.yml (Step 5.1) so it shows up
# in the Xcode Project Navigator as a blue folder reference, excluded from the
# build. Regenerate now that the folder exists on disk, or Xcode won't show it:
xcodegen generate
```

`apple-brainstorming` saves confirmed feature designs to `_Specs/designs/YYYY-MM-DD-<feature-name>-design.md`; `apple-planning` saves confirmed implementation plans to `_Specs/plans/YYYY-MM-DD-<feature-name>-plan.md`. Since `_Specs` is a folder reference (not a synchronized group), files added to it later on disk (new design/plan docs) appear automatically in Xcode without another `xcodegen generate` — but if a new *subfolder* is ever added under `_Specs`, re-run `xcodegen generate` to pick it up.

---

## Step 7: Initialize Git + Initial Commit

```bash
git init
git add .
git commit -m "feat: initial <AppName> project with Clean Architecture

- Architecture: MV/TCA
- UI: SwiftUI/UIKit
- Persistence: None/CoreData/SwiftData
- Networking: URLSession/Alamofire/Moya
- Schemes: Development, Staging, Production via xcconfig
- Testing: Swift Testing, swift-snapshot-testing, XCUITest
- Constants.swift for centralized, screen-by-screen string management
- .claude/memory scaffold and _Specs/{designs,plans} folders"
```

---

## Completion Checklist

- [ ] xcodegen generates valid .xcodeproj
- [ ] Three schemes configured (Development, Staging, Production)
- [ ] xcconfig files for each scheme
- [ ] Bundle IDs: `.dev`, `.staging`, bare for production
- [ ] `AppConfig.swift` reads env values from Info.plist ← xcconfig
- [ ] Folder structure follows Clean Architecture
- [ ] `AppLogger.swift` with OSLog categories
- [ ] `KeychainService.swift` scaffolded
- [ ] `Core/Constants/Constants.swift` scaffolded with `Common` enum
- [ ] `.swiftlint.yml` in project root
- [ ] `swiftlint` passes with 0 errors
- [ ] `xcodebuild build -scheme Development` passes
- [ ] `@Observable` used (no `ObservableObject`)
- [ ] `.claude/memory/MEMORY.md` and `project.md` created
- [ ] `_Specs/designs/` and `_Specs/plans/` created
- [ ] Git initialized with conventional commit

---

## Output to User

```
✅ Project '<AppName>' created successfully!

📁 Structure: Clean Architecture (Domain → Data → Presentation)
🏗  Architecture: MV / TCA
🎨 UI Framework: SwiftUI / UIKit
💾 Persistence: CoreData / SwiftData / None
🌐 Networking: URLSession / Alamofire / Moya
🎯 Schemes: Development · Staging · Production
🧩 Strings: Core/Constants/Constants.swift (screen-by-screen enums, no hardcoded literals)
🧠 Memory: .claude/memory/ scaffolded
📄 Docs: _Specs/designs/ · _Specs/plans/

Bundle IDs:
  Dev:        <BundleIDBase>.dev
  Staging:    <BundleIDBase>.staging
  Production: <BundleIDBase>

⚠️  Notes:
  [if MV or SwiftData chosen] Minimum iOS bumped to 17.0 for @Observable / SwiftData

Next steps:
  1. cd <AppName>
  2. open <AppName>.xcodeproj
  3. Select Development scheme and run
  4. Use /brainstorm to design your first feature
```

---

## References

For detailed code templates per stack, see:
- `references/mv-swiftui-pattern.md`
- `references/tca-swiftui-pattern.md`
- `references/mv-uikit-pattern.md`
- `references/xcconfig-pattern.md`
