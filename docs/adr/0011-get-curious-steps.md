# 11. Get curious in spoken steps, on its own stage

Date: 2026-11-28

## Status

Accepted.

## Context

Get curious was a 90-second timer in the shared tool shell, with one paragraph of prompts that changed as the time
passed and Back 15 to read one again. The practice is about turning attention to the body: reading pulls the eyes back
to the screen, and a paragraph can't be repeated or skipped a line at a time. The spec "Spec: Get curious" and the
Get curious v2 boards replace it with a calm voice saying one line at a time.

## Decision

- Get curious is played in steps: nine lines in code (`CuriousScript`), each a bundled clip and a pause. Short says
  five of them, Full all nine. A step lasts its clip plus its pause, with voice or silent, so the rhythm is the same.
  Silent shows the line with a light vibration as each step starts.
- It opens on a start screen (Short or Full, voice or silent, Begin) from every way in. Only Do it again goes straight
  back into a session. The last choice is kept on the device (`CuriousChoices`).
- `CuriousPlayer` runs the steps against an injected `CuriousVoice`, so its timing is tested without audio.
  `CuriousAudio` plays the clips through an audio engine that runs while the voice is on: the quiet between lines then
  keeps the app awake with the screen locked (the `audio` background mode). It pauses another app's audio while the
  voice is on, letting go when the session ends or switches to silent and taking it again on switching back, and
  headphones unplugged or a call pause the session. The player keeps the session's time, which is what's saved.
- With voice, leaving the app or locking the screen keeps the session going, as it's listened to. In silent mode, or
  if the audio couldn't start, leaving pauses it and coming back carries on: without running audio iOS would suspend
  the app mid-session. iOS reports leaving and locking alike, so the mode decides; the spec says the same.
- `ToolSession` keeps the length, the mode and the steps reached, each with a default for CloudKit. The prompt files
  (`tool-prompts.json`, `ToolPrompts`, `PromptPicker`) and Back 15 are gone: only Get curious used them.
- The stage takes roles of its own (`stage`, `stageInk`, `stageInkSecondary`, `stageSoft`, `stageCard` and three
  illustration colors), the design's values. The canvas draws the soft fill and the card as translucent ink and white
  over the stage; the roles are those blends made opaque.

## Consequences

- Rewording a line means a new clip as well as a new caption; the captions are exactly what the voice says.
- Short's pauses were lengthened to 4, 22, 22, 12 and 4 seconds so that, with the slower clips, it runs about 90
  seconds, as its label says.
- ADR 0012 (Breathe) renamed the shared parts named here: `CuriousChoices`, `CuriousAudio` and `CuriousVoice` are now
  `GuidedChoices`, `GuidedAudio` and `GuidedVoice`. A change of audio output, such as headphones plugged in, now
  pauses the session too.
