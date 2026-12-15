import SwiftUI

struct LogRowView: View {
    let log: LogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(log.timestamp.dateTimeSeconds)
                    .foregroundStyle(.tertiary)
                if let level = log.level?.uppercased(), level != "INFO" {
                    Text(level)
                        .fontWeight(.medium)
                        .foregroundStyle(levelColor(level))
                }
            }
            .font(.system(.caption2, design: .monospaced))
            Text(log.message)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
        }
    }

    private func levelColor(_ level: String) -> Color {
        switch level {
        case "ERROR", "FATAL": .red
        case "WARN", "WARNING": .orange
        default: .secondary
        }
    }
}
