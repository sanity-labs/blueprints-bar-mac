import SwiftUI

@Observable
final class AppState {
    private(set) var client: BlueprintsClient
    var path: [Route] = []
    var stackTab = StackTab.resources

    private static let environmentKey = "environment"

    init() {
        let available = APIEnvironment.available
        let saved = UserDefaults.standard.string(forKey: Self.environmentKey).flatMap(APIEnvironment.init(rawValue:))
        let environment = saved.flatMap { available.contains($0) ? $0 : nil } ?? available.first ?? .production
        client = BlueprintsClient(environment: environment)
    }

    var environment: APIEnvironment { client.environment }
    var scope: Scope? { client.scope }

    func switchEnvironment(_ environment: APIEnvironment) {
        UserDefaults.standard.set(environment.rawValue, forKey: Self.environmentKey)
        client = BlueprintsClient(environment: environment)
        path = []
    }

    func selectScope(_ scope: Scope?) {
        client = client.withScope(scope)
        path = []
    }

    func openStack(_ stack: Stack) {
        stackTab = .resources
        path.append(.stack(stack))
    }
}

enum StackTab: String, CaseIterable {
    case resources = "Resources"
    case operations = "Operations"
    case logs = "Logs"
}

enum Route: Hashable {
    case stack(Stack)
    case resource(Resource)
    case operation(Operation)
}
