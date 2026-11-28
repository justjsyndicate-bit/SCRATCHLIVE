import XCTest
@testable import SCRATCHLIVE

final class TrackingScratchEngineTests: XCTestCase {
    func testSixStarterPatternsAreAvailableAndHaveSixteenSteps() {
        XCTAssertEqual(ScratchPatternLibrary.all.count, 6)
        XCTAssertTrue(ScratchPatternLibrary.all.allSatisfy { $0.steps.count == 16 })
        XCTAssertEqual(ScratchPatternLibrary.pattern(for: 6)?.technique, .crab)
    }

    func testJogReversalRetriggersCueOnlyWhenTouched() {
        let engine = TrackingScratchEngine()
        XCTAssertTrue(engine.handleJog(.forward, on: .A).isEmpty)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        XCTAssertTrue(engine.handleJog(.forward, on: .A, at: 0.01).isEmpty)
        XCTAssertEqual(engine.handleJog(.backward, on: .A, at: 0.02),
                       [.retriggerCue(deck: .A, direction: .backward)])
    }

    func testReleaseReturnsToCueAndOpensGate() {
        let engine = TrackingScratchEngine()
        _ = engine.setJogTouch(true, on: .B, at: 0)
        _ = engine.handleJog(.forward, on: .B, at: 0.01)
        XCTAssertEqual(engine.setJogTouch(false, on: .B, at: 0.2),
                       [.returnToCue(deck: .B), .setCrossfaderOpen(deck: .A, open: true)])
    }

    func testPatternUsesOppositeDeckBPM() {
        let engine = TrackingScratchEngine()
        engine.setBPM(120, for: .B)
        engine.selectPattern(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        XCTAssertEqual(engine.tick(at: 0), [.setCrossfaderOpen(deck: .B, open: true)])
        XCTAssertTrue(engine.tick(at: 0.124).isEmpty)
        XCTAssertEqual(engine.tick(at: 0.25), [.setCrossfaderOpen(deck: .B, open: false)])
    }

    func testSelectingSamePatternTogglesItOff() {
        let engine = TrackingScratchEngine()
        engine.selectPattern(3)
        engine.selectPattern(3)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        XCTAssertTrue(engine.tick(at: 1).isEmpty)
    }

    func testHalfAndDoubleSpeedAreLimitedToPatternsThreeToFive() {
        let engine = TrackingScratchEngine()
        engine.selectPattern(2)
        engine.setSpeedMultiplier(2)
        engine.selectPattern(4)
        engine.setSpeedMultiplier(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        engine.setBPM(120, for: .B)
        XCTAssertEqual(engine.tick(at: 0), [.setCrossfaderOpen(deck: .B, open: true)])
        XCTAssertEqual(engine.tick(at: 0.0625), [.setCrossfaderOpen(deck: .B, open: false)])
    }

    func testStopAlwaysRestoresOpenGate() {
        let engine = TrackingScratchEngine()
        XCTAssertEqual(engine.stopAll(), [.setCrossfaderOpen(deck: .B, open: true), .setCrossfaderOpen(deck: .A, open: true)])
    }

    func testPatternClockAdvancesAtExpectedInterval() {
        let engine = TrackingScratchEngine()
        engine.setBPM(120, for: .B)
        engine.selectPattern(2, at: 10.0)
        _ = engine.setJogTouch(true, on: .A, at: 10.0)
        _ = engine.handleJog(.forward, on: .A, at: 10.0)
        XCTAssertEqual(engine.tick(at: 10.0), [.setCrossfaderOpen(deck: .B, open: true)])
        // 120 BPM / quarter-beat subdivision = 125 ms per step.
        XCTAssertTrue(engine.tick(at: 10.125).isEmpty)
        XCTAssertEqual(engine.tick(at: 10.25), [.setCrossfaderOpen(deck: .B, open: false)])
    }

    func testReleaseStopsPatternAndRestoresOpenGate() {
        let engine = TrackingScratchEngine()
        engine.setBPM(120, for: .B)
        engine.selectPattern(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        _ = engine.tick(at: 0)
        // The gate is already OPEN, so release must not emit a duplicate OPEN.
        XCTAssertEqual(engine.setJogTouch(false, on: .A, at: 0.05),
                       [.returnToCue(deck: .A)])
        XCTAssertTrue(engine.tick(at: 1.0).isEmpty)
    }

    func testMissingOppositeDeckBPMProducesNoPatternActions() {
        let engine = TrackingScratchEngine()
        engine.selectPattern(4, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        XCTAssertTrue(engine.tick(at: 5).isEmpty)
    }

    func testDuplicateTouchPressDoesNotRestartActivePatternClock() {
        let engine = TrackingScratchEngine()
        engine.setBPM(120, for: .B)
        engine.selectPattern(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        XCTAssertEqual(engine.tick(at: 0), [.setCrossfaderOpen(deck: .B, open: true)])
        XCTAssertTrue(engine.setJogTouch(true, on: .A, at: 0.10).isEmpty)
        XCTAssertEqual(engine.tick(at: 0.25), [.setCrossfaderOpen(deck: .B, open: false)])
    }

    func testLateSchedulerTickEmitsOnlyLatestGateWithoutCatchUpBurst() {
        let engine = TrackingScratchEngine()
        engine.setBPM(120, for: .B)
        engine.selectPattern(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        XCTAssertEqual(engine.tick(at: 0.50), [.setCrossfaderOpen(deck: .B, open: true)])
        XCTAssertTrue(engine.tick(at: 0.501).isEmpty)
    }

    func testReleaseDuringCutRestoresOpenGateExactlyOnce() {
        let engine = TrackingScratchEngine()
        engine.setBPM(120, for: .B)
        engine.selectPattern(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        _ = engine.handleJog(.forward, on: .A, at: 0)
        _ = engine.tick(at: 0)
        XCTAssertEqual(engine.tick(at: 0.25), [.setCrossfaderOpen(deck: .B, open: false)])
        XCTAssertEqual(engine.setJogTouch(false, on: .A, at: 0.30), [
            .returnToCue(deck: .A),
            .setCrossfaderOpen(deck: .B, open: true)
        ])
        XCTAssertTrue(engine.setJogTouch(false, on: .A, at: 0.31).isEmpty)
    }

}
