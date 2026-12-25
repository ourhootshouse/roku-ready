import SwiftUI

struct RootView: View {
    @State private var session = SetupSession()
    @State private var pathObserver = PathObserver()

    var body: some View {
        NavigationStack(path: $session.path) {
            FindRokusView(session: session, pathObserver: pathObserver)
                .navigationDestination(for: SetupRoute.self) { route in
                    switch route {
                    case .lineup:
                        AppLineupView(session: session)
                    case .relay:
                        SignInRelayView(session: session)
                    }
                }
        }
        .tint(Color(red: 0.49, green: 0.23, blue: 0.93))
    }
}
