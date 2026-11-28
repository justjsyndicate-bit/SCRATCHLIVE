# Local validation checklist

Target: 2017 Intel MacBook 12-inch, 8 GB RAM, macOS Ventura 13.7.x, Serato DJ Pro, Hercules DJControl Inpulse 300 MK2.

## Safety preparation
- Use stable power and close unnecessary audio applications.
- Back up Serato MIDI mappings/preferences.
- Keep master output muted or headphones at low level for mapping tests.
- Do not run live MIDI output during engine validation.

## A — Hardware input
1. Connect the Hercules and run ./build/scratchlive from the repository root.
2. Confirm Hercules and IAC endpoints appear.
3. Touch/release both jogwheels and move each forward/backward.
4. Confirm observed messages match docs/HARDWARE-MIDI-MAP.md.
5. Repeat with Serato open. Stop if either application loses controller access or Serato becomes unstable.

## B — Build and unit tests
1. Run bash Scripts/build-local.sh on the target Mac.
2. Run `bash Scripts/test-engine.sh` for the standalone Foundation-only engine checks (works with the existing Command Line Tools toolchain). 3. Run `swift test` using full Xcode (the Command Line Tools-only setup on the target Mac currently cannot resolve PlatformPath).
3. Record compiler/test output and commit SHA.
4. Do not mark tests passed unless the complete suite exits successfully.

## C — Continuous dry-run scheduler
1. Use the actual BPM displayed by Serato for both decks.
2. Start ./build/scratchlive --dry-run 4 120 126, replacing values with actual BPMs.
3. Touch Deck A and move forward, then backward; keep the platter touched briefly without moving it. Confirm gate events continue without additional jog packets.
4. Release Deck A. Confirm the pattern stops and the opposite deck gate returns OPEN.
5. Repeat on Deck B.
6. Test slots 1–6. Slots 3–5 support half/double speed in the engine model; the current CLI exposes normal speed only.
7. Expected step interval: 60 / oppositeDeckBPM / 4 / speedMultiplier seconds.
8. Let each pattern run for at least 60 seconds; inspect for catch-up bursts, drift, stuck CUT state or CPU/audio issues.
9. Confirm no [MIDI OUT] lines appear. Duplicate touch-down packets must not reset the clock, and a late scheduler wake must not replay stale OPEN/CUT states as a burst.

## D — IAC loopback only
1. Open Audio MIDI Setup → Window → Show MIDI Studio.
2. Enable IAC Driver and confirm Bus 1 is online.
3. Send a deliberate test Note/CC only when Serato is closed or the receiving target is harmless.
4. With Serato closed, verify a note-on and note-off pair using:
   `./build/scratchlive --send-note 0 60 100`
   `./build/scratchlive --send-note 0 60 0`
   These commands send to the selected IAC destination only when explicitly invoked.
5. Verify the event in a MIDI monitor before assigning it in Serato.
6. Never map unknown CCs to master output or an active crossfader during performance.

## E — Serato mapping (manual, not automatic)
1. Confirm Serato sees the IAC port.
2. Back up current mappings.
3. Map one harmless Cue action and verify note-on/note-off semantics.
4. Test a software fader mapping at low volume only after Cue mapping is confirmed.
5. Record exact channel, message type, controller/note, value and target action.
6. Restore mappings if any unexpected action occurs.

## Evidence required before live output
- Successful full test suite on target Mac.
- 60-second scheduler timing logs for both decks and multiple BPM pairs.
- Verified release/stop safety on both decks.
- Serato simultaneous-input coexistence confirmed.
- Exact Cue and software fader IAC mappings confirmed.
- Documented, reliable BPM source for both decks.
- Separate explicit live-output arm/disarm and panic test.

## Stop conditions
Stop immediately if Serato disconnects, audio crackles/drops, MIDI values stick, an unexpected deck starts/stops, or master output/fader changes unexpectedly. Disable IAC output and return to dry-run.
