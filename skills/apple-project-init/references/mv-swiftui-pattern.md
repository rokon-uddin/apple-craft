# MV + SwiftUI Pattern Reference

Architecture: Model-View with `@Observable` ViewModels
Navigation: Navigator (hmlongco/Navigator)
DI: SwiftEnvironment `@Entry` macro
Minimum iOS: 17.0 (required for @Observable)

---

## Domain Layer

```swift
// Features/Items/Domain/Entities/Item.swift
import Foundation

struct Item: Identifiable, Sendable, Equatable, Hashable {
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

    init(repository: any ItemRepositoryProtocol) {
        self.repository = repository
    }

    func execute() async throws -> [Item] {
        try await repository.fetchAll()
    }
}

// Features/Items/Domain/UseCases/CreateItemUseCase.swift
struct CreateItemUseCase: Sendable {
    private let repository: any ItemRepositoryProtocol

    init(repository: any ItemRepositoryProtocol) {
        self.repository = repository
    }

    func execute(title: String, body: String) async throws -> Item {
        let item = Item(id: UUID().uuidString, title: title, body: body, createdAt: Date())
        return try await repository.save(item)
    }
}
```

---

## Data Layer

```swift
// Features/Items/Data/DTOs/ItemDTO.swift
import Foundation

struct ItemDTO: Codable, Sendable {
    let id: String
    let title: String
    let body: String
    let createdAt: String
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, title, body
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    func toDomain() -> Item {
        Item(
            id: id,
            title: title,
            body: body,
            createdAt: ISO8601DateFormatter().date(from: createdAt) ?? Date(),
            updatedAt: updatedAt.flatMap { ISO8601DateFormatter().date(from: $0) }
        )
    }
}

// Features/Items/Data/DataSources/ItemRemoteDataSource.swift
import Foundation

protocol ItemRemoteDataSourceProtocol: Sendable {
    func fetchAll() async throws -> [ItemDTO]
    func fetch(id: String) async throws -> ItemDTO
    func create(_ dto: ItemDTO) async throws -> ItemDTO
    func delete(id: String) async throws
}

final class ItemRemoteDataSource: ItemRemoteDataSourceProtocol {
    private let networkClient: NetworkClient

    init(networkClient: NetworkClient) {
        self.networkClient = networkClient
    }

    func fetchAll() async throws -> [ItemDTO] {
        var request = URLRequest(url: AppConfig.apiBaseURL.appending(path: "/items"))
        request.httpMethod = "GET"
        let data = try await networkClient.request(request)
        return try JSONDecoder().decode([ItemDTO].self, from: data)
    }

    func fetch(id: String) async throws -> ItemDTO {
        var request = URLRequest(url: AppConfig.apiBaseURL.appending(path: "/items/\(id)"))
        request.httpMethod = "GET"
        let data = try await networkClient.request(request)
        return try JSONDecoder().decode(ItemDTO.self, from: data)
    }

    func create(_ dto: ItemDTO) async throws -> ItemDTO {
        var request = URLRequest(url: AppConfig.apiBaseURL.appending(path: "/items"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(dto)
        let data = try await networkClient.request(request)
        return try JSONDecoder().decode(ItemDTO.self, from: data)
    }

    func delete(id: String) async throws {
        var request = URLRequest(url: AppConfig.apiBaseURL.appending(path: "/items/\(id)"))
        request.httpMethod = "DELETE"
        _ = try await networkClient.request(request)
    }
}

// Features/Items/Data/Repositories/ItemRepositoryImpl.swift
final class ItemRepositoryImpl: ItemRepositoryProtocol {
    private let remoteDataSource: any ItemRemoteDataSourceProtocol

    init(remoteDataSource: any ItemRemoteDataSourceProtocol) {
        self.remoteDataSource = remoteDataSource
    }

    func fetchAll() async throws -> [Item] {
        try await remoteDataSource.fetchAll().map { $0.toDomain() }
    }

    func fetch(id: String) async throws -> Item {
        try await remoteDataSource.fetch(id: id).toDomain()
    }

    func save(_ item: Item) async throws -> Item {
        let dto = ItemDTO(id: item.id, title: item.title, body: item.body,
                          createdAt: ISO8601DateFormatter().string(from: item.createdAt),
                          updatedAt: item.updatedAt.map { ISO8601DateFormatter().string(from: $0) })
        return try await remoteDataSource.create(dto).toDomain()
    }

    func delete(id: String) async throws {
        try await remoteDataSource.delete(id: id)
    }
}
```

---

## DI Registration

```swift
// Core/DI/AppEnvironment.swift
import SwiftUI

extension EnvironmentValues {
    @Entry var itemRepository: any ItemRepositoryProtocol = ItemRepositoryImpl(
        remoteDataSource: ItemRemoteDataSource(networkClient: .live)
    )
}
```

---

## Presentation Layer

```swift
// Features/Items/Presentation/ViewModels/ItemListViewModel.swift
import Observation

@Observable
@MainActor
final class ItemListViewModel {
    var items: [Item] = []
    var isLoading = false
    var errorMessage: String?

    private let getItems: GetItemsUseCase

    init(getItems: GetItemsUseCase) {
        self.getItems = getItems
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            items = try await getItems.execute()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// Features/Items/Presentation/Views/ItemListView.swift
import SwiftUI
import Navigator

struct ItemListView: View {
    @Environment(\.itemRepository) private var repository
    @State private var viewModel: ItemListViewModel

    init(repository: any ItemRepositoryProtocol) {
        _viewModel = State(initialValue: ItemListViewModel(
            getItems: GetItemsUseCase(repository: repository)
        ))
    }

    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                } else if let error = viewModel.errorMessage {
                    ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
                } else if viewModel.items.isEmpty {
                    ContentUnavailableView("No Items", systemImage: "tray")
                } else {
                    List(viewModel.items) { item in
                        NavigationLink(value: item) {
                            ItemRowView(item: item)
                        }
                    }
                }
            }
            .navigationTitle("Items")
        }
        .task { await viewModel.load() }
    }
}

// Features/Items/Presentation/Components/ItemRowView.swift
import SwiftUI

struct ItemRowView: View {
    let item: Item

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.title)
                .font(.headline)
            Text(item.body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
    }
}
```

---

## Tests (Swift Testing)

```swift
// <AppName>Tests/Features/Items/Data/ItemRepositoryTests.swift
import Testing
@testable import <AppName>

@Suite("ItemRepository Tests")
struct ItemRepositoryTests {
    var mockDataSource: MockItemRemoteDataSource!
    var sut: ItemRepositoryImpl!

    init() {
        mockDataSource = MockItemRemoteDataSource()
        sut = ItemRepositoryImpl(remoteDataSource: mockDataSource)
    }

    @Test("fetchAll maps DTOs to domain entities")
    func fetchAllMapsEntities() async throws {
        mockDataSource.stubbedItems = [
            ItemDTO(id: "1", title: "Test", body: "Body",
                    createdAt: "2024-01-01T00:00:00Z", updatedAt: nil)
        ]
        let items = try await sut.fetchAll()
        #expect(items.count == 1)
        #expect(items[0].title == "Test")
        #expect(items[0].id == "1")
    }

    @Test("fetchAll propagates error from data source")
    func fetchAllPropagatesError() async {
        mockDataSource.shouldFail = true
        await #expect(throws: (any Error).self) {
            try await sut.fetchAll()
        }
    }
}

// <AppName>Tests/Features/Items/Presentation/ItemListViewModelTests.swift
import Testing
import Observation
@testable import <AppName>

@Suite("ItemListViewModel Tests")
@MainActor
struct ItemListViewModelTests {
    var mockRepository: MockItemRepository!
    var sut: ItemListViewModel!

    init() {
        mockRepository = MockItemRepository()
        sut = ItemListViewModel(getItems: GetItemsUseCase(repository: mockRepository))
    }

    @Test("load sets isLoading during fetch")
    func loadSetsIsLoading() async {
        mockRepository.delay = 0.1
        async let loadTask: Void = sut.load()
        try? await Task.sleep(nanoseconds: 50_000_000)
        #expect(sut.isLoading == true)
        await loadTask
        #expect(sut.isLoading == false)
    }

    @Test("load populates items on success")
    func loadPopulatesItems() async throws {
        mockRepository.stubbedItems = [Item(id: "1", title: "Test", body: "", createdAt: Date())]
        await sut.load()
        #expect(sut.items.count == 1)
        #expect(sut.errorMessage == nil)
    }

    @Test("load sets errorMessage on failure")
    func loadSetsErrorMessage() async {
        mockRepository.shouldFail = true
        await sut.load()
        #expect(sut.items.isEmpty)
        #expect(sut.errorMessage != nil)
    }
}
```
