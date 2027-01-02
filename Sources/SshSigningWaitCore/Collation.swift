import Foundation

public struct WaiterEntry: Equatable {
    public var pid: Int32
    public var checkout: String
    public var subtitle: String
    public var message: String

    public init(pid: Int32, checkout: String, subtitle: String, message: String) {
        self.pid = pid
        self.checkout = checkout
        self.subtitle = subtitle
        self.message = message
    }
}

public struct NotificationPayload: Equatable {
    public var title: String
    public var subtitle: String
    public var message: String
    public var group: String

    public init(title: String, subtitle: String, message: String, group: String) {
        self.title = title
        self.subtitle = subtitle
        self.message = message
        self.group = group
    }

    public var key: String {
        "\(title)|\(subtitle)|\(message)"
    }
}

public enum NotificationDecision: Equatable {
    case send(NotificationPayload)
    case remove(group: String)
    case none
}

/// Computes the collated macOS notification decision for the currently active
/// waiters, deduplicating against `lastPayloadKey`.
public func collateNotification(
    waiters: [WaiterEntry],
    prefix: String,
    group: String,
    lastPayloadKey: String?
) -> (decision: NotificationDecision, nextPayloadKey: String?) {
    if waiters.isEmpty {
        if lastPayloadKey != nil {
            return (.remove(group: group), nil)
        }
        return (.none, nil)
    }

    let checkouts = uniqueSortedNonEmpty(waiters.map(\.checkout)).joined(separator: ", ")
    let subtitles = uniqueSortedNonEmpty(waiters.map(\.subtitle)).joined(separator: ", ")
    let messages = uniqueSortedNonEmpty(waiters.map(\.message)).joined(separator: ", ")

    let payload = NotificationPayload(
        title: "\(prefix) · \(checkouts)",
        subtitle: subtitles,
        message: messages,
        group: group
    )

    if payload.key == lastPayloadKey {
        return (.none, lastPayloadKey)
    }
    return (.send(payload), payload.key)
}

private func uniqueSortedNonEmpty(_ values: [String]) -> [String] {
    Array(Set(values.filter { !$0.isEmpty })).sorted()
}
