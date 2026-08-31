# xcconfig Multi-Scheme Pattern Reference

Three-scheme setup: Development · Staging · Production

---

## xcconfig File Structure

```
Configurations/
├── Shared.xcconfig          ← Common to ALL configurations
├── Development.xcconfig     ← Debug build, dev environment
├── Staging.xcconfig         ← Debug build, staging environment
└── Production.xcconfig      ← Release build, production environment
```

---

## Shared.xcconfig

```
// Shared.xcconfig
// Values common across all configurations

SWIFT_VERSION = 5.9
ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES = YES
ENABLE_BITCODE = NO
IPHONEOS_DEPLOYMENT_TARGET = 16.0

// Code signing — override per team as needed
CODE_SIGN_STYLE = Automatic
```

---

## Development.xcconfig

```
// Development.xcconfig
#include "Shared.xcconfig"

// Bundle & Display
APP_BUNDLE_ID = com.example.myapp.dev
APP_DISPLAY_NAME = MyApp (Dev)
APP_ENVIRONMENT = development

// API
API_BASE_URL = https://api-dev.example.com
API_VERSION = v1

// Feature flags
ENABLE_DEBUG_MENU = YES

// Logging
LOG_LEVEL = verbose
```

---

## Staging.xcconfig

```
// Staging.xcconfig
#include "Shared.xcconfig"

APP_BUNDLE_ID = com.example.myapp.staging
APP_DISPLAY_NAME = MyApp (Staging)
APP_ENVIRONMENT = staging

API_BASE_URL = https://api-staging.example.com
API_VERSION = v1

ENABLE_DEBUG_MENU = NO
LOG_LEVEL = debug
```

---

## Production.xcconfig

```
// Production.xcconfig
#include "Shared.xcconfig"

APP_BUNDLE_ID = com.example.myapp
APP_DISPLAY_NAME = MyApp
APP_ENVIRONMENT = production

API_BASE_URL = https://api.example.com
API_VERSION = v1

ENABLE_DEBUG_MENU = NO
LOG_LEVEL = error
```

---

## Info.plist Keys (reference xcconfig variables)

```xml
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

<key>APIBaseURL</key>
<string>$(API_BASE_URL)</string>

<key>APIVersion</key>
<string>$(API_VERSION)</string>

<key>AppEnvironment</key>
<string>$(APP_ENVIRONMENT)</string>

<key>LogLevel</key>
<string>$(LOG_LEVEL)</string>
```

---

## Swift Config Reader

```swift
// Core/Config/AppConfig.swift
import Foundation

enum AppConfig {

    // MARK: - Network

    static var apiBaseURL: URL {
        guard
            let string = infoValue(for: "APIBaseURL"),
            let url = URL(string: string)
        else { fatalError("APIBaseURL missing or malformed in Info.plist/xcconfig") }
        return url
    }

    static var apiVersion: String {
        infoValue(for: "APIVersion") ?? "v1"
    }

    // MARK: - Environment

    static var environment: Environment {
        let raw = infoValue(for: "AppEnvironment") ?? "production"
        return Environment(rawValue: raw) ?? .production
    }

    static var logLevel: LogLevel {
        let raw = infoValue(for: "LogLevel") ?? "error"
        return LogLevel(rawValue: raw) ?? .error
    }

    static var isDebugMenuEnabled: Bool {
        infoValue(for: "EnableDebugMenu").map { $0 == "YES" } ?? false
    }

    // MARK: - Helpers

    private static func infoValue(for key: String) -> String? {
        Bundle.main.infoDictionary?[key] as? String
    }

    // MARK: - Types

    enum Environment: String {
        case development, staging, production

        var isDevelopment: Bool { self == .development }
        var isProduction: Bool { self == .production }
    }

    enum LogLevel: String {
        case verbose, debug, error
    }
}
```

---

## Scheme-Specific App Icons

Create separate icon sets in `Assets.xcassets`:
- `AppIcon-Dev` — use a colored badge/overlay to distinguish
- `AppIcon-Staging` — different tint
- `AppIcon` — production (clean)

Reference in xcconfig:
```
// Development.xcconfig
ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon-Dev

// Staging.xcconfig
ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon-Staging

// Production.xcconfig
ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon
```

---

## xcodegen scheme integration

In `project.yml`:

```yaml
configs:
  Development: debug
  Staging: debug
  Production: release

targets:
  MyApp:
    configFiles:
      Development: Configurations/Development.xcconfig
      Staging: Configurations/Staging.xcconfig
      Production: Configurations/Production.xcconfig

schemes:
  Development:
    run:
      config: Development
    test:
      config: Development
    archive:
      config: Development

  Staging:
    run:
      config: Staging
    test:
      config: Staging
    archive:
      config: Staging

  Production:
    run:
      config: Production
    archive:
      config: Production
```

---

## CI Environment Overrides

In GitHub Actions, override xcconfig values for CI builds:

```yaml
- name: Build (Development)
  run: |
    xcodebuild build \
      -scheme Development \
      -destination 'generic/platform=iOS Simulator' \
      CODE_SIGNING_ALLOWED=NO \
      API_BASE_URL="$CI_API_BASE_URL" \
      2>&1 | grep -E 'error:|BUILD SUCCEEDED|BUILD FAILED'
```
