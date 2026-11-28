import Foundation
import CoreMIDI
import CoreFoundation

public final class MIDIController {
    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()
    private var outputPort = MIDIPortRef()
    private var connectedEndpoints = Set<MIDIUniqueID>()
    private var iacDestination: MIDIEndpointRef = 0
    private let trackingEngine = TrackingScratchEngine()
    private let trackingQueue = DispatchQueue(label: "online.crateprep.scratchlive.tracking")
    private var trackingTimer: DispatchSourceTimer?
    private var trackingDryRunEnabled = false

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
        ) { [weak self] packetList, _ in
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
                            self?.trackingQueue.async { [weak self] in
                                self?.processTrackingMessage(message)
                            }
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


    /// Enables local simulation only. Pattern timing is advanced by a continuous
    /// monotonic timer; actions are printed and never sent to IAC.
    public func enableTrackingDryRun(patternSlot: Int, bpmA: Double, bpmB: Double) {
        guard ScratchPatternLibrary.pattern(for: patternSlot) != nil,
              bpmA.isFinite, bpmB.isFinite,
              (40.0...300.0).contains(bpmA), (40.0...300.0).contains(bpmB) else {
            print("[TRACKING] Invalid pattern or BPM. Dry-run remains disabled.")
            return
        }
        trackingQueue.sync {
            trackingEngine.setBPM(bpmA, for: .A)
            trackingEngine.setBPM(bpmB, for: .B)
            trackingEngine.selectPattern(patternSlot, at: ProcessInfo.processInfo.systemUptime)
            trackingDryRunEnabled = true
            startTrackingTimerIfNeeded()
        }
        let name = ScratchPatternLibrary.pattern(for: patternSlot)?.name ?? "Unknown"
        print("[TRACKING DRY-RUN] Pattern \(patternSlot): \(name)")
        print("[TRACKING DRY-RUN] Deck A BPM: \(bpmA), Deck B BPM: \(bpmB)")
        print("[TRACKING DRY-RUN] Continuous 2 ms scheduler enabled; simulated actions only.")
        print("[TRACKING DRY-RUN] No MIDI output is generated.")
    }

    private func startTrackingTimerIfNeeded() {
        guard trackingTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: trackingQueue)
        timer.schedule(deadline: .now(), repeating: .milliseconds(2), leeway: .microseconds(500))
        timer.setEventHandler { [weak self] in
            guard let self, self.trackingDryRunEnabled else { return }
            self.emitTrackingActions(self.trackingEngine.tick(at: ProcessInfo.processInfo.systemUptime))
        }
        trackingTimer = timer
        timer.resume()
    }

    private func processTrackingMessage(_ bytes: [UInt8]) {
        guard trackingDryRunEnabled, bytes.count >= 3 else { return }
        let status = bytes[0]
        let control = bytes[1]
        let value = bytes[2]
        let now = ProcessInfo.processInfo.systemUptime
        var actions: [TrackingScratchAction] = []
        if status == 0x91 && control == 0x08 {
            actions = trackingEngine.setJogTouch(value == 0x7F, on: .A, at: now)
        } else if status == 0x92 && control == 0x08 {
            actions = trackingEngine.setJogTouch(value == 0x7F, on: .B, at: now)
        } else if (status == 0xB1 || status == 0xB2) && control == 0x0A {
            let deck: TrackingDeck = status == 0xB1 ? .A : .B
            // Only the exact direction values captured on this controller are trusted.
            let direction: JogDirection?
            if value == 0x01 { direction = .forward }
            else if value == 0x7F { direction = .backward }
            else { direction = nil }
            if let direction { actions = trackingEngine.handleJog(direction, on: deck, at: now) }
        }
        emitTrackingActions(actions)
    }

    private func emitTrackingActions(_ actions: [TrackingScratchAction]) {
        for action in actions {
            switch action {
            case let .retriggerCue(deck, direction):
                print("[TRACKING DRY-RUN] Would retrigger Cue on Deck \(deck) after \(direction) reversal")
            case let .returnToCue(deck):
                print("[TRACKING DRY-RUN] Would return Deck \(deck) to its Cue point")
            case let .setCrossfaderOpen(deck, open):
                print("[TRACKING DRY-RUN] Would set Deck \(deck) cut gate: \(open ? "OPEN" : "CUT")")
            }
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
