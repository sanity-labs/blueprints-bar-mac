import SwiftUI

struct StackDetailView: View {
    @Environment(AppState.self) private var appState
    let stack: Stack

    @State private var fullStack: Stack?
    @State private var tab = Tab.resources

    private enum Tab: String, CaseIterable {
        case resources = "Resources"
        case operations = "Operations"
        case logs = "Logs"
    }

    private var current: Stack { fullStack ?? stack }

    var body: some View {
        VStack(spacing: 0) {
            header
            Picker("Tab", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
            Divider()

            switch tab {
            case .resources: resources
            case .operations: operations
            case .logs: logs
            }
        }
        .task { fullStack = try? await appState.client.getStack(stack.id) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Stack: \(current.name)")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                Caption(id: current.id, parts: [current.resourceSummary])
                if let operation = current.recentOperation {
                    StatusIndicator(status: operation.status)
                    Caption(id: operation.id, parts: [operation.kind?.label, operation.createdAt.dateTime, operation.duration])
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var resources: some View {
        Loader(label: "Loading resources…") {
            try await appState.client.listResources(stackID: stack.id)
        } content: { resources in
            if resources.isEmpty {
                ContentUnavailableView("No Resources", systemImage: "cube.transparent")
            } else {
                List(resources) { resource in
                    ChevronButton {
                        appState.path.append(.resource(resource))
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(resource.name)
                            Caption(id: resource.id, parts: [resource.shortType])
                        }
                        Spacer()
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    private var operations: some View {
        Loader(label: "Loading operations…") {
            try await appState.client.listOperations(stackID: stack.id)
        } content: { operations in
            if operations.isEmpty {
                ContentUnavailableView("No Operations", systemImage: "gearshape")
            } else {
                List(operations) { OperationRow(operation: $0) }
                    .listStyle(.plain)
            }
        }
    }

    private var logs: some View {
        Loader(label: "Loading logs…") {
            try await appState.client.listLogs(stackID: stack.id)
        } content: { logs in
            if logs.isEmpty {
                ContentUnavailableView("No Logs", systemImage: "text.alignleft")
            } else {
                List(logs) { LogRowView(log: $0) }
                    .listStyle(.plain)
            }
        }
    }
}
