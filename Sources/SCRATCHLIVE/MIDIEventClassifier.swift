import Foundation

/// Diagnostic labels for candidate Hercules DJControl Inpulse 300 MK2 messages.
/// Candidate mappings must still be verified on the physical controller.
public enum MIDIEventClassifier {
    /// Splits a Core MIDI packet's byte stream into individual MIDI messages.
    /// Supports channel-voice messages, common system messages, running status,
    /// real-time bytes, and safely skips SysEx payloads.
    public static func messages(in bytes: [UInt8]) -> [[UInt8]] {
        var result: [[UInt8]] = []
        var runningStatus: UInt8?
        var currentStatus: UInt8?
        var data: [UInt8] = []
        var expectedDataCount = 0
        var inSysEx = false

        for byte in bytes {
            // MIDI real-time messages may appear between bytes of another message.
            if byte >= 0xF8 {
                result.append([byte])
                continue
            }

            if inSysEx {
                if byte == 0xF7 { inSysEx = false }
                continue
            }

            if byte == 0xF0 {
                inSysEx = true
                runningStatus = nil
                currentStatus = nil
                data.removeAll(keepingCapacity: true)
                continue
            }

            if byte == 0xF7 {
                runningStatus = nil
                currentStatus = nil
                data.removeAll(keepingCapacity: true)
                continue
            }

            if byte & 0x80 != 0 {
                data.removeAll(keepingCapacity: true)
                currentStatus = byte

                if byte < 0xF0 {
                    runningStatus = byte
                    let kind = byte & 0xF0
                    expectedDataCount = (kind == 0xC0 || kind == 0xD0) ? 1 : 2
                } else {
                    runningStatus = nil
                    switch byte {
                    case 0xF1, 0xF3: expectedDataCount = 1
                    case 0xF2: expectedDataCount = 2
                    default: expectedDataCount = 0
                    }
                }

                if expectedDataCount == 0 {
                    result.append([byte])
                    currentStatus = nil
                }
                continue
            }

            if currentStatus == nil, let runningStatus {
                currentStatus = runningStatus
                let kind = runningStatus & 0xF0
                expectedDataCount = (kind == 0xC0 || kind == 0xD0) ? 1 : 2
            }

            guard currentStatus != nil else { continue }
            data.append(byte)

            if data.count == expectedDataCount, let status = currentStatus {
                result.append([status] + data)
                data.removeAll(keepingCapacity: true)
                if status < 0xF0 {
                    currentStatus = runningStatus
                } else {
                    currentStatus = nil
                }
            }
        }

        return result
    }

    public static func classify(_ bytes: [UInt8]) -> String {
        guard let status = bytes.first else { return "EMPTY MIDI MESSAGE" }
        guard bytes.count >= 2 else { return "SYSTEM / SHORT MIDI MESSAGE" }

        let data1 = bytes[1]
        let value = bytes.count >= 3 ? bytes[2] : nil

        // The user's hardware test established these relative encoder values:
        // 0x01 = forward, 0x7F = backward.
        if status == 0xB1 && data1 == 0x09 {
            if value == 0x01 { return "DECK A JOG FORWARD" }
            if value == 0x7F { return "DECK A JOG BACKWARD" }
            return "DECK A JOG (OTHER VALUE)"
        }
        if status == 0xB2 && data1 == 0x09 {
            if value == 0x01 { return "DECK B JOG FORWARD" }
            if value == 0x7F { return "DECK B JOG BACKWARD" }
            return "DECK B JOG (OTHER VALUE)"
        }
        if status == 0xB1 && data1 == 0x0A {
            if value == 0x01 { return "DECK A SCRATCH FORWARD" }
            if value == 0x7F { return "DECK A SCRATCH BACKWARD" }
            return "DECK A SCRATCH (OTHER VALUE)"
        }
        if status == 0xB2 && data1 == 0x0A {
            if value == 0x01 { return "DECK B SCRATCH FORWARD" }
            if value == 0x7F { return "DECK B SCRATCH BACKWARD" }
            return "DECK B SCRATCH (OTHER VALUE)"
        }

        switch (status, data1) {
        case (0xB0, 0x00): return "CROSSFADER MSB (XFADER / CC 0)"
        case (0xB0, 0x20): return "CROSSFADER LSB (XFADER_LSB / CC 32)"
        case (0x91, 0x08):
            return value == 0x7F ? "DECK A JOG TOUCH PRESSED" : value == 0 ? "DECK A JOG TOUCH RELEASED" : "DECK A JOG TOUCH (OTHER VALUE)"
        case (0x92, 0x08):
            return value == 0x7F ? "DECK B JOG TOUCH PRESSED" : value == 0 ? "DECK B JOG TOUCH RELEASED" : "DECK B JOG TOUCH (OTHER VALUE)"
        default: return "OTHER MIDI"
        }
    }

    public static func hex(_ bytes: [UInt8]) -> String {
        bytes.map { String(format: "%02X", $0) }.joined(separator: " ")
    }
}
