import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            Group {
                switch appState.path.last {
                case .stack(let stack): StackDetailView(stack: stack)
                case .resource(let resource): ResourceDetailView(resource: resource)
                case .operation(let operation): OperationDetailView(operation: operation)
                case nil:
                    if appState.scope == nil {
                        ScopePickerView()
                    } else {
                        StackListView()
                    }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(minWidth: 480, idealWidth: 480, minHeight: 560, idealHeight: 560)
    }

    private var header: some View {
        HStack(spacing: 8) {
            if !appState.path.isEmpty {
                backButton { appState.path.removeLast() }
            } else if appState.scope != nil {
                backButton { appState.selectScope(nil) }
            }
            breadcrumb
            Spacer()
            menu
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func backButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .keyboardShortcut("[", modifiers: .command)
        .help("Back")
    }

    private var breadcrumb: some View {
        HStack(spacing: 4) {
            Text("Blueprints")
                .fontWeight(.semibold)
            ForEach(Array(crumbs.enumerated()), id: \.offset) { _, crumb in
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.quaternary)
                Text(crumb)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .lineLimit(1)
    }

    private var crumbs: [String] {
        var crumbs = appState.scope.map { [$0.label] } ?? []
        if case .stack(let stack) = appState.path.first {
            crumbs.append(stack.name)
        }
        return crumbs
    }

    private var menu: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(appState.environment == .production ? .green : .orange)
                .frame(width: 6, height: 6)
            Menu {
                Picker("Environment", selection: Binding(
                    get: { appState.environment },
                    set: { appState.switchEnvironment($0) }
                )) {
                    ForEach(APIEnvironment.available, id: \.self) { environment in
                        Text(environment.label).tag(environment)
                    }
                }
                .pickerStyle(.inline)
                Divider()
                Button("Open in Window") {
                    openWindow(id: "detached")
                    NSApplication.shared.activate()
                }
                Divider()
                Button("Quit BlueprintsBar") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            } label: {
                Text(appState.environment.label)
                    .font(.caption)
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
            .fixedSize()
        }
    }
}
