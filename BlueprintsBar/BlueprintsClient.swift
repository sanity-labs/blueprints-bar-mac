import Foundation

nonisolated enum APIEnvironment: String, CaseIterable, Sendable {
    case production
    case staging

    var baseURL: URL {
        switch self {
        case .production: URL(string: "https://api.sanity.io")!
        case .staging: URL(string: "https://api.sanity.work")!
        }
    }

    var label: String {
        switch self {
        case .production: "sanity.io"
        case .staging: "sanity.work"
        }
    }

    var configDirectory: URL {
        let name = switch self {
        case .production: "sanity"
        case .staging: "sanity-staging"
        }
        return URL.homeDirectory.appending(components: ".config", name)
    }

    static var available: [APIEnvironment] {
        allCases.filter { FileManager.default.fileExists(atPath: $0.configDirectory.path(percentEncoded: false)) }
    }
}

nonisolated enum ClientError: LocalizedError {
    case api(status: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .api(let status, let message): "API error \(status): \(message)"
        }
    }
}

/// Read-only client for the Blueprints, Functions, and Management APIs. Sends GET requests only.
nonisolated struct BlueprintsClient: Sendable {
    let environment: APIEnvironment
    let scope: Scope?
    private let token: String

    init(environment: APIEnvironment, scope: Scope? = nil) {
        self.environment = environment
        self.scope = scope
        self.token = Self.readToken(environment)
    }

    var hasToken: Bool { !token.isEmpty }

    func withScope(_ scope: Scope?) -> BlueprintsClient {
        BlueprintsClient(environment: environment, scope: scope)
    }

    // MARK: Management API

    func listOrganizations() async throws -> [Organization] {
        try await get("v2021-06-07/organizations", scoped: false)
    }

    func listProjects() async throws -> [Project] {
        try await get("v2021-06-07/projects", scoped: false)
    }

    // MARK: Blueprints API

    func listStacks() async throws -> [Stack] {
        try await get("vX/blueprints/stacks")
    }

    func getStack(_ id: String) async throws -> Stack {
        try await get("vX/blueprints/stacks/\(id)")
    }

    func listResources(stackID: String) async throws -> [Resource] {
        try await get("vX/blueprints/stacks/\(stackID)/resources")
    }

    func listOperations(stackID: String) async throws -> [Operation] {
        try await get("vX/blueprints/stacks/\(stackID)/operations")
    }

    func getOperation(stackID: String, operationID: String) async throws -> Operation {
        try await get("vX/blueprints/stacks/\(stackID)/operations/\(operationID)")
    }

    func listLogs(stackID: String? = nil, operationID: String? = nil) async throws -> [LogEntry] {
        try await get("vX/blueprints/logs", query: ["stackId": stackID, "operationId": operationID])
    }

    // MARK: Functions API

    func listFunctionLogs(functionID: String, limit: Int = 25) async throws -> [FunctionLog] {
        struct Response: Decodable { let logs: [FunctionLog] }
        let response: Response = try await get("v2025-07-30/functions/\(functionID)/logs", query: ["limit": String(limit)])
        return response.logs
    }

    // MARK: HTTP

    private struct APIError: Decodable {
        let message: String?
    }

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    private func get<T: Decodable>(_ path: String, query: [String: String?] = [:], scoped: Bool = true) async throws -> T {
        var url = environment.baseURL.appending(path: path)
        let items = query.compactMap { name, value in value.map { URLQueryItem(name: name, value: $0) } }
        if !items.isEmpty {
            url.append(queryItems: items.sorted { $0.name < $1.name })
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if scoped, let scope {
            request.setValue(scope.type, forHTTPHeaderField: "x-sanity-scope-type")
            request.setValue(scope.id, forHTTPHeaderField: "x-sanity-scope-id")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let message = (try? Self.decoder.decode(APIError.self, from: data))?.message
            throw ClientError.api(status: status, message: message ?? String(decoding: data, as: UTF8.self))
        }
        return try Self.decoder.decode(T.self, from: data)
    }

    private static func readToken(_ environment: APIEnvironment) -> String {
        if let token = ProcessInfo.processInfo.environment["SANITY_AUTH_TOKEN"], !token.isEmpty {
            return token
        }
        struct Config: Decodable { let authToken: String? }
        let url = environment.configDirectory.appending(path: "config.json")
        guard let data = try? Data(contentsOf: url) else { return "" }
        return (try? JSONDecoder().decode(Config.self, from: data))?.authToken ?? ""
    }
}
