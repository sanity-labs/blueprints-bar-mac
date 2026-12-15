import SwiftUI

@Observable
final class AppState {
    private(set) var client = BlueprintsClient(environment: .production)
    var path: [Route] = []

    var environment: APIEnvironment { client.environment }
    var scope: Scope? { client.scope }

    func switchEnvironment(_ environment: APIEnvironment) {
        client = BlueprintsClient(environment: environment)
        path = []
    }

    func selectScope(_ scope: Scope?) {
        client = client.withScope(scope)
        path = []
    }
}

enum Route: Hashable {
    case stack(Stack)
    case resource(Resource)
    case operation(Operation)
}
