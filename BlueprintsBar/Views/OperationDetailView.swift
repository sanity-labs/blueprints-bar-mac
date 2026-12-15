import SwiftUI

struct OperationDetailView: View {
    @Environment(AppState.self) private var appState
    let operation: Operation

    @State private var fullOperation: Operation?
    @State private var logs: Result<[LogEntry], any Error>?

    private var current: Operation { fullOperation ?? operation }

    var body: some View {
        List {
            Section {
                header
                MetadataGrid(rows: metadata)
                messages
            }
            .listRowSeparator(.hidden)

            Section {
                logRows
            } header: {
                SectionHeader("Logs")
            }
        }
        .listStyle(.plain)
        .task { await load() }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("Operation: \(current.id)")
                .font(.system(.callout, design: .monospaced))
                .textSelection(.enabled)
            OperationStatusView(status: current.status)
        }
    }

    private var metadata: [(String, String?)] {
        let actor = current.actor
        return [
            ("Kind", current.kind.label),
            ("Created", current.createdAt.dateTimeSeconds),
            ("Completed", current.completedAt?.dateTimeSeconds),
            ("Duration", current.duration),
            ("Blueprint ID", current.blueprintId),
            ("User", actor?.userId),
            ("Project user", actor?.projectUserId),
            ("Token type", actor?.tokenType),
            ("Token scope", actor?.tokenScope.map { "\($0.type) \($0.id)" }),
            ("Permission", actor?.permission),
        ]
    }

    @ViewBuilder
    private var messages: some View {
        if let message = current.userMessage?.trimmingCharacters(in: .whitespacesAndNewlines), !message.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                SectionHeader("Message")
                Text(message)
                    .font(.callout)
                    .textSelection(.enabled)
            }
        }
        if let message = current.systemMessage?.trimmingCharacters(in: .whitespacesAndNewlines), !message.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                SectionHeader("System Message")
                CodeBlock(text: message)
            }
        }
    }

    @ViewBuilder
    private var logRows: some View {
        switch logs {
        case nil:
            ProgressView()
                .frame(maxWidth: .infinity)
        case .failure(let error):
            Text(error.localizedDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        case .success(let logs) where logs.isEmpty:
            Text("No logs were recorded for this operation.")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .success(let logs):
            ForEach(logs) { LogRowView(log: $0) }
        }
    }

    private func load() async {
        async let refreshed = try? appState.client.getOperation(stackID: operation.stackId, operationID: operation.id)
        do {
            logs = .success(try await appState.client.listLogs(operationID: operation.id))
        } catch {
            if !Task.isCancelled { logs = .failure(error) }
        }
        if let refreshed = await refreshed {
            fullOperation = refreshed
        }
    }
}
