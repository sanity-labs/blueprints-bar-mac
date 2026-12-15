import SwiftUI

/// Runs `load` each time the view appears and shows a spinner, the content, or an error with Retry.
struct Loader<Value, Content: View>: View {
    let label: String
    let load: () async throws -> Value
    @ViewBuilder let content: (Value) -> Content

    @State private var result: Result<Value, any Error>?
    @State private var attempt = 0

    var body: some View {
        Group {
            switch result {
            case nil:
                ProgressView(label)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .success(let value):
                content(value)
            case .failure(let error):
                ContentUnavailableView {
                    Label("Couldn’t Load", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error.localizedDescription)
                } actions: {
                    Button("Retry") {
                        result = nil
                        attempt += 1
                    }
                }
            }
        }
        .task(id: attempt) {
            do {
                result = .success(try await load())
            } catch {
                if !Task.isCancelled { result = .failure(error) }
            }
        }
    }
}

struct FilterField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

struct ChevronButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: action) {
            HStack {
                label
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.quaternary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

struct Caption: View {
    let id: String
    var parts: [String?] = []

    var body: some View {
        let rest = parts.compactMap(\.self).map { " · \($0)" }.joined()
        Text("\(Text(id).monospaced())\(rest)")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .lineLimit(1)
    }
}

struct SectionHeader: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(.secondary)
    }
}

/// Labeled values in two aligned columns. Rows with a nil value are skipped.
struct MetadataGrid: View {
    let rows: [(String, String?)]

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
            ForEach(rows.filter { $0.1 != nil }, id: \.0) { label, value in
                GridRow {
                    Text(label)
                        .foregroundStyle(.secondary)
                    Text(value ?? "")
                        .monospaced()
                        .textSelection(.enabled)
                }
            }
        }
        .font(.caption)
    }
}

struct CodeBlock: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.caption, design: .monospaced))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(.fill.tertiary, in: .rect(cornerRadius: 6))
    }
}
