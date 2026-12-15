import Foundation

nonisolated struct Organization: Decodable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
}

nonisolated struct Project: Decodable, Hashable, Identifiable, Sendable {
    let id: String
    let displayName: String
    let organizationId: String
}

nonisolated enum Scope: Hashable, Sendable {
    case organization(Organization)
    case project(Project)

    var label: String {
        switch self {
        case .organization(let org): org.name
        case .project(let project): project.displayName
        }
    }

    var type: String {
        switch self {
        case .organization: "organization"
        case .project: "project"
        }
    }

    var id: String {
        switch self {
        case .organization(let org): org.id
        case .project(let project): project.id
        }
    }
}

nonisolated struct Stack: Decodable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let blueprintId: String
    let createdAt: Date
    let recentOperation: RecentOperation?
    let resourceCount: Int?

    var lastActivity: Date { recentOperation?.createdAt ?? createdAt }

    var resourceSummary: String? {
        resourceCount.map { "\($0) resource\($0 == 1 ? "" : "s")" }
    }

    enum CodingKeys: String, CodingKey {
        case id, name, blueprintId, createdAt, recentOperation, resourceCount, resources
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        blueprintId = try c.decode(String.self, forKey: .blueprintId)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        recentOperation = try c.decodeIfPresent(RecentOperation.self, forKey: .recentOperation)
        resourceCount = try c.decodeIfPresent(Int.self, forKey: .resourceCount)
            ?? c.decodeIfPresent([JSONValue].self, forKey: .resources)?.count
    }
}

nonisolated protocol Timed {
    var createdAt: Date { get }
    var completedAt: Date? { get }
}

extension Timed {
    var duration: String? {
        completedAt.map { "\(Int($0.timeIntervalSince(createdAt)))s" }
    }
}

nonisolated struct RecentOperation: Decodable, Hashable, Sendable, Timed {
    let id: String
    let kind: OperationKind?
    let status: OperationStatus
    let createdAt: Date
    let completedAt: Date?
}

nonisolated struct Operation: Decodable, Hashable, Identifiable, Sendable, Timed {
    let id: String
    let stackId: String
    let blueprintId: String
    let kind: OperationKind
    let status: OperationStatus
    let systemMessage: String?
    let userMessage: String?
    let actor: OperationActor?
    let createdAt: Date
    let completedAt: Date?

    var title: String? {
        if let user = userMessage?.trimmingCharacters(in: .whitespacesAndNewlines), !user.isEmpty {
            return user
        }
        return systemMessage?
            .split(whereSeparator: \.isNewline)
            .lazy
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
    }

    enum CodingKeys: String, CodingKey {
        case id, stackId, blueprintId, kind, status, systemMessage, userMessage, actor
        case createdAt, completedAt
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        stackId = try c.decode(String.self, forKey: .stackId)
        blueprintId = try c.decode(String.self, forKey: .blueprintId)
        kind = try c.decodeIfPresent(OperationKind.self, forKey: .kind) ?? .unknown
        status = try c.decode(OperationStatus.self, forKey: .status)
        systemMessage = try c.decodeIfPresent(String.self, forKey: .systemMessage)
        userMessage = try c.decodeIfPresent(String.self, forKey: .userMessage)
        actor = try? c.decodeIfPresent(OperationActor.self, forKey: .actor)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}

nonisolated enum OperationStatus: String, Decodable, Hashable, Sendable {
    case queued = "QUEUED"
    case inProgress = "IN_PROGRESS"
    case failed = "FAILED"
    case completed = "COMPLETED"
    case unknown

    init(from decoder: any Decoder) throws {
        self = Self(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
    }

    var label: String {
        switch self {
        case .inProgress: "IN PROGRESS"
        case .unknown: "UNKNOWN"
        default: rawValue
        }
    }

    var isActive: Bool { self == .queued || self == .inProgress }
}

nonisolated enum OperationKind: String, Decodable, Hashable, Sendable {
    case create, deploy, destroy, promote, unknown
    case preDeploy = "pre_deploy"

    init(from decoder: any Decoder) throws {
        self = Self(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
    }

    var label: String? {
        switch self {
        case .unknown: nil
        case .preDeploy: "pre-deploy"
        default: rawValue
        }
    }
}

nonisolated struct OperationActor: Decodable, Hashable, Sendable {
    struct TokenScope: Decodable, Hashable, Sendable {
        let type: String
        let id: String
    }

    let userId: String
    let projectUserId: String?
    let tokenType: String?
    let tokenScope: TokenScope?
    let permission: String?
}

nonisolated struct Resource: Decodable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let type: String
    let stackId: String
    let operationId: String
    let externalId: String?
    let parameters: [String: JSONValue]
    let resolvedParameters: [String: JSONValue]?
    let providerMetadata: [String: JSONValue]
    let createdAt: Date
    let updatedAt: Date

    var shortType: String {
        type.hasPrefix("sanity.") ? String(type.dropFirst("sanity.".count)) : type
    }

    var isFunction: Bool { type.hasPrefix("sanity.function.") && externalId != nil }
}

nonisolated struct LogEntry: Decodable, Hashable, Identifiable, Sendable {
    let id: String
    let timestamp: Date
    let level: String?
    let message: String
}

nonisolated struct FunctionLog: Decodable, Hashable, Sendable {
    let time: Date
    let level: String
    let message: String
}

nonisolated enum JSONValue: Codable, Hashable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let value = try? c.decode(Bool.self) { self = .bool(value) }
        else if let value = try? c.decode(Double.self) { self = .number(value) }
        else if let value = try? c.decode(String.self) { self = .string(value) }
        else if let value = try? c.decode([JSONValue].self) { self = .array(value) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let value): try c.encode(value)
        case .number(let value): try c.encode(value)
        case .string(let value): try c.encode(value)
        case .array(let value): try c.encode(value)
        case .object(let value): try c.encode(value)
        }
    }
}

nonisolated extension Dictionary where Key == String, Value == JSONValue {
    var prettyPrinted: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(self) else { return String(describing: self) }
        return String(decoding: data, as: UTF8.self)
    }
}

nonisolated extension Date {
    private static let dateTimeStyle = Date.VerbatimFormatStyle(
        format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
        timeZone: .current,
        calendar: .current
    )

    private static let dateTimeSecondsStyle = Date.VerbatimFormatStyle(
        format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits)",
        timeZone: .current,
        calendar: .current
    )

    private static let timeSecondsStyle = Date.VerbatimFormatStyle(
        format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits)",
        timeZone: .current,
        calendar: .current
    )

    /// `yyyy-MM-dd HH:mm`
    var dateTime: String { formatted(Self.dateTimeStyle) }

    /// `yyyy-MM-dd HH:mm:ss`
    var dateTimeSeconds: String { formatted(Self.dateTimeSecondsStyle) }

    /// `HH:mm:ss`
    var timeSeconds: String { formatted(Self.timeSecondsStyle) }
}
