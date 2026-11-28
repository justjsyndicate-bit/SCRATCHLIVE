import Foundation
import CoreMIDI
import CoreFoundation

public final class MIDIController {
    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()
    private var outputPort = MIDIPortRef()
    private var connectedEndpoints = Set<MIDIUniqueID>()
    private var iacDestination: MIDIEndpointRef = 0

    public init() {}

    public func start() throws {
        let clientStatus = MIDIClientCreate(
            "SCRATCHLIVE" as CFString,
            { notification, refCon in
                guard let refCon else { return }
                let controller = Unmanaged<MIDIController>
                    .fromOpaque(refCon).takeUnretainedValue()
                controller.handle(notification: notification.pointee)
            },
            Unmanaged.passUnretained(self).toOpaque(),
            &client
        )
        guard clientStatus == noErr else {
            throw MIDIError.coreMIDI("MIDIClientCreate", clientStatus)
        }

        let inputStatus = MIDIInputPortCreateWithBlock(
            client, "SCRATCHLIVE Input" as CFString, &inputPort
        ) { packetList, _ in
            let packetCount = Int(packetList.pointee.numPackets)
            var packet = packetList.pointee.packet

            for _ in 0..<packetCount {
                let length = Int(packet.length)
                let bytes = withUnsafeBytes(of: packet.data) {
                    Array($0.prefix(length))
                }
                if !bytes.isEmpty {
                    let messages = MIDIEventClassifier.messages(in: bytes)
                    if messages.isEmpty {
                        print("[MIDI IN] UNPARSED: \(MIDIEventClassifier.hex(bytes))")
                    } else {
                        for message in messages {
                            let label = MIDIEventClassifier.classify(message)
                            print("[MIDI IN] \(label): \(MIDIEventClassifier.hex(message))")
                        }
                    }
                }
                packet = MIDIPacketNext(&packet).pointee
            }
        }
        guard inputStatus == noErr else {
            throw MIDIError.coreMIDI("MIDIInputPortCreateWithBlock", inputStatus)
        }

        let outputStatus = MIDIOutputPortCreate(
            client, "SCRATCHLIVE Output" as CFString, &outputPort
        )
        guard outputStatus == noErr else {
            throw MIDIError.coreMIDI("MIDIOutputPortCreate", outputStatus)
        }

        enumerateEndpoints()
    }

    private func handle(notification: MIDINotification) {
        switch notification.messageID {
        case .msgSetupChanged, .msgObjectAdded, .msgObjectRemoved:
            print("\\n[MIDI] Device configuration changed; refreshing endpoints.")
            enumerateEndpoints()
        default:
            break
        }
    }

    public func enumerateEndpoints() {
        print("\\n--- MIDI SOURCES ---")
        let sourceCount = MIDIGetNumberOfSources()
        var currentEndpointIDs = Set<MIDIUniqueID>()

        if sourceCount == 0 { print("(none)") }

        for index in 0..<sourceCount {
            let endpoint = MIDIGetSource(index)
            let endpointID = Self.uniqueID(of: endpoint)
            currentEndpointIDs.insert(endpointID)
            let name = Self.name(of: endpoint)
            print("[SOURCE \(index)] \(name)")

            if endpointID != 0 && !connectedEndpoints.contains(endpointID) {
                let status = MIDIPortConnectSource(inputPort, endpoint, nil)
                if status == noErr {
                    connectedEndpoints.insert(endpointID)
                } else {
                    print("  Connection failed: \(status)")
                }
            }
        }
        connectedEndpoints.formIntersection(currentEndpointIDs)

        print("\\n--- MIDI DESTINATIONS ---")
        let destinationCount = MIDIGetNumberOfDestinations()
        var discoveredIAC: MIDIEndpointRef = 0
        if destinationCount == 0 { print("(none)") }

        for index in 0..<destinationCount {
            let endpoint = MIDIGetDestination(index)
            let name = Self.name(of: endpoint)
            print("[DESTINATION \(index)] \(name)")
            if discoveredIAC == 0 &&
                (name.localizedCaseInsensitiveContains("IAC") ||
                 name.localizedCaseInsensitiveContains("Bus 1")) {
                discoveredIAC = endpoint
            }
        }

        iacDestination = discoveredIAC
        if iacDestination == 0 {
            print("\\nIAC destination not detected. Enable IAC Driver in Audio MIDI Setup.")
        } else {
            print("\\nIAC destination selected: \(Self.name(of: iacDestination))")
        }
    }

    public func sendNote(channel: UInt8, note: UInt8, velocity: UInt8) throws {
        try send([
            0x90 | (channel & 0x0F),
            note & 0x7F,
            velocity & 0x7F
        ])
    }

    public func sendCC(channel: UInt8, controller: UInt8, value: UInt8) throws {
        try send([
            0xB0 | (channel & 0x0F),
            controller & 0x7F,
            value & 0x7F
        ])
    }

    private func send(_ bytes: [UInt8]) throws {
        guard iacDestination != 0 else {
            throw MIDIError.iacUnavailable
        }

        var packetList = MIDIPacketList()
        let first = MIDIPacketListInit(&packetList)

        let result = bytes.withUnsafeBufferPointer { buffer -> UnsafeMutablePointer<MIDIPacket>? in
            guard let base = buffer.baseAddress else { return nil }
            return MIDIPacketListAdd(
                &packetList, 1024, first, 0,
                buffer.count, base
            )
        }

        guard result != nil else { throw MIDIError.packetCreationFailed }

        let status = MIDISend(outputPort, iacDestination, &packetList)
        guard status == noErr else {
            throw MIDIError.coreMIDI("MIDISend", status)
        }
        print("[MIDI OUT] \(MIDIEventClassifier.hex(bytes))")
    }

    private static func uniqueID(of endpoint: MIDIObjectRef) -> MIDIUniqueID {
        var value: Int32 = 0
        let status = MIDIObjectGetIntegerProperty(
            endpoint, kMIDIPropertyUniqueID, &value
        )
        return status == noErr ? value : 0
    }

    private static func name(of endpoint: MIDIObjectRef) -> String {
        var value: Unmanaged<CFString>?
        let status = MIDIObjectGetStringProperty(
            endpoint, kMIDIPropertyName, &value
        )
        guard status == noErr, let value else { return "Unnamed MIDI endpoint" }
        return value.takeRetainedValue() as String
    }
}

public enum MIDIError: Error, CustomStringConvertible {
    case coreMIDI(String, OSStatus)
    case iacUnavailable
    case packetCreationFailed

    public var description: String {
        switch self {
        case let .coreMIDI(operation, status):
            return "\(operation) failed with Core MIDI status \(status)"
        case .iacUnavailable:
            return "IAC destination unavailable. Enable IAC Driver in Audio MIDI Setup."
        case .packetCreationFailed:
            return "Could not create MIDI packet."
        }
    }
}
