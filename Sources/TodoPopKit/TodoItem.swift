import Foundation

/// A single todo. Value type, persisted as JSON.
///
/// `day` is the grouping key: a date normalized to local start-of-day. The panel shows
/// all items whose `day` matches the selected day, ordered by `sortOrder`.
public struct TodoItem: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var priority: Priority? = nil
    public var reminder: Date? = nil
    /// True when this task was carried forward from an earlier day.
    public var isDeferred: Bool = false
    public var level: Priority { priority ?? .normal }
    public enum Priority: String, Codable, CaseIterable, Sendable {
        case high = "高", normal = "普通", low = "低"
    }
    public var title: String
    public var isCompleted: Bool
    /// Start-of-day (local) bucket this todo belongs to.
    public var day: Date
    /// Rank within its day. Lower sorts first. Renumbered on reorder.
    public var sortOrder: Double
    public var createdAt: Date
    public var completedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        day: Date,
        sortOrder: Double,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        isDeferred: Bool = false
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.day = day
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.isDeferred = isDeferred
    }

    private enum CodingKeys: String, CodingKey {
        case id, priority, reminder, isDeferred, title, isCompleted, day, sortOrder, createdAt, completedAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        priority = try c.decodeIfPresent(Priority.self, forKey: .priority)
        reminder = try c.decodeIfPresent(Date.self, forKey: .reminder)
        let rawTitle = try c.decode(String.self, forKey: .title)
        let legacyDeferred = rawTitle.hasPrefix("!")
        title = legacyDeferred ? String(rawTitle.dropFirst()).trimmingCharacters(in: .whitespaces) : rawTitle
        let storedDeferred = try c.decodeIfPresent(Bool.self, forKey: .isDeferred) ?? false
        isDeferred = legacyDeferred || storedDeferred
        isCompleted = try c.decode(Bool.self, forKey: .isCompleted)
        day = try c.decode(Date.self, forKey: .day)
        sortOrder = try c.decode(Double.self, forKey: .sortOrder)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}
