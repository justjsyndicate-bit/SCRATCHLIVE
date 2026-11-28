# SCRATCHLIVE roadmap

## Phase 1 — MIDI diagnostics (source included)
- Create a Core MIDI client, input port, and output port.
- Enumerate sources and destinations.
- Log raw incoming MIDI packets.
- Label candidate Inpulse jog/touch messages for diagnosis.
- Send explicit Note/CC test events to an IAC destination.

## Phase 2 — Real-device validation
- Confirm actual raw jog, touch, release, and direction messages.
- Test whether the Hercules source can be monitored while Serato is open.
- Confirm IAC visibility and MIDI assignment in the installed Serato version.
- Back up Serato MIDI maps before testing.

## Phase 3 — Serato control integration
- Verify Hot Cue mappings from IAC.
- Verify a safe software fader mapping from IAC.
- Establish how the companion can obtain each deck's BPM using a documented interface.
- Do not infer BPM or platter control from MIDI mapping alone.

## Phase 4 — Tracking behavior engine
- Implement configurable jog-triggered Cue retriggering.
- Implement selectable cut-pattern timing.
- Implement deck-aware behavior and robust touch/release state.
- Synchronize to the opposite deck only after a reliable BPM source is established.
- Add guardrails to prevent stuck notes, stuck faders, and duplicate events.

## Phase 5 — Product integration
- Add a small status/menu-bar UI.
- Add opt-in automatic launch.
- Add configuration and diagnostics export.
- Package and sign/notarize only after the app is stable.

## Acceptance criteria
- Normal Hercules + Serato operation remains intact.
- No physical crossfader movement is required for the custom mode.
- Cue and cut behavior is repeatable on both decks.
- No stuck MIDI states or unintended full-volume/zero-volume changes.
- Audio remains glitch-free under the target Mac's workload.

## Hard limits
- This project does not claim to enable Serato's internal DDJ-REV1 Tracking Scratch hardware mode.
- Serato's documented MIDI mapping does not expose arbitrary software platter control.
- Native REV1 behavior and six REV1 patterns are a reference target, not yet verified parity.
- No Serato binary patching, hardware identity spoofing, or Hercules firmware modification.
