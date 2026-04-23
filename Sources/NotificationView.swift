import SwiftUI
import AppKit

struct NotificationView: View {
    let item: NotificationItem
    let onDismiss: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 8) {
                Text(item.title)
                    .font(.headline)
                    .padding(.trailing, 22)

                Text(item.summary)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)

                if !item.links.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(item.links, id: \.self) { url in
                            LinkRow(url: url)
                        }
                    }
                    .padding(.top, 2)
                }

                Text(Self.timeString(item.timestamp))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.regularMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
            )

            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .padding(10)
            .help("Dismiss")
        }
        .padding(6)
    }

    private static func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .none
        f.timeStyle = .short
        return f.string(from: date)
    }
}

private struct LinkRow: View {
    let url: URL
    @State private var hovered = false

    var body: some View {
        Button(action: { NSWorkspace.shared.open(url) }) {
            Text(url.absoluteString)
                .font(.callout)
                .foregroundStyle(Color.accentColor)
                .underline(hovered, color: Color.accentColor)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            hovered = inside
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}
