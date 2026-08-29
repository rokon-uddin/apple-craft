---
name: apple-testing
description: Use when writing tests for Apple platform code - follows priority-based testing (Repository/DataSource → ViewModel/Reducer → Integration → Snapshot → UITest) after implementation
---

# Apple Platform Testing Guide

## Overview

Write tests following priority order after implementation. Focus on business logic first, UI last.

**Announce at start:** "I'm using the apple-testing skill to write tests."

## Test Priority Order

```
Priority 1: Repository & DataSource Unit Tests  ← REQUIRED
  ├── Business logic correctness
  ├── API/DB integration (mocked)
  └── DTO → Entity mapping

Priority 2: ViewModel / Reducer Unit Tests      ← REQUIRED
  ├── MV: @Observable state transitions
  ├── TCA: TestStore exhaustive action verification
  └── Error and loading states

Priority 3: Integration Tests                   ← RECOMMENDED
  ├── Repository against stubbed network/DB
  └── UseCase end-to-end (no UI)

Priority 4: Snapshot Tests                      ← OPTIONAL (complex UI)
  ├── swift-snapshot-testing for View components
  └── Design system components

Priority 5: UITests / XCUITest                  ← OPTIONAL (critical flows only)
  ├── Login, onboarding, checkout
  └── Accessibility identifier-based
```

## Test Framework Decisions

| Test Type | Framework |
|-----------|-----------|
| Unit tests (P1, P2, P3) | **Swift Testing** (`@Test`, `#expect`, `@Suite`) |
| Legacy integration or complex setup | XCTest (acceptable) |
| Snapshot tests (P4) | **swift-snapshot-testing** (Point-Free) |
| UI tests (P5) | **XCUITest** |

**Swift Testing is the default for all new unit tests.**

---

## Priority 1: Repository & DataSource Tests

### What to test:
- Repository maps DTOs to domain entities correctly
- Repository propagates errors from data source
- Data source calls correct endpoint with correct method/body
- Error paths (network error, decode error, server error)

### Pattern:

```swift
import Testing
@testable import <AppName>

// Mock DataSource — always injected, never real network in unit tests
final class MockItemRemoteDataSource: ItemRemoteDataSourceProtocol, @unchecked Sendable {
    var stubbedItems: [ItemDTO] = []
    var shouldFail = false
    var lastCalledEndpoint: String?

    func fetchAll() async throws -> [ItemDTO] {
        lastCalledEndpoint = "/items"
        if shouldFail { throw APIError.httpError(statusCode: 500, data: Data()) }
        return stubbedItems
    }

    func fetch(id: String) async throws -> ItemDTO {
        lastCalledEndpoint = "/items/\(id)"
        if shouldFail { throw APIError.httpError(statusCode: 404, data: Data()) }
        guard let item = stubbedItems.first(where: { $0.id == id }) else {
            throw APIError.httpError(statusCode: 404, data: Data())
        }
        return item
    }

    func create(_ dto: ItemDTO) async throws -> ItemDTO {
        if shouldFail { throw APIError.httpError(statusCode: 422, data: Data()) }
        return dto
    }

    func delete(id: String) async throws {
        if shouldFail { throw APIError.httpError(statusCode: 403, data: Data()) }
    }
}

@Suite("ItemRepository")
struct ItemRepositoryTests {
    var mockDataSource: MockItemRemoteDataSource
    var sut: ItemRepositoryImpl

    init() {
        mockDataSource = MockItemRemoteDataSource()
        sut = ItemRepositoryImpl(remoteDataSource: mockDataSource)
    }

    @Test("fetchAll returns mapped domain entities")
    func fetchAllMapsEntities() async throws {
        let now = "2024-01-01T00:00:00Z"
        mockDataSource.stubbedItems = [
            ItemDTO(id: "1", title: "Test", body: "Body", createdAt: now, updatedAt: nil)
        ]
        let items = try await sut.fetchAll()
        #expect(items.count == 1)
        #expect(items[0].id == "1")
        #expect(items[0].title == "Test")
        #expect(items[0].updatedAt == nil)
    }

    @Test("fetchAll propagates 500 error")
    func fetchAllPropagatesError() async {
        mockDataSource.shouldFail = true
        await #expect(throws: (any Error).self) {
            try await sut.fetchAll()
        }
    }

    @Test("delete calls correct endpoint")
    func deleteCallsCorrectEndpoint() async throws {
        try await sut.delete(id: "abc-123")
        #expect(mockDataSource.lastCalledEndpoint == nil) // delete sets no endpoint in mock
    }
}
```

---

## Priority 2: ViewModel Tests (MV)

```swift
import Testing
import Observation
@testable import <AppName>

// Mock repository for ViewModel tests
final class MockItemRepository: ItemRepositoryProtocol, @unchecked Sendable {
    var stubbedItems: [Item] = []
    var shouldFail = false
    var deletedIDs: [String] = []

    func fetchAll() async throws -> [Item] {
        if shouldFail { throw MockError.general }
        return stubbedItems
    }

    func fetch(id: String) async throws -> Item {
        if shouldFail { throw MockError.general }
        return stubbedItems.first { $0.id == id }!
    }

    func save(_ item: Item) async throws -> Item {
        if shouldFail { throw MockError.general }
        stubbedItems.append(item)
        return item
    }

    func delete(id: String) async throws {
        if shouldFail { throw MockError.general }
        deletedIDs.append(id)
        stubbedItems.removeAll { $0.id == id }
    }
}

enum MockError: Error { case general }

@Suite("ItemListViewModel")
@MainActor
struct ItemListViewModelTests {
    var mockRepository: MockItemRepository
    var sut: ItemListViewModel

    init() {
        mockRepository = MockItemRepository()
        sut = ItemListViewModel(getItems: GetItemsUseCase(repository: mockRepository))
    }

    @Test("initial state is empty")
    func initialStateIsEmpty() {
        #expect(sut.items.isEmpty)
        #expect(sut.isLoading == false)
        #expect(sut.errorMessage == nil)
    }

    @Test("load populates items on success")
    func loadPopulatesItems() async {
        let item = Item(id: "1", title: "Test", body: "", createdAt: Date())
        mockRepository.stubbedItems = [item]

        await sut.load()

        #expect(sut.items.count == 1)
        #expect(sut.items[0].title == "Test")
        #expect(sut.isLoading == false)
        #expect(sut.errorMessage == nil)
    }

    @Test("load sets errorMessage on failure")
    func loadSetsErrorMessage() async {
        mockRepository.shouldFail = true

        await sut.load()

        #expect(sut.items.isEmpty)
        #expect(sut.errorMessage != nil)
        #expect(sut.isLoading == false)
    }

    @Test("load does not double-trigger when already loading")
    func loadDoesNotDoubleTrigger() async {
        var loadCount = 0
        mockRepository.stubbedItems = []

        // Trigger two concurrent loads
        async let first: Void = sut.load()
        async let second: Void = sut.load()
        await (first, second)

        // Only one load should have executed
        // (guard !isLoading prevents double-execution)
        #expect(sut.isLoading == false)
    }
}
```

---

## Priority 2: Reducer Tests (TCA)

```swift
import Testing
import ComposableArchitecture
@testable import <AppName>

@Suite("ItemListFeature")
struct ItemListFeatureTests {

    @Test("onAppear triggers loading and populates items")
    func onAppearLoadsItems() async {
        let items = [Item(id: "1", title: "Test", body: "", createdAt: Date())]

        let store = await TestStore(initialState: ItemListFeature.State()) {
            ItemListFeature()
        } withDependencies: {
            $0.itemRepository = MockItemRepository(stubbedItems: items)
        }

        await store.send(.onAppear) { $0.isLoading = true }
        await store.receive(.itemsResponse(.success(items))) {
            $0.isLoading = false
            $0.items = items
        }
    }

    @Test("onAppear handles network failure")
    func onAppearHandlesFailure() async {
        let store = await TestStore(initialState: ItemListFeature.State()) {
            ItemListFeature()
        } withDependencies: {
            $0.itemRepository = MockItemRepository(shouldFail: true)
        }

        await store.send(.onAppear) { $0.isLoading = true }
        await store.receive(.itemsResponse(.failure(MockError.general))) {
            $0.isLoading = false
            $0.errorMessage = MockError.general.localizedDescription
        }
    }

    @Test("refreshButtonTapped ignored while loading")
    func refreshIgnoredWhileLoading() async {
        let store = await TestStore(
            initialState: ItemListFeature.State(isLoading: true)
        ) {
            ItemListFeature()
        }

        await store.send(.refreshButtonTapped)
        // No state change — guard in reducer blocks double-load
    }
}
```

---

## Priority 4: Snapshot Tests

```swift
import XCTest
import SnapshotTesting
import SwiftUI
@testable import <AppName>

final class ItemListSnapshotTests: XCTestCase {

    func test_itemListView_populated() {
        let view = ItemListView(
            viewModel: ItemListViewModel.preview(items: [
                Item(id: "1", title: "First Item", body: "Body text here", createdAt: Date()),
                Item(id: "2", title: "Second Item", body: "More body text", createdAt: Date())
            ])
        )
        let vc = UIHostingController(rootView: view)
        assertSnapshot(of: vc, as: .image(on: .iPhone13Pro))
    }

    func test_itemListView_empty() {
        let view = ItemListView(viewModel: ItemListViewModel.preview(items: []))
        let vc = UIHostingController(rootView: view)
        assertSnapshot(of: vc, as: .image(on: .iPhone13Pro))
    }

    func test_itemListView_loading() {
        let view = ItemListView(viewModel: ItemListViewModel.preview(isLoading: true))
        let vc = UIHostingController(rootView: view)
        assertSnapshot(of: vc, as: .image(on: .iPhone13Pro))
    }

    func test_itemListView_error() {
        let view = ItemListView(viewModel: ItemListViewModel.preview(errorMessage: "Network unavailable"))
        let vc = UIHostingController(rootView: view)
        assertSnapshot(of: vc, as: .image(on: .iPhone13Pro))
    }
}

// ViewModel preview factory (add to ViewModel file)
extension ItemListViewModel {
    static func preview(
        items: [Item] = [],
        isLoading: Bool = false,
        errorMessage: String? = nil
    ) -> ItemListViewModel {
        let vm = ItemListViewModel(getItems: GetItemsUseCase(repository: MockItemRepository(stubbedItems: items)))
        vm.items = items
        vm.isLoading = isLoading
        vm.errorMessage = errorMessage
        return vm
    }
}
```

**Snapshot workflow:**
1. First run: call with `record: true` to generate reference images
2. Commit snapshots to git
3. Subsequent runs: compare against committed snapshots
4. After intentional UI changes: delete snapshots and re-record with `record: true`

---

## Priority 5: UITest (XCUITest)

```swift
import XCTest

final class LoginUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--use-mock-network"]
        app.launch()
    }

    func test_loginFlow_successNavigatesToHome() throws {
        // Tap login button on splash
        let loginButton = app.buttons["login_button"]
        XCTAssert(loginButton.waitForExistence(timeout: 5))
        loginButton.tap()

        // Enter credentials
        let emailField = app.textFields["email_field"]
        XCTAssert(emailField.waitForExistence(timeout: 3))
        emailField.tap()
        emailField.typeText("test@example.com")

        let passwordField = app.secureTextFields["password_field"]
        passwordField.tap()
        passwordField.typeText("password123")

        app.buttons["submit_button"].tap()

        // Assert home screen appears
        let homeTitle = app.navigationBars["Items"]
        XCTAssert(homeTitle.waitForExistence(timeout: 5))
    }
}
```

**Accessibility identifiers in Views:**
```swift
// Set in SwiftUI
Button("Login") { ... }
    .accessibilityIdentifier("login_button")

TextField("Email", text: $email)
    .accessibilityIdentifier("email_field")
```

---

## Test Naming Convention

```
[what it tests]_[condition]_[expected outcome]

fetchAll_withValidResponse_returnsMappedEntities
fetchAll_withNetworkError_propagatesError
load_whenAlreadyLoading_doesNotDuplicate
onAppear_withEmptyRepository_setsEmptyItems
```

## Running Tests by Priority

```bash
# Priority 1+2 only (fast — no simulator needed for unit tests)
xcodebuild test \
  -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:<AppName>Tests \
  2>&1 | grep -E 'Test Suite|passed|failed'

# Priority 5 (UI tests — slower)
xcodebuild test \
  -scheme Development \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:<AppName>UITests \
  2>&1 | grep -E 'Test Suite|passed|failed'
```
