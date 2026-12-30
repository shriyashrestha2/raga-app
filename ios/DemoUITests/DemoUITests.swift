import XCTest

/// A paced walkthrough for filming, not a regression test. Needs
/// `npm run demo` running in backend/ (restart it for fresh data).
final class DemoUITests: XCTestCase {
    private let app = XCUIApplication()
    private var marks = ""

    override func setUp() { continueAfterFailure = false }

    func testDemo() {
        app.launchArguments = ["-demo"]
        app.launch()
        // Relaunching clears the "back to test runner" link in the status bar.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["CAPTAIN NOTES"].waitForExistence(timeout: 10))
        pause(2)

        mark("start")
        roundup()
        practice()
        attendance()
        finance()
        rosterAndRoles()
        mark("end")
        pause(1.5)
    }

    private func roundup() {
        mark("roundup")
        pause(2.5)
        let today = app.buttons["Today"].frame
        app.buttons.allElementsBoundByIndex
            .filter { abs($0.frame.midY - today.midY) < 15 && $0.frame.minX > today.maxX }
            .dropFirst().first?.tap()
        pause(1.5)
        app.staticTexts["8"].firstMatch.tap()
        pause(1)
        drag(from: 0.78, to: 0.3)
        pause(2.5)
    }

    private func practice() {
        app.buttons["Practice"].firstMatch.tap()
        mark("practice")
        pause(2.5)
        let responses = app.buttons.matching(NSPredicate(format: "label CONTAINS 'going ·'")).firstMatch
        responses.tap()
        pause(2.5)
        responses.tap()
        pause(0.8)
        app.buttons["Going"].firstMatch.tap()
        pause(1.5)

        mark("new-session")
        app.buttons["New session"].tap()
        pause(0.6)
        app.datePickers.firstMatch.buttons.firstMatch.tap()
        pause(0.3)
        app.buttons["Next Month"].tap()
        pause(0.2)
        let day = Calendar.current.date(byAdding: .month, value: 1, to: Date())!.formatted(.dateTime.month(.wide)) + " 9"
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", day)).firstMatch.tap()
        pause(0.3)
        app.buttons["PopoverDismissRegion"].firstMatch.tap()
        type("College Ave Gym", into: app.textFields["e.g. Livingston Rec Center, Studio B"])
        type("Extra Rehearsal", into: app.textFields["e.g. Set 3 Formation Drill"])
        pause(0.6)
        app.navigationBars["New Session"].buttons.element(boundBy: 1).tap()
        pause(1.2)
        drag(from: 0.75, to: 0.25)
        XCTAssertTrue(app.staticTexts["Extra Rehearsal"].waitForExistence(timeout: 3))
        pause(2)
    }

    private func attendance() {
        app.buttons["Team"].firstMatch.tap()
        mark("team")
        pause(1.2)
        app.staticTexts["Attendance"].firstMatch.tap()
        mark("attendance")
        pause(2)
        app.buttons["Mark All Present"].tap()
        pause(1.5)
        let statuses = app.buttons.matching(identifier: "Present")
        statuses.element(boundBy: 1).tap()
        pause(1.2)
        // The first row is now followed by an Absent one, so index 1 is the third.
        statuses.element(boundBy: 1).tap()
        pause(0.8)
        app.buttons.matching(identifier: "Absent").element(boundBy: 1).tap()
        pause(2)
        goBack()
    }

    private func finance() {
        app.staticTexts["Fundraising, quotas and fines"].firstMatch.tap()
        mark("finance")
        pause(2.5)
        app.buttons["Quotas"].firstMatch.tap()
        pause(2.5)
        goBack()
    }

    private func rosterAndRoles() {
        app.staticTexts["Team Roster"].firstMatch.tap()
        mark("roster")
        pause(2)
        drag(from: 0.75, to: 0.3)
        pause(1.5)
        goBack()
        app.staticTexts["Role Management"].firstMatch.tap()
        mark("roles")
        pause(2)
        // Isha: fourth alphabetically.
        app.buttons.matching(identifier: "Change").element(boundBy: 3).tap()
        pause(1)
        app.buttons["Logistics"].firstMatch.tap()
        pause(1.2)
        app.buttons["Change Role"].tap()
        pause(2.5)
        XCTAssertEqual(app.staticTexts.matching(identifier: "Logistics").count, 2)
    }

    // MARK: Helpers

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    private func goBack() {
        app.navigationBars.buttons.firstMatch.tap()
        pause(0.5)
    }

    private func type(_ text: String, into field: XCUIElement) {
        field.tap()
        field.typeText(text)
    }

    private func drag(from: Double, to: Double) {
        app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: from)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: to)),
            withVelocity: 600,
            thenHoldForDuration: 0.1
        )
    }

    /// Writes timestamps used to trim the recording (TEST_RUNNER_DEMO_MARKS).
    private func mark(_ name: String) {
        guard let path = ProcessInfo.processInfo.environment["DEMO_MARKS"] else { return }
        marks += "\(name) \(Date().timeIntervalSince1970)\n"
        try? marks.write(toFile: path, atomically: true, encoding: .utf8)
    }
}
