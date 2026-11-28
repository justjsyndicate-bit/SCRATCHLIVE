import Foundation

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
    print("PASS: \(message)")
}

check(ScratchPatternLibrary.all.count == 6, "six starter patterns are registered")
check(ScratchPatternLibrary.all.allSatisfy { $0.steps.count == 16 }, "all patterns contain 16 steps")

do {
    let engine = TrackingScratchEngine()
    engine.setBPM(120, for: .B)
    engine.selectPattern(2, at: 0)
    _ = engine.setJogTouch(true, on: .A, at: 0)
    _ = engine.handleJog(.forward, on: .A, at: 0)
    check(engine.tick(at: 0) == [.setCrossfaderOpen(deck: .B, open: true)], "first pattern step opens opposite deck")
    check(engine.tick(at: 0.124).isEmpty, "no step fires before 125 ms")
    check(engine.setJogTouch(true, on: .A, at: 0.10).isEmpty, "duplicate touch-down is ignored")
    check(engine.tick(at: 0.25) == [.setCrossfaderOpen(deck: .B, open: false)], "second due transition cuts at 250 ms")
}

do {
    let engine = TrackingScratchEngine()
    engine.setBPM(120, for: .B)
    engine.selectPattern(2, at: 0)
    _ = engine.setJogTouch(true, on: .A, at: 0)
    _ = engine.handleJog(.forward, on: .A, at: 0)
    check(engine.tick(at: 0.50) == [.setCrossfaderOpen(deck: .B, open: true)], "late tick skips stale transitions without catch-up burst")
    check(engine.tick(at: 0.501).isEmpty, "late tick preserves scheduler phase")
}

do {
    let engine = TrackingScratchEngine()
    engine.setBPM(120, for: .B)
    engine.selectPattern(2, at: 0)
    _ = engine.setJogTouch(true, on: .A, at: 0)
    _ = engine.handleJog(.forward, on: .A, at: 0)
    _ = engine.tick(at: 0)
    check(engine.tick(at: 0.25) == [.setCrossfaderOpen(deck: .B, open: false)], "CUT state is reached")
    check(engine.setJogTouch(false, on: .A, at: 0.30) == [
        .returnToCue(deck: .A),
        .setCrossfaderOpen(deck: .B, open: true)
    ], "release returns Cue and restores OPEN after CUT")
    check(engine.setJogTouch(false, on: .A, at: 0.31).isEmpty, "duplicate release is ignored")
    check(engine.tick(at: 1.0).isEmpty, "pattern stops after platter release")
}

do {
    let engine = TrackingScratchEngine()
    _ = engine.setJogTouch(true, on: .A, at: 0)
    _ = engine.handleJog(.forward, on: .A, at: 0.01)
    check(engine.handleJog(.backward, on: .A, at: 0.02) == [
        .retriggerCue(deck: .A, direction: .backward)
    ], "direction reversal retriggers Cue")
    check(engine.handleJog(.forward, on: .A, at: 0.03) == [
        .retriggerCue(deck: .A, direction: .forward)
    ], "reverse direction change retriggers Cue")
}

print("SCRATCHLIVE engine smoke tests: ALL PASSED")
