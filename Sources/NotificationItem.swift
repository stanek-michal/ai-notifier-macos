import Foundation

struct NotificationItem: Identifiable, Sendable {
    let id: UUID
    let title: String
    let summary: String
    let links: [URL]
    let timestamp: Date

    init(title: String, summary: String, links: [URL], timestamp: Date = Date()) {
        self.id = UUID()
        self.title = title
        self.summary = summary
        self.links = links
        self.timestamp = timestamp
    }
}

enum PollStatus: Sendable {
    case idle
    case running
    case ok
    case error
}
