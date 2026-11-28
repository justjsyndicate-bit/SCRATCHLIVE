import XCTest
@testable import SCRATCHLIVE

final class MIDIEventClassifierTests: XCTestCase {
    func testCandidateDeckAJog() {
        XCTAssertEqual(
            MIDIEventClassifier.classify([0xB1, 0x09, 0x40]),
            "CANDIDATE DECK A JOG"
        )
    }

    func testCandidateDeckBScratch() {
        XCTAssertEqual(
            MIDIEventClassifier.classify([0xB2, 0x0A, 0x7F]),
            "CANDIDATE DECK B SCRATCH"
        )
    }

    func testUnknownMessage() {
        XCTAssertEqual(
            MIDIEventClassifier.classify([0x90, 0x3C, 0x7F]),
            "OTHER MIDI"
        )
    }

    func testHexFormatting() {
        XCTAssertEqual(
            MIDIEventClassifier.hex([0xB1, 0x09, 0x40]),
            "B1 09 40"
        )
    }
}
