import Foundation

/// What a guided session's voice plays through: the voice saying each line, or in silent mode a light vibration
/// instead. Get curious needs no more than this.
@MainActor
protocol GuidedVoice {
    /// How long `clip` takes to say, which sets the timing in either mode.
    func length(of clip: String) -> Duration
    /// Whether the audio is running, which keeps the app awake with the screen locked.
    var isActive: Bool { get }
    /// Takes the audio now, before the next line plays, so the session goes on with the screen locked.
    func prepare()
    func play(_ clip: String)
    func pause()
    func resume()
    func stop()
    func vibrate()
    /// The session is over: lets go of the audio, so another app's music or podcast can carry on.
    func release()
    /// Tells `handler` when the audio is cut off: headphones unplugged or plugged in, or a call coming in.
    func onInterruption(_ handler: @escaping @MainActor () -> Void)
}

/// The voice, with Breathe's ocean and chime playing under it, and a second kind of tap for silent mode, so the in-
/// and out-breaths can be told apart with eyes closed.
@MainActor
protocol GuidedSound: GuidedVoice {
    /// Plays `file` straight after the ones queued before it, with no gap, so the ocean runs on unbroken.
    func queue(_ file: String)
    /// Plays `file` from `offset` into it, straight after the ones queued before it.
    func queue(_ file: String, from offset: Duration)
    /// Queues `duration` of quiet after what's queued, as exact as the sound around it: the pause between phases.
    func queueRest(_ duration: Duration)
    /// Stops the ocean and chime, and drops what's queued.
    func clearTones()
    /// Two light taps, for an out-breath; `vibrate()` is the in-breath's one.
    func doubleTap()
}
