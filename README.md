# SCRATCHLIVE

A lightweight macOS Core MIDI companion for exploring REV1-style Tracking Scratch workflows with the Hercules DJControl Inpulse 300 MK2 and Serato DJ Pro.

## Important status

This repository starts as a **MIDI diagnostic and bridge prototype**, not a finished native Serato Tracking Scratch implementation. Serato remains the audio engine. The project does not patch Serato, impersonate a Pioneer DDJ-REV1, or modify Hercules firmware.

The companion can enumerate Core MIDI sources/destinations, monitor incoming MIDI packets, classify candidate Inpulse 300 MK2 jog events, and send test MIDI messages to an IAC destination. Exact hardware messages and simultaneous MIDI access must be verified on the target Mac before enabling automatic actions.

## Target environment

- 12-inch Intel MacBook (2017), 8 GB RAM
- macOS Ventura 13
- Hercules DJControl Inpulse 300 MK2
- Serato DJ Pro
- Swift 5 / Core MIDI

## Build

A standalone engine smoke-test runner is available without Swift Package Manager:

```sh
bash Scripts/test-engine.sh
```

For the complete XCTest suite, install full Xcode (not only Command Line Tools), select it with `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, then:

```sh
swift build -c release
.build/release/scratchlive
```

## Enable IAC

1. Open Applications → Utilities → Audio MIDI Setup.
2. Choose Window → Show MIDI Studio.
3. Open IAC Driver and enable **Device is online**.
4. Ensure at least one IAC bus exists.
5. Start SCRATCHLIVE and inspect the enumerated MIDI destinations.

## Safe validation sequence

1. Close Serato for the first input-only test; connect the Hercules and run SCRATCHLIVE.
2. Move/touch/release each jogwheel. Save the raw event output.
3. Repeat with Serato open to determine whether the device exposes input to both processes concurrently.
4. Use the included `--send-note` and `--send-cc` test commands only after confirming the IAC destination. Initially map these only to harmless, unused Serato controls.
5. Verify Hot Cue triggering and fader mapping manually in Serato MIDI Assign mode.

Do not map an unverified CC to the master output or a live crossfader during performance. Make a Serato MIDI-map backup first.

## Current implementation scope

- Core MIDI client and input/output ports with endpoint refresh notifications
- MIDI source and destination discovery
- MIDI packet parsing into individual messages (including concatenated messages)
- Verified Inpulse jog, scratch, jog-touch, and crossfader labels
- IAC MIDI Note and CC test output (manual only; no automatic output on startup)
- Per-deck Tracking Scratch dry-run engine with six editable starter patterns
- CLI dry-run input path with a continuous 2 ms monotonic scheduler for verified jog/touch messages and manually supplied BPM
- Unit tests for MIDI classification and Tracking Scratch engine behavior

See [docs/HARDWARE-MIDI-MAP.md](docs/HARDWARE-MIDI-MAP.md) for the current byte map and confidence notes.

## Tracking Scratch dry-run (implemented)

The pure Swift engine now includes idempotent jog-touch handling and skips stale intermediate gate changes after a delayed scheduler wake to avoid catch-up bursts. It includes six editable 16-step starter gate patterns inspired by common scratch techniques: Baby/Open, Transformer, Chirp, 1-Click Flare, 2-Click Flare, and Crab Roll. It tracks both decks independently, retriggers a Cue action on jog-direction reversal, returns to Cue and restores an open gate on platter release, and schedules gate steps using the explicitly supplied opposite-deck BPM.

Run an opt-in simulation (replace BPM values with the current Serato deck BPMs):

```sh
./build/scratchlive --dry-run 4 120 126
```

The program advances pattern steps on a continuous 2 ms monotonic timer and prints hypothetical Cue/fader actions only. It does **not** transmit MIDI, move Serato's crossfader, trigger Serato Cue points, or read BPM from Serato. Pattern steps are original educational approximations, not Pioneer/Serato's unpublished six REV1 pattern definitions. See [docs/HARDWARE-MIDI-MAP.md](docs/HARDWARE-MIDI-MAP.md).

## What you can test now / what is still blocked

- Actual Tracking Scratch control in Serato: the engine currently emits dry-run actions only. The existing `--send-note` and `--send-cc` commands are deliberate one-shot IAC diagnostics, not automatic scratch control.
- Exact proprietary REV1 pad 1–6 pattern timing; the included six starter patterns are original approximations
- Opposite-deck BPM acquisition and synchronization; BPM is manually entered in dry-run mode
- Automatic controller mode switching
- Packaged `.app`, installer, and automatic launch agent
- End-to-end latency and dual-deck performance validation

The public Serato MIDI mapping interface does not provide arbitrary virtual-platter control. Consequently a true REV1-equivalent Tracking Scratch experience cannot be honestly marked ready on this controller through the current MIDI bridge. The project can currently validate jog input, simulate Cue/fader intent, and send manually requested diagnostic MIDI messages, but it cannot drive Serato's virtual platter. No claim is made that the native DDJ-REV1 Tracking Scratch mode can be enabled on Hercules hardware.

## Privacy and safety

SCRATCHLIVE does not access music files, network services, Serato databases, or hardware firmware. It logs MIDI data locally to the terminal only. It does not send MIDI automatically on startup.

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/VALIDATION.md](docs/VALIDATION.md).


## Development roadmap and validation

See docs/ROADMAP.md for implementation phases and docs/VALIDATION.md for the target-Mac test procedure. The next gate is successful full tests plus 60-second scheduler timing validation on both decks. Live MIDI execution remains blocked until Serato mappings and a reliable BPM source are verified.
