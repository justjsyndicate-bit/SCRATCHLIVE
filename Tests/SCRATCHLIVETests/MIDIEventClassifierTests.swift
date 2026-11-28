import XCTest
@testable import SCRATCHLIVE

final class MIDIEventClassifierTests: XCTestCase {
    func testDeckAJogDirection() {
        XCTAssertEqual(MIDIEventClassifier.classify([0xB1, 0x09, 0x01]), "DECK A JOG FORWARD")
        XCTAssertEqual(MIDIEventClassifier.classify([0xB1, 0x09, 0x7F]), "DECK A JOG BACKWARD")
    }

    func testDeckBJogDirection() {
        XCTAssertEqual(MIDIEventClassifier.classify([0xB2, 0x09, 0x01]), "DECK B JOG FORWARD")
        XCTAssertEqual(MIDIEventClassifier.classify([0xB2, 0x09, 0x7F]), "DECK B JOG BACKWARD")
    }

    func testDeckScratchDirection() {
        XCTAssertEqual(MIDIEventClassifier.classify([0xB1, 0x0A, 0x01]), "DECK A SCRATCH FORWARD")
        XCTAssertEqual(MIDIEventClassifier.classify([0xB1, 0x0A, 0x7F]), "DECK A SCRATCH BACKWARD")
        XCTAssertEqual(MIDIEventClassifier.classify([0xB2, 0x0A, 0x01]), "DECK B SCRATCH FORWARD")
        XCTAssertEqual(MIDIEventClassifier.classify([0xB2, 0x0A, 0x7F]), "DECK B SCRATCH BACKWARD")
    }

    func testJogTouchPressAndRelease() {
        XCTAssertEqual(MIDIEventClassifier.classify([0x91, 0x08, 0x7F]), "DECK A JOG TOUCH PRESSED")
        XCTAssertEqual(MIDIEventClassifier.classify([0x91, 0x08, 0x00]), "DECK A JOG TOUCH RELEASED")
        XCTAssertEqual(MIDIEventClassifier.classify([0x92, 0x08, 0x7F]), "DECK B JOG TOUCH PRESSED")
        XCTAssertEqual(MIDIEventClassifier.classify([0x92, 0x08, 0x00]), "DECK B JOG TOUCH RELEASED")
    }

    func testCrossfaderMSBAndLSB() {
        XCTAssertEqual(MIDIEventClassifier.classify([0xB0, 0x00, 0x40]), "CROSSFADER MSB (XFADER / CC 0)")
        XCTAssertEqual(MIDIEventClassifier.classify([0xB0, 0x20, 0x00]), "CROSSFADER LSB (XFADER_LSB / CC 32)")
    }

    func testSplitsConcatenatedMIDIChannelMessages() {
        let messages = MIDIEventClassifier.messages(in: [
            0xB1, 0x09, 0x01,
            0xB2, 0x0A, 0x7F
        ])
        XCTAssertEqual(messages, [
            [0xB1, 0x09, 0x01],
            [0xB2, 0x0A, 0x7F]
        ])
    }

    func testUnknownMessage() {
        XCTAssertEqual(MIDIEventClassifier.classify([0x90, 0x3C, 0x7F]), "OTHER MIDI")
    }

    func testHexFormatting() {
        XCTAssertEqual(MIDIEventClassifier.hex([0xB1, 0x09, 0x40]), "B1 09 40")
    }
}
