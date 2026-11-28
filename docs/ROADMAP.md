# SCRATCHLIVE roadmap

## Phase 1 — MIDI diagnostics and hardware map — COMPLETE
- [x] Core MIDI client, input/output ports, endpoint discovery and refresh.
- [x] Parse and label captured jog, scratch, touch and crossfader messages.
- [x] Validate both jogwheels and IAC Bus 1 on the target Intel Mac.
- [x] Record observed message map in docs/HARDWARE-MIDI-MAP.md.

## Phase 2 — Deterministic Tracking Scratch engine — IMPLEMENTED; VALIDATION IN PROGRESS
- [x] Pure Swift per-deck touch and jog-direction state.
- [x] Cue retrigger on direction reversal; return-to-Cue on platter release.
- [x] Six editable 16-step educational starter patterns.
- [x] Opposite-deck BPM-based step duration.
- [x] Half/double speed model for pattern slots 3–5.
- [x] Stop/reset safety action restores the abstract gate to open.
- [x] Continuous 2 ms monotonic scheduler in CLI dry-run mode.
- [ ] Run the complete XCTest suite on the target Mac and record results. GitHub Actions macOS CI is configured; verify its latest run is green.
- [ ] Validate scheduler jitter over at least 60 seconds at several BPM values, on both decks.
- [ ] Confirm no pattern continues after platter release or stop.

## Phase 3 — Serato coexistence and safe MIDI mapping — NOT STARTED (requires user-side Serato test)
- [ ] Confirm SCRATCHLIVE and Serato can receive Hercules input simultaneously.
- [ ] Back up Serato MIDI mappings and preferences.
- [ ] Manually map a harmless Cue action from IAC and verify Note on/off behavior.
- [ ] Manually map a safe software fader control at low volume.
- [ ] Document exact mappings and reset/cleanup behavior.

## Phase 4 — BPM acquisition and synchronization — NOT STARTED
- [ ] Identify a documented, reliable way to obtain both deck BPM values.
- [ ] Do not scrape private Serato state or guess BPM.
- [ ] Add validated BPM updates only after the source and update cadence are proven.
- [ ] Measure timing against Serato's deck clock; quantify drift and latency.

## Phase 5 — Controlled MIDI execution — BLOCKED BY PHASES 3–4 and hardware validation
- [ ] Add explicit user-armed output mode, disabled by default. Do not enable until exact Serato Cue/fader mappings and BPM source are confirmed.
- [ ] Route only verified Cue/fader messages to the selected IAC endpoint.
- [ ] Add panic/stop action that restores safe gate state and cancels scheduled actions.
- [ ] Add rate limits, duplicate suppression and output logging.
- [ ] Test with audio muted/low and confirm Serato remains responsive.

## Phase 6 — Product integration — FUTURE
- [ ] Lightweight status/menu-bar UI for device, IAC, BPM and armed state.
- [ ] Configuration and diagnostics export.
- [ ] Package, sign and notarize only after stable end-to-end tests.

## Acceptance criteria
- Both decks are independently recognized and processed.
- Pattern steps advance on a monotonic clock, not only on jog packets.
- Step interval uses opposite-deck BPM and selected speed multiplier.
- Platter release stops its pattern and restores the abstract gate to open.
- Stop/panic cannot leave a cut gate latched.
- No MIDI output occurs in diagnostic or dry-run mode.
- No unintended playback, master-volume or crossfader changes occur.
- Serato audio remains glitch-free on the target Mac.

## Known limitations
- Six starter patterns are original educational approximations, not Pioneer/Serato's unpublished REV1 timing definitions.
- This project does not activate native DDJ-REV1 Tracking Scratch mode on Hercules hardware.
- Serato's public MIDI mapping does not expose arbitrary virtual-platter control.
- BPM is supplied manually in dry-run mode; automatic BPM acquisition is not implemented.
- The 2 ms timer is not a hard real-time audio clock. Timing must be measured before live output.

## Next action
Run the local build and full tests, then repeat dry-run on both decks with different opposite-deck BPMs. Keep MIDI output disabled until Serato mappings and a reliable BPM source are verified.
