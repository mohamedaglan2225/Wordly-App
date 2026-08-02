import SwiftUI

@main
struct WordlyApp: App {
    @State private var dependencies = AppDependencies.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(dependencies)
                .preferredColorScheme(.dark)
                .tint(WordlyColor.accent)
        }
    }
}
