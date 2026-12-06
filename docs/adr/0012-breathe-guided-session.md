# 12. Breathe as a guided session with voice, ocean and chime

Date: 2026-11-30

## Status

Accepted.

## Context

Breathe was a timed tool in the shared shell: a 4·6 circle, a continuous vibration that swelled with each breath, and
1, 3 or 5 minutes chosen from a small menu. The spec "Spec: Breathe" and the Breathe v2 boards make it a session to
follow with eyes closed, on the same sage stage as Get curious: a voice for the intro, the first two breaths and the
close, then a soft ocean with a chime at each turn, or in silent mode, taps.

## Decision

- Breathe opens on a start screen from every way in: length (1, 3, 5 or 10 minutes), pace (Steady 4·6 or Gentle 3·5)
  and sound (With voice or Silent), each kept on the device apart from Get curious's (`GuidedChoices`). Only Another
  minute goes straight into a session: 1 minute, same pace and sound, leaving the length chosen for next time.
- `BreathePlan` works out the timeline before it plays: the intro and a 0.6 s pause with voice (begun silent there's no
  intro, and the first breath starts at once), then each breath's two
  turns, the in and out cues on breaths 1 and 2 (0.15 s after the turn), and the reminders (0.3 s after an out-breath's
  turn). The time left and the reminders count the breathing only, from breath 1, so the intro doesn't move them and
  silent places them alike.
- Each breath is in, a second's pause, out, another second's pause (4·1·6·1 at Steady, 3·1·5·1 at Gentle), the last
  breath's pause included, so 1 minute at Steady is 5 breaths of 12 seconds. In code the breath's gap is a rest
  (`BreathPace.rest`, `.restAfterIn` / `.restAfterOut`), keeping "pause" for pausing the session; on screen it reads
  "Pause". A breath counts as completed once its out-breath ends, so ending in the last rest still saves every breath. In a pause the circle holds still and
  reads "Pause", and nothing is said, tapped or chimed; the ocean and chime files fade at their ends, and a second of
  silence (`GuidedSound.queueRest`) is queued after each, so the next phase still starts on the sample.
- `BreathePlayer` plays the plan on its own clock. Whether a turn sounds the ocean and chime or taps is decided as it
  comes, so switching between voice and silent mid-session keeps the timeline. The ocean and chime files are queued one
  phase ahead on a second audio player (`GuidedSound.queue`), so the ocean runs without gaps; voice lines and taps are
  played on the tick. A line is played from its start while it would still overlap its moment, which in practice is
  the tick's few milliseconds; once its moment has fully passed, it isn't said. Coming back from a pause, or after
  the app was held up past a whole phase, the ocean and chime start again from where the breath is
  (`queue(_:from:)`), as a call, a change of output or a stall can leave the queue empty. A change of output, such as
  headphones plugged in, stops the engine, so the session pauses; this is in the shared audio, so Get curious pauses
  too. In silent, coming back from a pause doesn't take the audio, and switching to silent during the closing line
  finishes the session at once.
- Both players conform to `GuidedPlayer`, so the run starts, pauses, leaves the app and saves either the same way.
  Leaving the app works as in Get curious (ADR 0011): voice keeps playing, silent pauses.
- `ToolSession` keeps the pace, minutes, breaths planned and completed, each with a default for CloudKit. A run's
  extra details reach the store as one `GuidedRun`.
- The timed pacing, the continuous haptics (`BreathHaptics`), the timer bar with its length menu and `ToolLengths` are
  gone: only Breathe used them.

## Consequences

- No tool is timed any more; the shell keeps counted (Note it) and paged (Be kind) runs.
- Get curious's audio, choices, voice protocol and round button were renamed for both tools: `GuidedAudio`,
  `GuidedChoices`, `GuidedVoice` (with `GuidedSound` adding the ocean and the taps) and `StageRoundButton`. The stored
  settings keys are unchanged. The strings both tools show moved from `tool.curious.*` to `tool.guided.*`, and both
  finish screens are one `StageFinishView`.
- Both start screens are one `StageStartView`, each choice a `StageChoiceRow` (the sound one a `StageSoundRow`), as
  Get curious's start screen took Breathe's layout. "Sound", "With voice" and "Silent" are shared strings
  (`tool.guided.sound*`).
- The ocean and chime files are bundled as delivered, at about 136 kbps rather than the 192 the spec asks for.
