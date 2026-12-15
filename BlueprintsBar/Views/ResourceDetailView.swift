import SwiftUI

struct ResourceDetailView: View {
    @Environment(AppState.self) private var appState
    let resource: Resource

    @State private var lastOperation: Result<Operation, any Error>?
    @State private var functionLogs: Result<[FunctionLog], any Error>?
    @State private var logReloads = 0

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(resource.name)
                        .font(.headline)
                    Text(resource.type)
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                }
                MetadataGrid(rows: [
                    ("Resource ID", resource.id),
                    ("External ID", resource.externalId),
                    ("Created", resource.createdAt.dateTimeSeconds),
                    ("Updated", resource.updatedAt.dateTimeSeconds),
                ])
                VStack(alignment: .leading, spacing: 4) {
                    SectionHeader("Parameters")
                    CodeBlock(text: resource.parameters.prettyPrinted)
                }
                if let resolved = resource.resolvedParameters, !resolved.isEmpty {
                    DisclosureGroup {
                        CodeBlock(text: resolved.prettyPrinted)
                    } label: {
                        SectionHeader("Resolved Parameters")
                    }
                }
                if !resource.providerMetadata.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        SectionHeader("Provider Metadata")
                        CodeBlock(text: resource.providerMetadata.prettyPrinted)
                    }
                }
            }
            .listRowSeparator(.hidden)

            Section {
                lastOperationRow
            } header: {
                SectionHeader("Last Operation")
            }

            if resource.isFunction {
                Section {
                    functionLogRows
                        .listRowSeparator(.hidden)
                } header: {
                    functionLogsHeader
                }
            }
        }
        .listStyle(.plain)
        .task { await loadLastOperation() }
        .task(id: logReloads) { await loadFunctionLogs() }
    }

    @ViewBuilder
    private var lastOperationRow: some View {
        switch lastOperation {
        case nil:
            ProgressView()
                .frame(maxWidth: .infinity)
        case .failure(let error):
            Text("\(resource.operationId): \(error.localizedDescription)")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .success(let operation):
            OperationRow(operation: operation)
        }
    }

    private var functionLogsHeader: some View {
        HStack {
            SectionHeader("Recent Function Logs")
            Spacer()
            if case .success(let logs) = functionLogs, !logs.isEmpty {
                Button("Copy Logs", systemImage: "doc.on.doc") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(transcript(logs), forType: .string)
                }
            }
            Button("Reload", systemImage: "arrow.clockwise") {
                logReloads += 1
            }
            .disabled(functionLogs == nil)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }

    @ViewBuilder
    private var functionLogRows: some View {
        switch functionLogs {
        case nil:
            ProgressView()
                .frame(maxWidth: .infinity)
        case .failure(let error):
            Text(error.localizedDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        case .success(let logs) where logs.isEmpty:
            Text("No recent logs")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .success(let logs):
            ScrollView(.horizontal) {
                Text(transcript(logs))
                    .font(.system(.caption, design: .monospaced))
                    .fixedSize()
                    .textSelection(.enabled)
            }
            .padding(8)
            .background(.fill.tertiary, in: .rect(cornerRadius: 6))
        }
    }

    private func loadLastOperation() async {
        do {
            lastOperation = .success(try await appState.client.getOperation(stackID: resource.stackId, operationID: resource.operationId))
        } catch {
            if !Task.isCancelled { lastOperation = .failure(error) }
        }
    }

    private func loadFunctionLogs() async {
        guard resource.isFunction, let functionID = resource.externalId else { return }
        functionLogs = nil
        do {
            functionLogs = .success(try await appState.client.listFunctionLogs(functionID: functionID))
        } catch {
            if !Task.isCancelled { functionLogs = .failure(error) }
        }
    }

    private func transcript(_ logs: [FunctionLog]) -> String {
        logs.map { "\($0.time.dateTimeSeconds) \($0.level.uppercased()) \($0.message)" }
            .joined(separator: "\n")
    }
}
