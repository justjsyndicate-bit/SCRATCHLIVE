import Foundation

func usage() {
    print("""
    SCRATCHLIVE — Core MIDI diagnostic bridge

    Usage:
      scratchlive
      scratchlive --send-note CHANNEL NOTE VELOCITY
      scratchlive --send-cc CHANNEL CC VALUE
      scratchlive --dry-run PATTERN DECK_A_BPM DECK_B_BPM

    Channels are zero-based (0...15); MIDI data values are 0...127.
    Output is sent only to a detected IAC destination.
    No MIDI is transmitted automatically. --dry-run prints simulated actions only.
    """)
}

func parseByte(_ text: String, range: ClosedRange<UInt8>) -> UInt8? {
    guard let value = UInt8(text), range.contains(value) else { return nil }
    return value
}

let controller = MIDIController()

do {
    try controller.start()
    let args = Array(CommandLine.arguments.dropFirst())

    if args.isEmpty {
        print("\nSCRATCHLIVE is monitoring MIDI. Press Ctrl+C to quit.")
        RunLoop.main.run()
    } else if args.count == 4 && args[0] == "--send-note",
              let channel = parseByte(args[1], range: 0...15),
              let note = parseByte(args[2], range: 0...127),
              let velocity = parseByte(args[3], range: 0...127) {
        try controller.sendNote(channel: channel, note: note, velocity: velocity)
    } else if args.count == 4 && args[0] == "--send-cc",
              let channel = parseByte(args[1], range: 0...15),
              let cc = parseByte(args[2], range: 0...127),
              let value = parseByte(args[3], range: 0...127) {
        try controller.sendCC(channel: channel, controller: cc, value: value)
    } else if args.count == 4 && args[0] == "--dry-run",
              let pattern = Int(args[1]),
              let bpmA = Double(args[2]),
              let bpmB = Double(args[3]),
              (1...6).contains(pattern),
              (40.0...300.0).contains(bpmA),
              (40.0...300.0).contains(bpmB) {
        controller.enableTrackingDryRun(patternSlot: pattern, bpmA: bpmA, bpmB: bpmB)
        print("[TRACKING DRY-RUN] Monitoring controller input. Press Ctrl+C to quit.")
        RunLoop.main.run()
    } else {
        usage()
        exit(EXIT_FAILURE)
    }
} catch {
    fputs("SCRATCHLIVE error: \(error)\n", stderr)
    exit(EXIT_FAILURE)
}
