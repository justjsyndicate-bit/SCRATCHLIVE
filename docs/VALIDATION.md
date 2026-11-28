# Local validation checklist

Target: Intel MacBook 12-inch (2017), 8 GB RAM, macOS Ventura 13, Serato DJ Pro, Hercules DJControl Inpulse 300 MK2.

## Preparation
- Use a stable power supply.
- Close other audio applications.
- Back up Serato MIDI mappings and preferences.
- Do not test while performing or with speakers at high volume.
- Start with headphones at a low level.

## Test A — Input discovery
1. Connect the Hercules.
2. Run `swift run scratchlive`.
3. Confirm the controller appears under MIDI SOURCES.
4. Move the left and right jogwheels slowly.
5. Touch and release each jogwheel.
6. Save the complete terminal output, including raw hex messages.

## Test B — Serato coexistence
1. Keep SCRATCHLIVE running.
2. Open Serato DJ Pro.
3. Repeat jog and touch tests.
4. Check whether SCRATCHLIVE continues receiving events and whether Serato remains responsive.
5. If Serato loses controller functionality, stop and do not attempt workarounds that intercept or seize its device.

## Test C — IAC
1. Open Audio MIDI Setup → Window → Show MIDI Studio.
2. Open IAC Driver and enable Device is online.
3. Run `swift run scratchlive --send-note 0 60 127`, then send velocity 0.
4. Use a MIDI monitor to confirm the bytes arrive on the IAC bus.
5. Run `swift run scratchlive --send-cc 0 16 0` and then value 127.
6. Do not map unknown CC data to a live master output control.

## Test D — Serato mapping
1. Open Serato's MIDI settings and enable the IAC port if available.
2. Use MIDI Assign mode to map a harmless Hot Cue control.
3. Test the Note on/off pair.
4. Only after that succeeds, test a suitable software fader mapping at low volume.
5. Restore the original mapping after testing if needed.

## Test E — Tracking Scratch dry-run

1. Build using `Scripts/build-local.sh` if SwiftPM cannot resolve the local SDK.
2. Obtain the current BPM shown by Serato for each deck.
3. Start `./build/scratchlive --dry-run 4 120 126` using the actual BPM values.
4. Touch Deck A, move the jog forward/backward, then release. Repeat on Deck B.
5. Confirm that logs show Cue retrigger only on direction reversal and return-to-Cue on release.
6. Confirm that gate events are labeled DRY-RUN and that no `[MIDI OUT]` messages appear.
7. Try pattern slots 1–6. Slots 3–5 support half/double speed in the engine model.

This test validates deterministic logic only. It does not prove that Serato receives Cue/fader commands or that the BPM clock matches Serato's internal scheduler.

## Required evidence before enabling automatic MIDI actions
- Raw MIDI log for both jogwheels.
- Confirmation of simultaneous input capture.
- Confirmation that IAC input reaches Serato.
- Exact Serato software controls successfully mapped.
- A documented BPM data source for both decks.

## Stop conditions
Stop immediately if:
- Serato disconnects or loses the Hercules.
- Audio crackles, drops out, or becomes unstable.
- The MIDI bridge sends repeated or stuck values.
- A test unexpectedly changes the master output or deck playback.
