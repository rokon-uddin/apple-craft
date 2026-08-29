# MV + UIKit Pattern Reference

Architecture: Model-View with `@Observable` ViewModels
Navigation: Coordinator pattern (custom)
DI: Protocol-based constructor injection
Observation: `@Observable` + manual observation via `withObservationTracking`
Minimum iOS: 17.0 (required for @Observable in UIKit contexts)

---

## Coordinator (Navigation)

```swift
// App/Coordinator/AppCoordinator.swift
import UIKit

@MainActor
protocol Coordinator: AnyObject {
    var navigationController: UINavigationController { get }
    func start()
}

@MainActor
final class AppCoordinator: Coordinator {
    let navigationController: UINavigationController
    private var childCoordinators: [any Coordinator] = []

    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }

    func start() {
        let itemsCoordinator = ItemsCoordinator(
            navigationController: navigationController,
            repository: ItemRepositoryImpl(
                remoteDataSource: ItemRemoteDataSource(networkClient: .live)
            )
        )
        childCoordinators.append(itemsCoordinator)
        itemsCoordinator.start()
    }
}

// Features/Items/Presentation/Coordinator/ItemsCoordinator.swift
@MainActor
final class ItemsCoordinator: Coordinator {
    let navigationController: UINavigationController
    private let repository: any ItemRepositoryProtocol

    init(navigationController: UINavigationController, repository: any ItemRepositoryProtocol) {
        self.navigationController = navigationController
        self.repository = repository
    }

    func start() {
        let viewModel = ItemListViewModel(getItems: GetItemsUseCase(repository: repository))
        viewModel.onItemSelected = { [weak self] item in
            self?.showDetail(for: item)
        }
        let viewController = ItemListViewController(viewModel: viewModel)
        navigationController.setViewControllers([viewController], animated: false)
    }

    private func showDetail(for item: Item) {
        let viewModel = ItemDetailViewModel(item: item, repository: repository)
        let viewController = ItemDetailViewController(viewModel: viewModel)
        navigationController.pushViewController(viewController, animated: true)
    }
}
```

---

## ViewModel (UIKit + @Observable)

```swift
// Features/Items/Presentation/ViewModels/ItemListViewModel.swift
import Observation

@Observable
@MainActor
final class ItemListViewModel {
    var items: [Item] = []
    var isLoading = false
    var errorMessage: String?

    // Routing callback — coordinator sets this
    var onItemSelected: ((Item) -> Void)?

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

    func selectItem(_ item: Item) {
        onItemSelected?(item)
    }
}
```

---

## UIViewController with @Observable Observation

```swift
// Features/Items/Presentation/Views/ItemListViewController.swift
import UIKit
import Observation

final class ItemListViewController: UIViewController {
    private let viewModel: ItemListViewModel
    private var tableView: UITableView!
    private var observationTask: Task<Void, Never>?

    init(viewModel: ItemListViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        startObserving()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Task { await viewModel.load() }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed || isMovingFromParent {
            observationTask?.cancel()
        }
    }

    // MARK: - Observation

    private func startObserving() {
        observationTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                withObservationTracking {
                    // Access every property you want to observe
                    _ = self.viewModel.items
                    _ = self.viewModel.isLoading
                    _ = self.viewModel.errorMessage
                } onChange: {
                    Task { @MainActor [weak self] in
                        self?.updateUI()
                    }
                }
                // Yield to avoid spinning
                try? await Task.sleep(nanoseconds: 16_000_000) // ~60fps
            }
        }
    }

    // MARK: - UI Setup

    private func setupUI() {
        title = "Items"
        view.backgroundColor = .systemBackground

        tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "Cell")
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func updateUI() {
        tableView.reloadData()
        // Show/hide loading indicator
        if viewModel.isLoading {
            // show spinner
        }
        // Show error if present
        if let error = viewModel.errorMessage {
            // show error banner
            print(error)
        }
    }
}

// MARK: - UITableViewDataSource

extension ItemListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "Cell", for: indexPath)
        let item = viewModel.items[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = item.title
        config.secondaryText = item.body
        cell.contentConfiguration = config
        return cell
    }
}

// MARK: - UITableViewDelegate

extension ItemListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.selectItem(viewModel.items[indexPath.row])
    }
}
```
