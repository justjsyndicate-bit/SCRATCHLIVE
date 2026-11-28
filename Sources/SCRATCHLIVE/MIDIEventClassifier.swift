import Foundation

/// Diagnostic labels for candidate Inpulse 300 / MK2 MIDI messages.
/// These values are hints only; confirm raw messages on the actual unit.
public enum MIDIEventClassifier {
    public static func classify(_ bytes: [UInt8]) -> String {
        guard bytes.count >= 2 else { return "SHORT MIDI MESSAGE" }

        let status = bytes[0]
        let data1 = bytes[1]

        switch (status, data1) {
        case (0xB1, 0x09): return "CANDIDATE DECK A JOG"
        case (0xB1, 0x0A): return "CANDIDATE DECK A SCRATCH"
        case (0x91, 0x08): return "CANDIDATE DECK A JOG TOUCH"
        case (0xB2, 0x09): return "CANDIDATE DECK B JOG"
        case (0xB2, 0x0A): return "CANDIDATE DECK B SCRATCH"
        case (0x92, 0x08): return "CANDIDATE DECK B JOG TOUCH"
        default: return "OTHER MIDI"
        }
    }

    public static func hex(_ bytes: [UInt8]) -> String {
        bytes.map { String(format: "%02X", $0) }.joined(separator: " ")
    }
}
