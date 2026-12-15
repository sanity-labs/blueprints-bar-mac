import SwiftUI

struct LogRowView: View {
    let log: LogEntry
    var showsDate = true

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(showsDate ? log.timestamp.dateTimeSeconds : log.timestamp.timeSeconds)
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
