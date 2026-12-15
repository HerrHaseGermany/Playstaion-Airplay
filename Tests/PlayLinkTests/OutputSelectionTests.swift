import XCTest
@testable import PlayLink

final class OutputSelectionTests: XCTestCase {
    func testOutputTreeIncludesActiveNestedMembersAndHandlesCycles() {
        let children: [UInt32: [UInt32]] = [1: [2, 3], 3: [4], 4: [1]]
        XCTAssertEqual(VirtualOutput.outputTree(1, children: { children[$0] ?? [] }), [1, 2, 3, 4])
        XCTAssertEqual(VirtualOutput.outputTree(5, children: { children[$0] ?? [] }), [5])
    }

    func testCaptureTargetsTheSelectedMultiOutputRatherThanItsVirtualMember() {
        XCTAssertEqual(VirtualOutput.captureUID(current: { "multi-output" },
            includes: { $0 == "multi-output" }), "multi-output")
        XCTAssertEqual(VirtualOutput.captureUID(current: { VirtualOutput.uid },
            includes: { $0 == VirtualOutput.uid }), VirtualOutput.uid)
        XCTAssertEqual(VirtualOutput.captureUID(current: { "headphones" },
            includes: { _ in false }), VirtualOutput.uid)
        XCTAssertEqual(VirtualOutput.captureUID(current: { nil },
            includes: { _ in false }), VirtualOutput.uid)
    }

    func testSelectedOutputAtLaunchStartsStreaming() {
        var selection = OutputSelection()
        XCTAssertEqual(selection.update(selected: true), .start)
        XCTAssertNil(selection.update(selected: true))
    }

    func testSwitchAwayThenBackStopsAndRestarts() {
        var selection = OutputSelection()
        XCTAssertEqual(selection.update(selected: false), .stop)
        XCTAssertEqual(selection.update(selected: true), .start)
        XCTAssertEqual(selection.update(selected: false), .stop)
        XCTAssertNil(selection.update(selected: false))
        XCTAssertEqual(selection.update(selected: true), .start)
    }

    func testRefreshDoesNotUndoManualStopOrRetryErrors() {
        var selection = OutputSelection()
        XCTAssertEqual(selection.update(selected: true), .start)
        // Window/menu refreshes and device-list notifications must not reconnect
        // after a manual stop or an authentication/capture failure.
        for _ in 0..<10 { XCTAssertNil(selection.update(selected: true)) }
        XCTAssertEqual(selection.update(selected: false), .stop)
        XCTAssertEqual(selection.update(selected: true), .start)
    }
}
