import SwiftUI

/// A scroll view whose content is vertically centred while it fits, and which
/// starts scrolling once it no longer does.
///
/// This is the pattern that lets a hero layout stay composed on a normal
/// screen and stay *reachable* at large accessibility text sizes, instead of
/// having to choose one or the other.
struct CenteredScrollView<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content()
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: proxy.size.height)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}
