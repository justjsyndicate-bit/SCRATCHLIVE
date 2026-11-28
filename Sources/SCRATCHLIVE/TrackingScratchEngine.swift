import Foundation

public enum TrackingDeck: Hashable {
    case A
    case B
    public var opposite: TrackingDeck { self == .A ? .B : .A }
}

public enum JogDirection: Equatable {
    case forward
    case backward
}

public enum ScratchTechnique: String, CaseIterable, Equatable {
    case baby, transformer, chirp, flareOneClick, flareTwoClick, crab
}

public struct ScratchPatternDefinition: Equatable {
    public let slot: Int
    public let name: String
    public let technique: ScratchTechnique
    /// Sixteen rhythmic gates; true means audible/open, false means cut/closed.
    public let steps: [Bool]

    public init(slot: Int, name: String, technique: ScratchTechnique, steps: [Bool]) {
        precondition((1...6).contains(slot))
        precondition(steps.count == 16)
        self.slot = slot
        self.name = name
        self.technique = technique
        self.steps = steps
    }
}

/// Starter patterns inspired by common scratch-fader techniques.
/// These are original, editable approximations — NOT the unpublished proprietary
/// timing data for the six DDJ-REV1 Tracking Scratch pad patterns.
public enum ScratchPatternLibrary {
    public static let all: [ScratchPatternDefinition] = [
        .init(slot: 1, name: "Baby / Open", technique: .baby,
              steps: Array(repeating: true, count: 16)),
        .init(slot: 2, name: "Transformer", technique: .transformer,
              steps: [true,true,false,false,true,true,false,false,true,true,false,false,true,true,false,false]),
        .init(slot: 3, name: "Chirp", technique: .chirp,
              steps: [true,true,true,false,true,true,true,false,true,true,true,false,true,true,true,false]),
        .init(slot: 4, name: "1-Click Flare", technique: .flareOneClick,
              steps: [true,false,true,true,true,false,true,true,true,false,true,true,true,false,true,true]),
        .init(slot: 5, name: "2-Click Flare", technique: .flareTwoClick,
              steps: [true,false,true,false,true,true,true,false,true,false,true,false,true,true,true,false]),
        .init(slot: 6, name: "Crab Roll", technique: .crab,
              steps: [true,false,false,true,false,false,true,false,true,false,false,true,false,false,true,false])
    ]

    public static func pattern(for slot: Int) -> ScratchPatternDefinition? {
        all.first { $0.slot == slot }
    }
}

public enum TrackingScratchAction: Equatable {
    case retriggerCue(deck: TrackingDeck, direction: JogDirection)
    case returnToCue(deck: TrackingDeck)
    /// Abstract gate state for the opposite deck. This is dry-run output only.
    case setCrossfaderOpen(deck: TrackingDeck, open: Bool)
}

/// Deterministic dry-run model. Feed captured jog/touch events and BPM values.
/// It has no MIDI output and never guesses BPM. Each deck has independent state.
public final class TrackingScratchEngine {
    private struct DeckState {
        var touched = false
        var lastDirection: JogDirection?
        var active = false
        var nextStepTime: TimeInterval?
        var stepIndex = 0
        var lastFaderOpen: Bool?
    }

    private var states: [TrackingDeck: DeckState] = [.A: DeckState(), .B: DeckState()]
    private var bpm: [TrackingDeck: Double] = [:]
    private var patterns: [Int: ScratchPatternDefinition] =
        Dictionary(uniqueKeysWithValues: ScratchPatternLibrary.all.map { ($0.slot, $0) })
    private var selectedPattern: Int?
    private var speedMultiplier = 1.0

    public init() {}

    /// BPM is supplied by a future verified source. Invalid values clear that deck.
    public func setBPM(_ value: Double?, for deck: TrackingDeck) {
        guard let value, value.isFinite, (40.0...300.0).contains(value) else {
            bpm.removeValue(forKey: deck)
            return
        }
        bpm[deck] = value
    }

    /// Replace a starter/custom pattern in slot 1...6 (16 steps required).
    public func setPattern(_ steps: [Bool], in slot: Int) {
        guard (1...6).contains(slot), steps.count == 16,
              let starter = ScratchPatternLibrary.pattern(for: slot) else { return }
        patterns[slot] = ScratchPatternDefinition(
            slot: slot, name: starter.name, technique: starter.technique, steps: steps
        )
        if selectedPattern == slot { resetClocks() }
    }

    /// Selecting the same slot again toggles it off, matching the REV1 interaction.
    public func selectPattern(_ slot: Int?, at time: TimeInterval = 0) {
        if let slot, !(1...6).contains(slot) { return }
        selectedPattern = (selectedPattern == slot && slot != nil) ? nil : slot
        resetClocks()
        if selectedPattern != nil {
            for deck in [TrackingDeck.A, .B] where states[deck]?.active == true {
                scheduleFirstStep(for: deck, at: time)
            }
        }
    }

    /// Half/double speed is supported only for pattern slots 3, 4 and 5.
    public func setSpeedMultiplier(_ multiplier: Double, at time: TimeInterval = 0) {
        guard [0.5, 1.0, 2.0].contains(multiplier) else { return }
        guard let slot = selectedPattern, (3...5).contains(slot) else { return }
        speedMultiplier = multiplier
        resetClocks(keepSpeed: true)
        for deck in [TrackingDeck.A, .B] where states[deck]?.active == true {
            scheduleFirstStep(for: deck, at: time)
        }
    }

    public func setJogTouch(_ isTouched: Bool, on deck: TrackingDeck,
                            at time: TimeInterval) -> [TrackingScratchAction] {
        var state = states[deck] ?? DeckState()
        // Ignore duplicate MIDI touch messages; they must not restart an active
        // scratch clock or clear its direction/fader state.
        guard state.touched != isTouched else { return [] }
        if isTouched {
            state.touched = true
            state.active = false
            state.lastDirection = nil
            state.stepIndex = 0
            state.nextStepTime = nil
            state.lastFaderOpen = nil
            states[deck] = state
            return []
        }

        let wasActive = state.active
        state.touched = false
        state.active = false
        state.lastDirection = nil
        state.nextStepTime = nil
        state.stepIndex = 0
        let shouldRestoreOpenGate = state.lastFaderOpen != true
        state.lastFaderOpen = true
        states[deck] = state
        guard wasActive else { return [] }
        var actions: [TrackingScratchAction] = [.returnToCue(deck: deck)]
        if shouldRestoreOpenGate {
            actions.append(.setCrossfaderOpen(deck: deck.opposite, open: true))
        }
        return actions
    }

    /// Jog reversal retriggers Cue. First movement starts a scratch but does not
    /// emit a duplicate Cue; platter release also returns to Cue.
    public func handleJog(_ direction: JogDirection, on deck: TrackingDeck,
                          at time: TimeInterval = 0) -> [TrackingScratchAction] {
        var state = states[deck] ?? DeckState()
        guard state.touched else { return [] }
        var actions: [TrackingScratchAction] = []
        if let previous = state.lastDirection, previous != direction {
            actions.append(.retriggerCue(deck: deck, direction: direction))
        }
        state.lastDirection = direction
        state.active = true
        states[deck] = state
        if selectedPattern != nil && state.nextStepTime == nil {
            scheduleFirstStep(for: deck, at: time)
        }
        return actions
    }

    /// Advance each active deck's pattern clock. Timing uses the opposite deck BPM.
    public func tick(at time: TimeInterval) -> [TrackingScratchAction] {
        guard let slot = selectedPattern, let pattern = patterns[slot] else { return [] }
        var actions: [TrackingScratchAction] = []
        for deck in [TrackingDeck.A, .B] {
            guard var state = states[deck], state.active,
                  let oppositeBPM = bpm[deck.opposite] else { continue }
            if state.nextStepTime == nil { state.nextStepTime = time }
            let stepDuration = (60.0 / oppositeBPM) / 4.0 / speedMultiplier
            guard stepDuration.isFinite, stepDuration > 0,
                  let due = state.nextStepTime, due <= time else {
                states[deck] = state
                continue
            }

            // Skip stale intermediate gates if the scheduler wakes late. Emitting
            // a burst of old OPEN/CUT states is unsafe and cannot be heard anyway.
            // Preserve the original clock phase while selecting the latest due step.
            let dueStepsDouble = floor((time - due) / stepDuration) + 1
            guard dueStepsDouble.isFinite, dueStepsDouble >= 1,
                  dueStepsDouble < Double(Int.max) else {
                states[deck] = state
                continue
            }
            let dueSteps = Int(dueStepsDouble)
            let stepCount = pattern.steps.count
            let latestOffset = (dueSteps - 1) % stepCount
            let latestStepIndex = (state.stepIndex + latestOffset) % stepCount
            let open = pattern.steps[latestStepIndex]
            if state.lastFaderOpen != open {
                actions.append(.setCrossfaderOpen(deck: deck.opposite, open: open))
                state.lastFaderOpen = open
            }
            state.stepIndex = (state.stepIndex + (dueSteps % stepCount)) % stepCount
            state.nextStepTime = due + Double(dueSteps) * stepDuration
            states[deck] = state
        }
        return actions
    }

    public func stop(_ deck: TrackingDeck) -> [TrackingScratchAction] {
        var state = states[deck] ?? DeckState()
        state = DeckState()
        states[deck] = state
        return [.setCrossfaderOpen(deck: deck.opposite, open: true)]
    }

    public func stopAll() -> [TrackingScratchAction] {
        stop(.A) + stop(.B)
    }

    private func scheduleFirstStep(for deck: TrackingDeck, at time: TimeInterval) {
        guard selectedPattern != nil else { return }
        var state = states[deck] ?? DeckState()
        state.nextStepTime = time
        state.stepIndex = 0
        state.lastFaderOpen = nil
        states[deck] = state
    }

    private func resetClocks(keepSpeed: Bool = false) {
        for deck in [TrackingDeck.A, .B] {
            var state = states[deck] ?? DeckState()
            state.nextStepTime = nil
            state.stepIndex = 0
            state.lastFaderOpen = nil
            states[deck] = state
        }
        if !keepSpeed { speedMultiplier = 1.0 }
    }
}
