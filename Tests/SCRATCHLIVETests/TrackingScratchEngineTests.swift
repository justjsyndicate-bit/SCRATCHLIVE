import XCTest
@testable import SCRATCHLIVE

final class TrackingScratchEngineTests: XCTestCase {
    func testJogRetriggersCueOnlyWhileTouched() {
        let engine = TrackingScratchEngine()
        XCTAssertTrue(engine.handleJog(.forward, on: .A).isEmpty)

        _ = engine.setJogTouch(true, on: .A, at: 0)
        XCTAssertEqual(engine.handleJog(.backward, on: .A), [
            .retriggerCue(deck: .A, direction: .backward)
        ])
        XCTAssertTrue(engine.handleJog(.forward, on: .B).isEmpty)
    }

    func testPatternUsesOppositeDeckBPM() {
        let engine = TrackingScratchEngine()
        engine.setBPM(60, for: .B)
        engine.setPattern([false, true], in: 1)
        engine.selectPattern(1, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 10)

        XCTAssertEqual(engine.tick(at: 10), [.setCrossfaderOpen(false)])
        XCTAssertTrue(engine.tick(at: 10.49).isEmpty)
        XCTAssertEqual(engine.tick(at: 10.5), [.setCrossfaderOpen(true)])
    }

    func testDoubleSpeedHalvesStepDuration() {
        let engine = TrackingScratchEngine()
        engine.setBPM(60, for: .B)
        engine.setPattern([false, true], in: 3)
        engine.setSpeedMultiplier(2)
        engine.selectPattern(3, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 5)

        XCTAssertEqual(engine.tick(at: 5), [.setCrossfaderOpen(false)])
        XCTAssertEqual(engine.tick(at: 5.25), [.setCrossfaderOpen(true)])
    }

    func testTouchReleaseStopsPatternAndReturnsFaderOpen() {
        let engine = TrackingScratchEngine()
        engine.setPattern([false, false, true, true], in: 2)
        engine.selectPattern(2, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 1)
        _ = engine.tick(at: 1)

        XCTAssertEqual(engine.setJogTouch(false, on: .A, at: 1.1), [
            .setCrossfaderOpen(true)
        ])
        XCTAssertTrue(engine.tick(at: 10).isEmpty)
    }

    func testInvalidPatternSlotAndSpeedAreIgnored() {
        let engine = TrackingScratchEngine()
        engine.setPattern([false], in: 7)
        engine.setSpeedMultiplier(3)
        engine.selectPattern(7, at: 0)
        _ = engine.setJogTouch(true, on: .A, at: 0)
        XCTAssertTrue(engine.tick(at: 0).isEmpty)
    }
}
