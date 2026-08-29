# TCA + SwiftUI Pattern Reference

Architecture: The Composable Architecture
Navigation: TCACoordinators
DI: TCA `@Dependency` / `DependencyValues`
Observation: `@ObservableState` + swift-perception (iOS 16+)
Minimum iOS: 16.0

---

## Domain Layer (same as MV — pure Swift, no TCA imports)

```swift
// Features/Items/Domain/Entities/Item.swift
import Foundation

struct Item: Identifiable, Sendable, Equatable {
    let id: String
    let title: String
    let body: String
    let createdAt: Date
    var updatedAt: Date?
}

// Features/Items/Domain/Repositories/ItemRepositoryProtocol.swift
protocol ItemRepositoryProtocol: Sendable {
    func fetchAll() async throws -> [Item]
    func fetch(id: String) async throws -> Item
    func save(_ item: Item) async throws -> Item
    func delete(id: String) async throws
}

// Features/Items/Domain/UseCases/GetItemsUseCase.swift
struct GetItemsUseCase: Sendable {
    private let repository: any ItemRepositoryProtocol
    init(repository: any ItemRepositoryProtocol) { self.repository = repository }
    func execute() async throws -> [Item] { try await repository.fetchAll() }
}
```

---

## TCA Dependency Registration

```swift
// Core/DI/Dependencies+ItemRepository.swift
import Dependencies

extension DependencyValues {
    var itemRepository: any ItemRepositoryProtocol {
        get { self[ItemRepositoryKey.self] }
        set { self[ItemRepositoryKey.self] = newValue }
    }
}

private enum ItemRepositoryKey: DependencyKey {
    static let liveValue: any ItemRepositoryProtocol = ItemRepositoryImpl(
        remoteDataSource: ItemRemoteDataSource(networkClient: .live)
    )
    static let testValue: any ItemRepositoryProtocol = MockItemRepository()
    static let previewValue: any ItemRepositoryProtocol = MockItemRepository.preview
}
```

---

## Feature Reducer

```swift
// Features/Items/Presentation/Reducers/ItemListFeature.swift
import ComposableArchitecture

@Reducer
struct ItemListFeature {

    @ObservableState
    struct State: Equatable {
        var items: [Item] = []
        var isLoading = false
        var errorMessage: String?
        var destination: Destination.State?

        @Reducer
        enum Destination {
            case detail(ItemDetailFeature)
        }
    }

    enum Action {
        case onAppear
        case refreshButtonTapped
        case itemTapped(Item)
        case itemsResponse(Result<[Item], Error>)
        case destination(PresentationAction<Destination.Action>)
    }

    @Dependency(\.itemRepository) var itemRepository

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {

            case .onAppear, .refreshButtonTapped:
                guard !state.isLoading else { return .none }
                state.isLoading = true
                state.errorMessage = nil
                return .run { send in
                    await send(.itemsResponse(
                        Result { try await itemRepository.fetchAll() }
                    ))
                }

            case .itemsResponse(.success(let items)):
                state.isLoading = false
                state.items = items
                return .none

            case .itemsResponse(.failure(let error)):
                state.isLoading = false
                state.errorMessage = error.localizedDescription
                return .none

            case .itemTapped(let item):
                state.destination = .detail(ItemDetailFeature.State(item: item))
                return .none

            case .destination:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
    }
}
```

---

## TCACoordinators Navigation

```swift
// App/AppCoordinator.swift
import SwiftUI
import ComposableArchitecture
import TCACoordinators

@Reducer
struct AppCoordinator {
    @ObservableState
    struct State: Equatable {
        var routes: [Route<Screen.State>] = [.root(.itemList(ItemListFeature.State()))]
    }

    enum Action {
        case router(IndexedRouterActionOf<Screen>)
    }

    @Reducer
    enum Screen {
        case itemList(ItemListFeature)
        case itemDetail(ItemDetailFeature)
    }

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .router(.routeAction(_, action: .itemList(.itemTapped(let item)))):
                state.routes.push(.itemDetail(ItemDetailFeature.State(item: item)))
                return .none
            case .router:
                return .none
            }
        }
        .forEachRoute(\.routes, action: \.router)
    }
}

struct AppCoordinatorView: View {
    @Bindable var store: StoreOf<AppCoordinator>

    var body: some View {
        TCARouter(store.scope(state: \.routes, action: \.router)) { screen in
            switch screen.case {
            case .itemList(let store):
                ItemListView(store: store)
            case .itemDetail(let store):
                ItemDetailView(store: store)
            }
        }
    }
}
```

---

## Feature View

```swift
// Features/Items/Presentation/Views/ItemListView.swift
import SwiftUI
import ComposableArchitecture

struct ItemListView: View {
    @Bindable var store: StoreOf<ItemListFeature>

    var body: some View {
        NavigationStack {
            Group {
                if store.isLoading {
                    ProgressView()
                } else if let error = store.errorMessage {
                    ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
                } else if store.items.isEmpty {
                    ContentUnavailableView("No Items", systemImage: "tray")
                } else {
                    List(store.items) { item in
                        Button { store.send(.itemTapped(item)) } label: {
                            ItemRowView(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                    .refreshable { store.send(.refreshButtonTapped) }
                }
            }
            .navigationTitle("Items")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { store.send(.refreshButtonTapped) } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .onAppear { store.send(.onAppear) }
    }
}
```

---

## TCA Tests (TestStore)

```swift
// <AppName>Tests/Features/Items/Presentation/ItemListFeatureTests.swift
import Testing
import ComposableArchitecture
@testable import <AppName>

@Suite("ItemListFeature Tests")
struct ItemListFeatureTests {

    @Test("onAppear loads items successfully")
    func onAppearLoadsItems() async {
        let items = [Item(id: "1", title: "Test", body: "", createdAt: Date())]

        let store = await TestStore(initialState: ItemListFeature.State()) {
            ItemListFeature()
        } withDependencies: {
            $0.itemRepository = MockItemRepository(stubbedItems: items)
        }

        await store.send(.onAppear) {
            $0.isLoading = true
        }
        await store.receive(.itemsResponse(.success(items))) {
            $0.isLoading = false
            $0.items = items
        }
    }

    @Test("onAppear handles failure")
    func onAppearHandlesFailure() async {
        let store = await TestStore(initialState: ItemListFeature.State()) {
            ItemListFeature()
        } withDependencies: {
            $0.itemRepository = MockItemRepository(shouldFail: true)
        }

        await store.send(.onAppear) {
            $0.isLoading = true
        }
        await store.receive(.itemsResponse(.failure(MockError.general))) {
            $0.isLoading = false
            $0.errorMessage = MockError.general.localizedDescription
        }
    }

    @Test("itemTapped sets destination to detail")
    func itemTappedSetsDestination() async {
        let item = Item(id: "1", title: "Test", body: "", createdAt: Date())

        let store = await TestStore(
            initialState: ItemListFeature.State(items: [item])
        ) {
            ItemListFeature()
        }

        await store.send(.itemTapped(item)) {
            $0.destination = .detail(ItemDetailFeature.State(item: item))
        }
    }
}

// Shared test helpers
enum MockError: Error { case general }

final class MockItemRepository: ItemRepositoryProtocol {
    var stubbedItems: [Item]
    var shouldFail: Bool

    init(stubbedItems: [Item] = [], shouldFail: Bool = false) {
        self.stubbedItems = stubbedItems
        self.shouldFail = shouldFail
    }

    static var preview: MockItemRepository {
        MockItemRepository(stubbedItems: [
            Item(id: "1", title: "Preview Item", body: "Preview body", createdAt: Date())
        ])
    }

    func fetchAll() async throws -> [Item] {
        if shouldFail { throw MockError.general }
        return stubbedItems
    }

    func fetch(id: String) async throws -> Item {
        if shouldFail { throw MockError.general }
        return stubbedItems.first { $0.id == id } ?? stubbedItems[0]
    }

    func save(_ item: Item) async throws -> Item {
        if shouldFail { throw MockError.general }
        return item
    }

    func delete(id: String) async throws {
        if shouldFail { throw MockError.general }
    }
}
```
