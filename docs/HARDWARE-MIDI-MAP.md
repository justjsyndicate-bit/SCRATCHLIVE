# Inpulse 300 MK2 MIDI map — SCRATCHLIVE

This map combines the user's captured MK2 MIDI logs with the published Hercules DJControl Inpulse 300 MIDI command reference. The official reference is for the original Inpulse 300; the user's physical MK2 captures independently confirm the jog and touch bytes listed below. Treat other controls as unverified until captured on the MK2.

Reference: [Hercules DJControl Inpulse 300 MIDI Commands v1.2 (PDF)](https://ts.hercules.com/download/sound/manuals/DJC_Inpulse300/DJControlInpulse300_MIDI_Commands_V_1_2.pdf)

## Confirmed from the user's MK2 captures

| Control | MIDI bytes | Meaning |
| --- | --- | --- |
| Deck A jog | `B1 09 01` | Forward |
| Deck A jog | `B1 09 7F` | Backward |
| Deck B jog | `B2 09 01` | Forward |
| Deck B jog | `B2 09 7F` | Backward |
| Deck A scratch jog | `B1 0A 01` | Forward |
| Deck A scratch jog | `B1 0A 7F` | Backward |
| Deck B scratch jog | `B2 0A 01` | Forward |
| Deck B scratch jog | `B2 0A 7F` | Backward |
| Deck A jog touch | `91 08 7F` | Pressed |
| Deck A jog touch | `91 08 00` | Released |
| Deck B jog touch | `92 08 7F` | Pressed |
| Deck B jog touch | `92 08 00` | Released |

The official chart identifies `B1 09` / `B2 09` as JOG_A / JOG_B, `B1 0A` / `B2 0A` as JOG_SCRATCH_A / JOG_SCRATCH_B, and `91 08` / `92 08` as JOG_TOUCH_A / JOG_TOUCH_B. It defines jog touch as `7F` pressed and `00` released. The user's captures confirm the direction values used by this project.

## Crossfader

The user's crossfader test captured these two messages in parallel:

| MIDI bytes | Official reference name | Meaning |
| --- | --- | --- |
| `B0 00 value` | XFADER | Main 7-bit crossfader position |
| `B0 20 value` | XFADER_LSB | Least-significant byte of associated data |

The official chart labels CC 0 as XFADER and CC 32 as XFADER_LSB. Do not interpret CC 32 as an unrelated second crossfader control. SCRATCHLIVE currently classifies both for diagnostics. The observed CC 0 sweep spans 0–127.

## Direction encoding

The official chart describes jog increments as:
- `01–3F`: clockwise, slow to fast
- `40–7F`: counterclockwise, slow to fast

The user's specific test labels `01` as forward and `7F` as backward. Intermediate values are directional/velocity data, not a binary direction switch.

## Tracking Scratch boundary

The hardware map remains input identification. SCRATCHLIVE now has a separate pure Swift dry-run engine for Cue-return and rhythmic cut-gate actions using explicitly supplied BPM values. It does not yet send those actions to Serato. Serato's DDJ-REV1 guide says Tracking Scratch uses the opposite deck's BPM and offers six crossfader patterns; it does not publish the exact six pattern timing sequences. We must not claim exact REV1 parity from this MIDI map alone.

Serato reference: [Pioneer DJ DDJ-REV1 Quickstart Guide](https://support.serato.com/hc/en-us/articles/10173701209103-Pioneer-DJ-DDJ-REV1-Quickstart-Guide).


## Scratch vocabulary and implementation notes

The starter library uses six 16-step binary gate sequences:

| Slot | Starter name | Scratch concept | Notes |
| --- | --- | --- | --- |
| 1 | Baby / Open | Baby scratch | Record/jog motion is the technique; fader remains open in this basic gate model |
| 2 | Transformer | Transformer | Repeated open/closed cuts |
| 3 | Chirp | Chirp | Short opening/closing accents; the record hand must be coordinated with the fader hand |
| 4 | 1-Click Flare | One-click flare | One silent interruption per modeled stroke cycle |
| 5 | 2-Click Flare | Two-click flare | Two interruptions per modeled stroke cycle |
| 6 | Crab Roll | Crab | Rapid repeated cuts |

These are educational starter rhythms represented as open/cut gates, not a complete physical simulation of the named scratch techniques. Real baby, chirp, flare and crab sounds depend on coordinated record movement and fader timing; a gate mask alone cannot reproduce the hand technique. The 16-step masks are original approximations and can be replaced with custom masks in code.

Research references:
- [Serato DDJ-REV1 Quickstart Guide](https://support.serato.com/hc/en-us/articles/10173701209103-Pioneer-DJ-DDJ-REV1-Quickstart-Guide) — confirms six selectable Tracking Scratch cut patterns, opposite-deck BPM timing, Cue retrigger behavior, and half/double speed for patterns 3–5; does not publish the exact six sequences.
- [Serato DDJ-REV1 Quickstart Guide Lite](https://support.serato.com/hc/en-us/articles/10317843079823-Pioneer-DJ-DDJ-REV1-Quickstart-Guide-Lite) — independently describes the same core Tracking Scratch behavior.
- [Algoriddim DJ School](https://www.algoriddim.com/djschool?lang=English) — lessons describing chirp, transformer and flare technique concepts.
- [DJ Cavon — Scratching 101](https://djcavon.com/scratching-101/) — definitions of baby, chirp, transformer, flare, crab and orbit scratches.
- [Turntablist Transcription Method](https://www.ttm-dj.com/TTMv1.1_Eng.pdf) — notation for click-based flare and crab techniques.
- [School of Scratch](https://schoolofscratch.com/) — structured lessons from baby scratch through flare and crab.

Do not label these six starter rhythms as exact Pioneer pad 1–6 patterns. The official public guide does not disclose their timing tables.
