import XCTest

/// Keyboard-only use of Settings: the control that has keyboard focus must be on screen.
@MainActor
final class KeyboardNavigationUITests: XCTestCase {
    /// One more than the controls in Settings, so Tab wraps around once.
    private let stops = 46

    private func launchSettings() -> (XCUIApplication, XCUIElement) {
        continueAfterFailure = true
        let app = XCUIApplication()
        // -AppleKeyboardUIMode 2: Tab reaches every control, whatever "Keyboard navigation" is set to.
        app.launchArguments = ["--ui-testing", "--ui-testing-show", "settings", "-AppleKeyboardUIMode", "2"]
        app.launch()
        return (app, app.windows["Zuntrio Settings"])
    }

    private func focusedElement(in window: XCUIElement) -> XCUIElement {
        window.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
    }

    private func assertFocusStaysVisible(modifiers: XCUIElement.KeyModifierFlags, direction: String) {
        let (app, window) = launchSettings()
        XCTAssertTrue(window.waitForExistence(timeout: 10), "Settings window didn't open")

        // The scroll view, not the window: a control under the title bar is clipped but still inside the window.
        let visibleArea = window.scrollViews.firstMatch
        XCTAssertTrue(visibleArea.exists, "Settings has no scroll view")

        var reached = Set<String>()
        for stop in 1...stops {
            window.typeKey(.tab, modifierFlags: modifiers)
            let focused = focusedElement(in: window)
            guard focused.waitForExistence(timeout: 2) else {
                XCTFail("\(direction) stop \(stop): nothing has keyboard focus")
                continue
            }
            reached.insert(focused.label)
            XCTAssertTrue(
                visibleArea.frame.contains(focused.frame),
                "\(direction) stop \(stop): '\(focused.label)' has keyboard focus outside the visible area (\(focused.frame) not in \(visibleArea.frame))"
            )
        }
        // The walk went through the whole window, not just the controls at the top.
        XCTAssertTrue(reached.contains("Launch Zuntrio at login"), "\(direction) never reached the first control")
        XCTAssertTrue(reached.contains("Shortcut for Redo"), "\(direction) never reached the last control")
        app.terminate()
    }

    func testTabKeepsTheFocusedControlVisible() throws {
        assertFocusStaysVisible(modifiers: [], direction: "Tab")
    }

    func testShiftTabKeepsTheFocusedControlVisible() throws {
        assertFocusStaysVisible(modifiers: .shift, direction: "Shift-Tab")
    }
}
