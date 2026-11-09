import SwiftUI
import Observation
import UIKit

@Observable
final class CreditsSearchQuery {
    var text = ""
}

final class CreditsSearchController: UISearchController, UISearchResultsUpdating {
    let query = CreditsSearchQuery()

    init() {
        super.init(searchResultsController: nil)
        searchResultsUpdater = self
        obscuresBackgroundDuringPresentation = false
        searchBar.placeholder = NSLocalizedString("Search", comment: "")
        searchBar.accessibilityIdentifier = "credits-search"
    }

    required init?(coder: NSCoder) { super.init(coder: coder) }

    func updateSearchResults(for searchController: UISearchController) {
        query.text = searchController.searchBar.text ?? ""
    }
}


struct OpenSourceComponent: Decodable, Identifiable {
    struct Notice: Decodable {
        let title: String
        let text: String
    }
    let id: String
    let name: String
    let group: String
    let repository: String
    let revision: String
    let license: String
    let authors: String
    let notices: [Notice]

    private struct Catalog: Decodable { let entries: [OpenSourceComponent] }
    static let all: [OpenSourceComponent] = {
        guard let url = Bundle.main.url(forResource: "OpenSourceCredits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(Catalog.self, from: data) else { return [] }
        return catalog.entries
    }()
}

struct OpenSourceCreditsView: View {
    let query: CreditsSearchQuery

    private var matches: [OpenSourceComponent] {
        OpenSourceComponent.all.filter {
            query.text.isEmpty || "\($0.name) \(NSLocalizedString($0.name, comment: "")) \($0.authors) \($0.license) \(NSLocalizedString($0.license, comment: ""))".localizedCaseInsensitiveContains(query.text)
        }
    }

    var body: some View {
        List {
            if query.text.isEmpty {
                Section {
                    NavigationLink {
                        ZLoaderAboutView()
                    } label: {
                        SettingsEntryLabel(title: "About zynthec-dev")
                    }
                    Link(destination: ZLoaderBrand.repositoryURL) {
                        SettingsEntryLabel(title: "Main Repository")
                    }
                    Link(destination: URL(string: "https://github.com/zynthec-dev/zloader-altsource/releases")!) {
                        SettingsEntryLabel(title: "Corresponding Source")
                    }
                }
            }
            ForEach(["Projects", "Libraries", "Rust Libraries"], id: \.self) { group in
                let components = matches.filter { $0.group == group }
                if !components.isEmpty {
                    Section {
                        ForEach(components) { component in
                            NavigationLink {
                                OpenSourceComponentView(component: component)
                            } label: {
                                Label {
                                    VStack(alignment: .leading) {
                                        Text(LocalizedStringKey(component.name))
                                        Text(LocalizedStringKey(component.license)).font(.caption).foregroundStyle(.secondary)
                                    }
                                } icon: {
                                    Image(systemName: "doc.text").foregroundStyle(Color(uiColor: .altPrimary))
                                }
                            }
                            .accessibilityIdentifier("credits-component-\(component.id)")
                        }
                    } header: {
                        Text(String(localized: String.LocalizationValue(group), table: "SettingsLayout"))
                    }
                }
            }
        }
        .navigationTitle("Credits")
        .accessibilityIdentifier("settings-credits-list")
        .zLoaderSettingsPage()
    }
}

private struct OpenSourceComponentView: View {
    let component: OpenSourceComponent

    var body: some View {
        List {
            Section {
                if !component.authors.isEmpty { Text(component.authors) }
                Text(LocalizedStringKey(component.license))
                Text(component.revision).font(.footnote).foregroundStyle(.secondary)
                if let url = URL(string: component.repository), ["https", "http"].contains(url.scheme ?? "") {
                    Link(destination: url) { SettingsEntryLabel(title: "Original Project") }
                }
            }
            ForEach(Array(component.notices.enumerated()), id: \.offset) { _, notice in
                Section {
                    Text(verbatim: notice.text).textSelection(.enabled)
                } header: {
                    Text(verbatim: notice.title)
                }
            }
        }
        .navigationTitle(component.name)
        .accessibilityIdentifier("credits-component-detail")
        .zLoaderSettingsPage()
    }
}
