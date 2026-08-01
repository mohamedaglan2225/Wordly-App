import SwiftUI

@main
struct WordlyApp: App {
    @State private var dependencies = AppDependencies.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(dependencies)
                .environment(\.haptics, dependencies.haptics)
                .preferredColorScheme(.dark)
                .tint(WordlyColor.accent)
        }
    }
}
