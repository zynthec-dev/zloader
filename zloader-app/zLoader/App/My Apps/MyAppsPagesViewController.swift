import UIKit

#if !os(tvOS)

/// The existing installed-app controller remains intact. Container apps live on
/// the adjacent page and keep LiveContainer's own management/navigation flows.
final class MyAppsPagesViewController: UIViewController, UIPageViewControllerDataSource, UIPageViewControllerDelegate, UISearchResultsUpdating, UISearchControllerDelegate {
    let installed: MyAppsViewController
    private lazy var containers = ZLoaderContainerAppsController(.altBackground)
    private let containerSearch = UISearchController(searchResultsController: nil)
    private let pager = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
    private let selection = UISegmentedControl(items: ["", ""])
    private let pageMenu = UIButton(type: .system)

    init(installed: MyAppsViewController) {
        self.installed = installed
        super.init(nibName: nil, bundle: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(chooseIPA), name: .init("ZLoaderChooseIPA"), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(containerAction(_:)), name: .init("ZLoaderContainerAction"), object: nil)
    }
    required init?(coder: NSCoder) { fatalError("Use init(installed:)") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Apps"
        view.backgroundColor = .altBackground
        definesPresentationContext = true
        containerSearch.obscuresBackgroundDuringPresentation = false
        containerSearch.searchResultsUpdater = self
        containerSearch.delegate = self
        containerSearch.searchBar.placeholder = "Container suchen"
        installed.importHost = self
        installed.loadViewIfNeeded()
        navigationItem.leftBarButtonItems = installed.navigationItem.leftBarButtonItems
        navigationItem.leftBarButtonItems?.first?.target = self
        navigationItem.leftBarButtonItems?.first?.action = #selector(chooseIPA)
        updateToolbar()
        updatePageLabels()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (controller: MyAppsPagesViewController, _: UITraitCollection) in controller.updatePageLabels() }
        selection.selectedSegmentIndex = 0
        selection.accessibilityIdentifier = "my-apps-pages"
        selection.addTarget(self, action: #selector(changePage), for: .valueChanged)
        selection.translatesAutoresizingMaskIntoConstraints = false
        let pageChoices = UIStackView(arrangedSubviews: [selection, pageMenu])
        pageChoices.axis = .vertical
        pageChoices.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pageChoices)
        addChild(pager)
        pager.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pager.view)
        pager.didMove(toParent: self)
        pager.dataSource = self
        pager.delegate = self
        pager.setViewControllers([installed], direction: .forward, animated: false)
        NSLayoutConstraint.activate([
            pageChoices.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            pageChoices.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            pageChoices.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            pager.view.topAnchor.constraint(equalTo: pageChoices.bottomAnchor, constant: 8),
            pager.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pager.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pager.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func updatePageLabels() {
        let entries = [("On This Device", "a.square"), ("App Containers", "shippingbox")]
        let accessibilitySize = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        selection.isHidden = accessibilitySize
        pageMenu.isHidden = !accessibilitySize
        pageMenu.accessibilityIdentifier = "my-apps-page-menu"
        let active = max(0, selection.selectedSegmentIndex)
        var menuStyle = UIButton.Configuration.tinted()
        menuStyle.title = String(localized: String.LocalizationValue(entries[active].0), table: "SettingsLayout")
        menuStyle.image = UIImage(systemName: entries[active].1)
        menuStyle.buttonSize = .large
        pageMenu.configuration = menuStyle
        pageMenu.showsMenuAsPrimaryAction = true
        pageMenu.menu = UIMenu(children: entries.enumerated().map { index, entry in
            UIAction(title: String(localized: String.LocalizationValue(entry.0), table: "SettingsLayout"), image: UIImage(systemName: entry.1), state: active == index ? .on : .off) { [weak self] _ in
                if index == 0 { self?.showInstalled() } else { self?.showContainers() }
            }
        })
        for (index, entry) in entries.enumerated() {
            let title = String(localized: String.LocalizationValue(entry.0), table: "SettingsLayout")
            let font = UIFont.preferredFont(forTextStyle: .subheadline)
            let symbol = UIImage(systemName: entry.1, withConfiguration: UIImage.SymbolConfiguration(font: font))!
            let text = NSAttributedString(string: title, attributes: [.font: font, .foregroundColor: UIColor.label])
            let size = CGSize(width: symbol.size.width + font.pointSize / 2 + text.size().width,
                              height: max(symbol.size.height, text.size().height))
            let image = UIGraphicsImageRenderer(size: size).image { _ in
                symbol.draw(at: CGPoint(x: 0, y: (size.height - symbol.size.height) / 2))
                text.draw(at: CGPoint(x: symbol.size.width + font.pointSize / 2, y: (size.height - text.size().height) / 2))
            }.withRenderingMode(.alwaysTemplate)
            image.accessibilityLabel = title
            selection.setImage(image, forSegmentAt: index)
        }
    }

    @objc private func chooseIPA() {
        installed.presentInstallationPicker()
    }

    func showInstalled() {
        loadViewIfNeeded()
        selection.selectedSegmentIndex = 0
        updateToolbar()
        pager.setViewControllers([installed], direction: .reverse, animated: false)
    }

    func showContainers() {
        loadViewIfNeeded()
        selection.selectedSegmentIndex = 1
        updateToolbar()
        pager.setViewControllers([containers], direction: .forward, animated: false)
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateToolbar()
    }

    private func updateToolbar() {
        updatePageLabels()
        let settings = (tabBarController as? TabBarController).map { $0.makeSettingsButton() }
        let settingsItems = [settings].compactMap { $0 }
        let add = navigationItem.leftBarButtonItems?.first
        if selection.selectedSegmentIndex == 1 {
            navigationItem.leftBarButtonItems = [add].compactMap { $0 }
            navigationItem.rightBarButtonItems = settingsItems + ZLoaderContainerToolbarItems()
        } else {
            containerSearch.isActive = false
            navigationItem.searchController = nil
            navigationItem.leftBarButtonItems = [add].compactMap { $0 }
            navigationItem.rightBarButtonItems = settingsItems + (installed.navigationItem.rightBarButtonItems ?? [])
        }
    }

    @objc private func containerAction(_ notification: Notification) {
        guard notification.object as? String == "search-open", selection.selectedSegmentIndex == 1 else { return }
        navigationItem.searchController = containerSearch
        navigationItem.hidesSearchBarWhenScrolling = false
        containerSearch.isActive = true
        containerSearch.searchBar.becomeFirstResponder()
    }

    func didDismissSearchController(_ searchController: UISearchController) {
        searchController.searchBar.text = ""
        updateSearchResults(for: searchController)
        navigationItem.searchController = nil
    }

    func updateSearchResults(for searchController: UISearchController) {
        NotificationCenter.default.post(name: .init("ZLoaderContainerAction"), object: "search",
            userInfo: ["query": searchController.searchBar.text ?? ""])
    }

    @objc private func changePage() {
        updateToolbar()
        pager.setViewControllers([selection.selectedSegmentIndex == 0 ? installed : containers],
            direction: selection.selectedSegmentIndex == 0 ? .reverse : .forward, animated: true)
    }
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerBefore controller: UIViewController) -> UIViewController? {
        controller === installed ? nil : installed
    }
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerAfter controller: UIViewController) -> UIViewController? {
        controller === installed ? containers : nil
    }
    func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool,
                            previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        if completed {
            selection.selectedSegmentIndex = pageViewController.viewControllers?.first === installed ? 0 : 1
            updateToolbar()
        }
    }
}
#endif
