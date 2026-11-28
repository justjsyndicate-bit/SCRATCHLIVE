import Foundation

public enum TrackingDeck: Equatable {
    case A
    case B
    public var opposite: TrackingDeck { self == .A ? .B : .A }
}

public enum JogDirection: Equatable {
    case forward
    case backward
}

public enum TrackingScratchAction: Equatable {
    case retriggerCue(deck: TrackingDeck, direction: JogDirection)
    case setCrossfaderOpen(Bool)
}

/// Deterministic dry-run engine. Pattern steps must be supplied by the caller:
/// the public Serato guide does not publish the exact six pattern definitions.
public final class TrackingScratchEngine {
    private struct Pattern { let steps: [Bool] }

    private var touchedDecks = Set<TrackingDeck>()
    private var bpm: [TrackingDeck: Double] = [.A: 120, .B: 120]
    private var patterns: [Int: Pattern] = [:]
    private var selectedPattern: Int?
    private var speedMultiplier = 1.0
    private var activeDeck: TrackingDeck?
    private var nextStepTime: TimeInterval?
    private var stepIndex = 0
    private var lastFaderOpen: Bool?

    public init() {}

    /// The active deck's pattern clock uses the opposite deck's BPM.
    public func setBPM(_ value: Double, for deck: TrackingDeck) {
        guard value.isFinite, (30.0...300.0).contains(value) else { return }
        bpm[deck] = value
    }

    /// Register a custom pattern in slot 1...6. true = open, false = cut.
    public func setPattern(_ steps: [Bool], in slot: Int) {
        guard (1...6).contains(slot), !steps.isEmpty else { return }
        patterns[slot] = Pattern(steps: steps)
        if selectedPattern == slot {
            stepIndex = 0
            nextStepTime = nil
        }
    }

    public func selectPattern(_ slot: Int?, at time: TimeInterval) {
        if let slot, !(1...6).contains(slot) { return }
        selectedPattern = slot
        stepIndex = 0
        nextStepTime = nil
        lastFaderOpen = nil
        if slot == nil { activeDeck = nil }
        else if let deck = activeDeck, touchedDecks.contains(deck) {
            scheduleFirstStep(at: time)
        }
    }

    /// 0.5 = half speed, 1 = normal, 2 = double speed.
    public func setSpeedMultiplier(_ multiplier: Double) {
        guard [0.5, 1.0, 2.0].contains(multiplier) else { return }
        speedMultiplier = multiplier
        nextStepTime = nil
    }

    public func setJogTouch(_ isTouched: Bool, on deck: TrackingDeck, at time: TimeInterval) -> [TrackingScratchAction] {
        if isTouched {
            touchedDecks.insert(deck)
            activeDeck = deck
            stepIndex = 0
            nextStepTime = nil
            if selectedPattern != nil { scheduleFirstStep(at: time) }
            return []
        }

        touchedDecks.remove(deck)
        guard activeDeck == deck else { return [] }
        activeDeck = nil
        nextStepTime = nil
        stepIndex = 0
        lastFaderOpen = true
        return [.setCrossfaderOpen(true)]
    }

    /// Jog movement retriggers Cue on the touched deck; no MIDI is transmitted.
    public func handleJog(_ direction: JogDirection, on deck: TrackingDeck) -> [TrackingScratchAction] {
        guard touchedDecks.contains(deck) else { return [] }
        activeDeck = deck
        return [.retriggerCue(deck: deck, direction: direction)]
    }

    /// Advance the pattern clock and return abstract fader actions.
    public func tick(at time: TimeInterval) -> [TrackingScratchAction] {
        guard let deck = activeDeck,
              touchedDecks.contains(deck),
              let slot = selectedPattern,
              let pattern = patterns[slot],
              !pattern.steps.isEmpty else { return [] }

        if nextStepTime == nil { scheduleFirstStep(at: time) }

        var actions: [TrackingScratchAction] = []
        var iterations = 0
        while let due = nextStepTime, due <= time, iterations < 128 {
            let open = pattern.steps[stepIndex]
            if lastFaderOpen != open {
                actions.append(.setCrossfaderOpen(open))
                lastFaderOpen = open
            }
            stepIndex = (stepIndex + 1) % pattern.steps.count
            nextStepTime = due + stepDuration(for: deck, stepCount: pattern.steps.count)
            iterations += 1
        }
        return actions
    }

    private func scheduleFirstStep(at time: TimeInterval) {
        guard let slot = selectedPattern, let pattern = patterns[slot], !pattern.steps.isEmpty else { return }
        stepIndex = 0
        nextStepTime = time
        lastFaderOpen = nil
    }

    private func stepDuration(for activeDeck: TrackingDeck, stepCount: Int) -> TimeInterval {
        let oppositeBPM = bpm[activeDeck.opposite] ?? 120
        return (60.0 / oppositeBPM) / Double(stepCount) / speedMultiplier
    }
}
