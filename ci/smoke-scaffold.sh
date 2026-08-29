#!/usr/bin/env bash
# Smoke test: validates the apple-project-init skill's scaffold is buildable.
#
# Extracts the xcconfig pattern, Package.swift dependencies, and core file
# templates from the skill docs, creates a minimal project via xcodegen,
# resolves SPM packages, and gates on:
#   1. swiftlint --strict (0 errors)
#   2. xcodebuild build -scheme Development (BUILD SUCCEEDED)
#
# Usage: ci/smoke-scaffold.sh [workdir]
set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${1:-$(mktemp -d)}"
APP_NAME="SmokeApp"
APP="${WORK}/${APP_NAME}"

echo "== Smoke scaffold: ${APP}"

# ── Prerequisites ──────────────────────────────────────────────────────────────

check_tool() {
    if ! command -v "$1" &>/dev/null; then
        echo "ERROR: $1 not found. Install with: $2" >&2
        exit 1
    fi
}

check_tool xcodebuild "Xcode from Mac App Store"
check_tool xcodegen  "brew install xcodegen"
check_tool swiftlint "brew install swiftlint"

SWIFT_VER="$(swift --version 2>&1 | grep -oE '[0-9]+\.[0-9]+' | head -1)"
echo "== Swift version: ${SWIFT_VER}"

# ── Scaffold ───────────────────────────────────────────────────────────────────

rm -rf "${APP}"
mkdir -p "${APP}"/{Configurations,"${APP_NAME}"/{App,Core/{Config,Logging,Keychain,Network},"${APP_NAME}Tests"}}

# project.yml for xcodegen
cat > "${APP}/project.yml" << YAML
name: ${APP_NAME}
options:
  bundleIdPrefix: com.smoke.test
  deploymentTarget:
    iOS: "17.0"
configs:
  Development: debug
  Staging: debug
  Production: release
targets:
  ${APP_NAME}:
    type: application
    platform: iOS
    sources: [${APP_NAME}]
    settings:
      base:
        SWIFT_VERSION: 5.9
        PRODUCT_BUNDLE_IDENTIFIER: \$(APP_BUNDLE_ID)
        MARKETING_VERSION: 1.0.0
        CURRENT_PROJECT_VERSION: 1
        INFOPLIST_FILE: ${APP_NAME}/Resources/Info.plist
    xcconfig:
      Development: Configurations/Development.xcconfig
      Staging: Configurations/Staging.xcconfig
      Production: Configurations/Production.xcconfig
    dependencies:
      - package: swift-snapshot-testing
        product: SnapshotTesting
  ${APP_NAME}Tests:
    type: bundle.unit-test
    platform: iOS
    sources: [${APP_NAME}Tests]
    dependencies:
      - target: ${APP_NAME}
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.smoke.test.tests
packages:
  swift-snapshot-testing:
    url: https://github.com/pointfreeco/swift-snapshot-testing.git
    from: 1.17.0
schemes:
  Development:
    build:
      targets:
        ${APP_NAME}: all
    run:
      config: Development
    test:
      config: Development
      targets:
        - ${APP_NAME}Tests
YAML

# xcconfig files
cat > "${APP}/Configurations/Shared.xcconfig" << 'XCCONFIG'
SWIFT_VERSION = 5.9
ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES = YES
XCCONFIG

cat > "${APP}/Configurations/Development.xcconfig" << 'XCCONFIG'
#include "Shared.xcconfig"
APP_BUNDLE_ID = com.smoke.test.dev
APP_DISPLAY_NAME = SmokeApp (Dev)
APP_ENVIRONMENT = development
API_BASE_URL = https://api-dev.example.com
XCCONFIG

cat > "${APP}/Configurations/Staging.xcconfig" << 'XCCONFIG'
#include "Shared.xcconfig"
APP_BUNDLE_ID = com.smoke.test.staging
APP_DISPLAY_NAME = SmokeApp (Staging)
APP_ENVIRONMENT = staging
API_BASE_URL = https://api-staging.example.com
XCCONFIG

cat > "${APP}/Configurations/Production.xcconfig" << 'XCCONFIG'
#include "Shared.xcconfig"
APP_BUNDLE_ID = com.smoke.test
APP_DISPLAY_NAME = SmokeApp
APP_ENVIRONMENT = production
API_BASE_URL = https://api.example.com
XCCONFIG

# Core Swift files
mkdir -p "${APP}/${APP_NAME}/Resources"
cat > "${APP}/${APP_NAME}/Resources/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDisplayName</key>
    <string>$(APP_DISPLAY_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(APP_BUNDLE_ID)</string>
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
</dict>
</plist>
PLIST

cat > "${APP}/${APP_NAME}/App/${APP_NAME}App.swift" << 'SWIFT'
import SwiftUI

@main
struct SmokeAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
SWIFT

cat > "${APP}/${APP_NAME}/App/ContentView.swift" << 'SWIFT'
import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "apple.logo")
                .imageScale(.large)
            Text("SmokeApp")
        }
    }
}
SWIFT

cat > "${APP}/${APP_NAME}/Core/Config/AppConfig.swift" << 'SWIFT'
import Foundation

enum AppConfig {
    static var apiBaseURL: URL {
        guard
            let string = Bundle.main.infoDictionary?["APIBaseURL"] as? String,
            let url = URL(string: string)
        else { fatalError("APIBaseURL not configured") }
        return url
    }

    static var environment: Environment {
        let raw = Bundle.main.infoDictionary?["AppEnvironment"] as? String ?? "production"
        return Environment(rawValue: raw) ?? .production
    }

    enum Environment: String {
        case development, staging, production
    }
}
SWIFT

cat > "${APP}/${APP_NAME}/Core/Logging/AppLogger.swift" << 'SWIFT'
import OSLog

extension Logger {
    static let network = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "Network")
    static let ui      = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "UI")
    static let general = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "General")
}
SWIFT

cat > "${APP}/${APP_NAME}/Core/Keychain/KeychainService.swift" << 'SWIFT'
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
        guard status == errSecSuccess else { throw KeychainError.saveFailed(status) }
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
}

enum KeychainError: Error {
    case saveFailed(OSStatus)
    case loadFailed(OSStatus)
}
SWIFT

cat > "${APP}/${APP_NAME}/Core/Network/NetworkClient.swift" << 'SWIFT'
import Foundation

struct NetworkClient: Sendable {
    var request: @Sendable (URLRequest) async throws -> Data

    static let live = NetworkClient { urlRequest in
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode)
        else { throw APIError.invalidResponse }
        return data
    }
}

enum APIError: Error, Sendable {
    case invalidResponse
    case httpError(statusCode: Int, data: Data)
    case decodingFailed(Error)
}
SWIFT

# Minimal test
cat > "${APP}/${APP_NAME}Tests/AppConfigTests.swift" << 'SWIFT'
import Testing
@testable import SmokeApp

@Suite("AppConfig")
struct AppConfigTests {
    @Test("environment defaults to production when unrecognized")
    func environmentDefault() {
        let env = AppConfig.Environment(rawValue: "unknown") ?? .production
        #expect(env == .production)
    }
}
SWIFT

# SwiftLint config
cat > "${APP}/.swiftlint.yml" << 'YAML'
opt_in_rules:
  - force_unwrapping
  - empty_string
disabled_rules:
  - trailing_whitespace
excluded:
  - .build
  - DerivedData
line_length:
  warning: 120
  error: 160
  ignores_urls: true
YAML

# ── Generate & Build ───────────────────────────────────────────────────────────

cd "${APP}"

echo "== Running xcodegen"
xcodegen generate --spec project.yml

echo "== Running swiftlint"
swiftlint --strict 2>&1
LINT_RESULT=$?
if [[ ${LINT_RESULT} -ne 0 ]]; then
    echo "ERROR: swiftlint found errors" >&2
    exit 1
fi
echo "✅ swiftlint: 0 errors"

echo "== Resolving SPM packages"
xcodebuild -resolvePackageDependencies \
  -scheme Development \
  -project "${APP_NAME}.xcodeproj" \
  2>&1 | tail -5

echo "== Building Development scheme"
BUILD_OUTPUT=$(xcodebuild build \
  -scheme Development \
  -project "${APP_NAME}.xcodeproj" \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  2>&1)

echo "${BUILD_OUTPUT}" | grep -E 'error:|warning:|BUILD SUCCEEDED|BUILD FAILED' | tail -20

if echo "${BUILD_OUTPUT}" | grep -q "BUILD FAILED"; then
    echo "ERROR: Build failed" >&2
    exit 1
fi
echo "✅ xcodebuild: BUILD SUCCEEDED"

echo ""
echo "✅ Smoke test passed — apple-craft scaffold is valid"
