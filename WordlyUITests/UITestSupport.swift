import XCTest

extension XCUIElement {
    /// Waits for the element to become hittable, then taps it.
    ///
    /// SwiftUI transitions mean an element can exist before it can be tapped;
    /// tapping straight away is the main source of flake in these tests.
    func tapWhenReady(timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        guard waitForExistence(timeout: timeout) else {
            return XCTFail("Element \(self) never appeared", file: file, line: line)
        }

        // At large accessibility text sizes an option can start well below the
        // fold — sometimes several screens down — so nudge the enclosing scroll
        // view more than once before giving up on it.
        for _ in 0..<4 where !isHittable {
            XCUIApplication().swipeUp()
        }

        let hittable = NSPredicate(format: "isHittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: hittable, object: self)
        guard XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed else {
            return XCTFail("Element \(self) never became hittable", file: file, line: line)
        }

        tap()
    }
}

extension XCUIApplication {
    /// The paging vocabulary feed.
    ///
    /// Looked up across element types because SwiftUI is free to expose a
    /// `ScrollView` as either a scroll view or a generic container.
    var vocabularyFeed: XCUIElement {
        let scrollView = scrollViews["vocabulary.feed"]
        if scrollView.exists { return scrollView }

        let container = otherElements["vocabulary.feed"]
        if container.exists { return container }

        return descendants(matching: .any)
            .matching(identifier: "vocabulary.feed")
            .firstMatch
    }

    /// The button with `identifier` on the page currently on screen.
    ///
    /// The feed keeps neighbouring pages alive, so several pages can offer the
    /// same button at once; matching on hittability picks the visible one.
    func visibleButton(_ identifier: String) -> XCUIElement {
        let matches = buttons.matching(identifier: identifier)
        for index in 0..<matches.count where matches.element(boundBy: index).isHittable {
            return matches.element(boundBy: index)
        }
        return matches.firstMatch
    }

    /// Pages to the next word with a vertical swipe.
    func swipeToNextWord(file: StaticString = #filePath, line: UInt = #line) {
        let feed = vocabularyFeed
        guard feed.waitForExistence(timeout: 10) else {
            return XCTFail("The vocabulary feed was never found", file: file, line: line)
        }
        feed.swipeUp(velocity: .fast)
    }

    /// Walks the whole onboarding flow with a representative set of choices.
    func completeOnboarding(file: StaticString = #filePath, line: UInt = #line) {
        buttons["onboarding.welcome.getStarted"].tapWhenReady(file: file, line: line)
        buttons["onboarding.level.intermediate"].tapWhenReady(file: file, line: line)
        buttons["onboarding.continue"].tapWhenReady(file: file, line: line)
        buttons["onboarding.interest.technology"].tapWhenReady(file: file, line: line)
        buttons["onboarding.continue"].tapWhenReady(file: file, line: line)
        buttons["onboarding.completion.startLearning"].tapWhenReady(file: file, line: line)
    }

    /// Walks as far as the level step and stops there.
    func advanceToLevelStep(file: StaticString = #filePath, line: UInt = #line) {
        buttons["onboarding.welcome.getStarted"].tapWhenReady(file: file, line: line)
    }

    /// Walks as far as the interests step and stops there.
    func advanceToInterestsStep(file: StaticString = #filePath, line: UInt = #line) {
        advanceToLevelStep(file: file, line: line)
        buttons["onboarding.level.beginner"].tapWhenReady(file: file, line: line)
        buttons["onboarding.continue"].tapWhenReady(file: file, line: line)
    }

    /// Relaunches without the reset argument, so persisted state survives.
    func relaunchPreservingState(extraArguments: [String] = []) -> XCUIApplication {
        terminate()
        let relaunched = XCUIApplication()
        relaunched.launchArguments += ["-WordlyUITesting"] + extraArguments
        relaunched.launch()
        return relaunched
    }
}
