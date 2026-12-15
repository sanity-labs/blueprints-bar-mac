import SwiftUI

struct ScopePickerView: View {
    @Environment(AppState.self) private var appState
    @State private var filter = ""

    private struct Scopes {
        let organizations: [Organization]
        let projects: [String: [Project]]
    }

    var body: some View {
        if appState.client.hasToken {
            Loader(label: "Loading organizations…", load: loadScopes) { scopes in
                VStack(spacing: 0) {
                    FilterField(prompt: "Filter organizations and projects…", text: $filter)
                    Divider()
                    list(scopes)
                }
            }
            .id(appState.environment)
        } else {
            ContentUnavailableView {
                Label("Not Logged In", systemImage: "person.crop.circle.badge.questionmark")
            } description: {
                Text("Run `sanity login` to sign in to \(appState.environment.label).")
            }
        }
    }

    private func list(_ scopes: Scopes) -> some View {
        List {
            ForEach(scopes.organizations) { org in
                let orgMatches = matches(org.name)
                let projects = (scopes.projects[org.id] ?? []).filter { orgMatches || matches($0.displayName) }
                if orgMatches || !projects.isEmpty {
                    Section {
                        ChevronButton {
                            appState.selectScope(.organization(org))
                        } label: {
                            Image(systemName: "building.2")
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(org.name)
                                Caption(id: org.id, parts: [projectCount(scopes.projects[org.id]?.count ?? 0)])
                            }
                            Spacer()
                        }
                        ForEach(projects) { project in
                            ChevronButton {
                                appState.selectScope(.project(project))
                            } label: {
                                Image(systemName: "folder")
                                    .foregroundStyle(.secondary)
                                Text(project.displayName)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.leading, 20)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
    }

    private func matches(_ text: String) -> Bool {
        filter.isEmpty || text.localizedCaseInsensitiveContains(filter)
    }

    private func projectCount(_ count: Int) -> String {
        "\(count) project\(count == 1 ? "" : "s")"
    }

    private func loadScopes() async throws -> Scopes {
        async let organizations = appState.client.listOrganizations()
        async let projects = appState.client.listProjects()
        return Scopes(
            organizations: try await organizations.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending },
            projects: Dictionary(grouping: try await projects.sorted {
                $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
            }, by: \.organizationId)
        )
    }
}
