import SwiftUI

struct StackListView: View {
    @Environment(AppState.self) private var appState
    @State private var filter = ""

    var body: some View {
        Loader(label: "Loading stacks…", load: appState.client.listStacks) { stacks in
            if stacks.isEmpty {
                ContentUnavailableView("No Stacks", systemImage: "square.stack.3d.up.slash")
            } else {
                VStack(spacing: 0) {
                    FilterField(prompt: "Filter stacks…", text: $filter)
                    Divider()
                    List(sorted(stacks)) { stack in
                        ChevronButton {
                            appState.path.append(.stack(stack))
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(stack.name)
                                Caption(id: stack.id, parts: [
                                    stack.resourceSummary,
                                    stack.recentOperation?.createdAt.dateTime,
                                ])
                            }
                            Spacer()
                            if let operation = stack.recentOperation {
                                OperationStatusView(status: operation.status, duration: operation.duration, showsLabel: false)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
        }
    }

    private func sorted(_ stacks: [Stack]) -> [Stack] {
        stacks
            .filter {
                filter.isEmpty
                    || $0.name.localizedCaseInsensitiveContains(filter)
                    || $0.id.localizedCaseInsensitiveContains(filter)
                    || $0.blueprintId.localizedCaseInsensitiveContains(filter)
            }
            .sorted { $0.lastActivity > $1.lastActivity }
    }
}

