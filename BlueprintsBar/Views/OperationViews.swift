import SwiftUI

/// Shape encodes the status and color reinforces it: ● completed, ■ failed, ◆ in progress or queued, ○ unknown.
struct StatusIndicator: View {
    let status: OperationStatus

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 7))
            .foregroundStyle(color)
            .accessibilityLabel(status.label)
    }

    private var symbol: String {
        switch status {
        case .completed: "circle.fill"
        case .failed: "square.fill"
        case .inProgress, .queued: "diamond.fill"
        case .unknown: "circle"
        }
    }

    private var color: Color {
        switch status {
        case .completed: .blue
        case .failed: .orange
        case .inProgress: .cyan
        case .queued, .unknown: .gray
        }
    }
}

/// The right column of an operation row: duration, status indicator, and status text.
struct OperationStatusView: View {
    let status: OperationStatus
    var duration: String?
    var showsLabel = true

    var body: some View {
        HStack(spacing: 6) {
            if let duration {
                Text(duration)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            StatusIndicator(status: status)
            if showsLabel {
                Text(status.label)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct OperationRow: View {
    @Environment(AppState.self) private var appState
    let operation: Operation

    var body: some View {
        ChevronButton {
            appState.path.append(.operation(operation))
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                if let title = operation.title {
                    Text(title)
                        .lineLimit(1)
                } else {
                    Text("No message")
                        .foregroundStyle(.tertiary)
                }
                Caption(id: operation.id, parts: [operation.kind.label, operation.createdAt.dateTime])
            }
            Spacer()
            OperationStatusView(status: operation.status, duration: operation.duration)
        }
    }
}
